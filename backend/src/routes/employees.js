const express = require('express');
const { body, validationResult } = require('express-validator');
const { getDb } = require('../db');
const { requireAuth } = require('../middleware/auth');

const router = express.Router();

router.get('/', requireAuth, async (req, res, next) => {
  try {
    const db = getDb();
    const rows = await db.all(
      `SELECT id, name, email, phone, position, department, photo_path as photoPath, created_at as createdAt
       FROM employees
       ORDER BY datetime(created_at) DESC`
    );
    return res.json({ data: rows });
  } catch (e) {
    return next(e);
  }
});

router.get('/:id', requireAuth, async (req, res, next) => {
  try {
    const db = getDb();
    const id = Number(req.params.id);
    const row = await db.get(
      `SELECT id, name, email, phone, position, department, photo_path as photoPath, created_at as createdAt
       FROM employees WHERE id = ?`,
      [id]
    );
    if (!row) return res.status(404).json({ error: { message: 'Not found' } });
    return res.json({ data: row });
  } catch (e) {
    return next(e);
  }
});

router.put(
  '/:id',
  requireAuth,
  body('name').optional().isString().trim().notEmpty(),
  body('phone').optional().isString().trim().notEmpty(),
  body('position').optional().isString(),
  body('department').optional().isString(),
  body('photoPath').optional().isString(),
  async (req, res, next) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) {
        return res.status(400).json({ error: { message: 'Validation error', details: errors.array() } });
      }

      const db = getDb();
      const id = Number(req.params.id);

      const existing = await db.get('SELECT id FROM employees WHERE id = ?', [id]);
      if (!existing) return res.status(404).json({ error: { message: 'Not found' } });

      const allowed = ['name', 'phone', 'position', 'department', 'photoPath'];
      const updates = {};
      for (const k of allowed) {
        if (Object.prototype.hasOwnProperty.call(req.body, k)) updates[k] = req.body[k];
      }

      const fields = [];
      const values = [];

      if (updates.name != null) {
        fields.push('name = ?');
        values.push(String(updates.name));
      }
      if (updates.phone != null) {
        fields.push('phone = ?');
        values.push(String(updates.phone));
      }
      if (updates.position !== undefined) {
        fields.push('position = ?');
        values.push(updates.position === null ? null : String(updates.position));
      }
      if (updates.department !== undefined) {
        fields.push('department = ?');
        values.push(updates.department === null ? null : String(updates.department));
      }
      if (updates.photoPath !== undefined) {
        fields.push('photo_path = ?');
        values.push(updates.photoPath === null ? null : String(updates.photoPath));
      }

      if (fields.length === 0) {
        return res.status(400).json({ error: { message: 'No fields to update' } });
      }

      values.push(id);
      await db.run(`UPDATE employees SET ${fields.join(', ')} WHERE id = ?`, values);

      const row = await db.get(
        `SELECT id, name, email, phone, position, department, photo_path as photoPath, created_at as createdAt
         FROM employees WHERE id = ?`,
        [id]
      );

      return res.json({ data: row });
    } catch (e) {
      return next(e);
    }
  }
);

module.exports = router;
