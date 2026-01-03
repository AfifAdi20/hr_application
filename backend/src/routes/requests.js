const express = require('express');
const { body, validationResult, query } = require('express-validator');
const { getDb } = require('../db');
const { requireAuth } = require('../middleware/auth');

const router = express.Router();

router.get(
  '/',
  requireAuth,
  query('status').optional().isString(),
  async (req, res, next) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) {
        return res.status(400).json({ error: { message: 'Validation error', details: errors.array() } });
      }

      const db = getDb();
      const status = req.query.status;

      const baseSql = `
        SELECT
          r.id,
          r.type,
          r.start_date as startDate,
          r.end_date as endDate,
          r.reason,
          r.status,
          r.created_at as createdAt,
          e.id as employeeId,
          e.name as employeeName,
          e.email as employeeEmail
        FROM requests r
        JOIN employees e ON e.id = r.employee_id
      `;

      const rows = status
        ? await db.all(`${baseSql} WHERE r.status = ? ORDER BY datetime(r.created_at) DESC`, [status])
        : await db.all(`${baseSql} ORDER BY datetime(r.created_at) DESC`);

      return res.json({ data: rows });
    } catch (e) {
      return next(e);
    }
  }
);

router.post(
  '/',
  requireAuth,
  body('type').isIn(['Cuti', 'Izin', 'Lembur']),
  body('startDate').isString().trim().notEmpty(),
  body('endDate').optional({ nullable: true }).isString(),
  body('reason').isString().trim().notEmpty(),
  async (req, res, next) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) {
        return res.status(400).json({ error: { message: 'Validation error', details: errors.array() } });
      }

      const db = getDb();
      const employeeId = Number(req.user.sub);

      const employee = await db.get('SELECT id FROM employees WHERE id = ?', [employeeId]);
      if (!employee) return res.status(401).json({ error: { message: 'Invalid user' } });

      const { type, startDate, endDate, reason } = req.body;
      const createdAt = new Date().toISOString();

      const result = await db.run(
        `INSERT INTO requests (type, employee_id, start_date, end_date, reason, status, created_at)
         VALUES (?, ?, ?, ?, ?, 'Pending', ?)`,
        [type, employeeId, startDate, endDate || null, reason, createdAt]
      );

      const row = await db.get(
        `SELECT
          r.id,
          r.type,
          r.start_date as startDate,
          r.end_date as endDate,
          r.reason,
          r.status,
          r.created_at as createdAt,
          e.id as employeeId,
          e.name as employeeName,
          e.email as employeeEmail
        FROM requests r
        JOIN employees e ON e.id = r.employee_id
        WHERE r.id = ?`,
        [result.lastID]
      );

      return res.status(201).json({ data: row });
    } catch (e) {
      return next(e);
    }
  }
);

router.patch(
  '/:id/status',
  requireAuth,
  body('status').isIn(['Pending', 'Approved', 'Rejected']),
  async (req, res, next) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) {
        return res.status(400).json({ error: { message: 'Validation error', details: errors.array() } });
      }

      const db = getDb();
      const id = Number(req.params.id);
      const { status } = req.body;

      const existing = await db.get('SELECT id FROM requests WHERE id = ?', [id]);
      if (!existing) return res.status(404).json({ error: { message: 'Not found' } });

      await db.run('UPDATE requests SET status = ? WHERE id = ?', [status, id]);

      const row = await db.get(
        `SELECT
          r.id,
          r.type,
          r.start_date as startDate,
          r.end_date as endDate,
          r.reason,
          r.status,
          r.created_at as createdAt,
          e.id as employeeId,
          e.name as employeeName,
          e.email as employeeEmail
        FROM requests r
        JOIN employees e ON e.id = r.employee_id
        WHERE r.id = ?`,
        [id]
      );

      return res.json({ data: row });
    } catch (e) {
      return next(e);
    }
  }
);

router.delete('/:id', requireAuth, async (req, res, next) => {
  try {
    const db = getDb();
    const id = Number(req.params.id);

    const existing = await db.get('SELECT id FROM requests WHERE id = ?', [id]);
    if (!existing) return res.status(404).json({ error: { message: 'Not found' } });

    await db.run('DELETE FROM requests WHERE id = ?', [id]);
    return res.status(204).send();
  } catch (e) {
    return next(e);
  }
});

module.exports = router;
