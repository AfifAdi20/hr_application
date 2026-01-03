const express = require('express');
const { body, validationResult } = require('express-validator');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { getDb } = require('../db');

const router = express.Router();

router.post(
  '/register',
  body('name').isString().trim().notEmpty(),
  body('email').isEmail().normalizeEmail(),
  body('phone').isString().trim().notEmpty(),
  body('password').isString().isLength({ min: 6 }),
  body('position').optional().isString(),
  body('department').optional().isString(),
  async (req, res, next) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) {
        return res.status(400).json({ error: { message: 'Validation error', details: errors.array() } });
      }

      const { name, email, phone, password, position, department, photoPath } = req.body;
      const db = getDb();

      const existing = await db.get('SELECT id FROM employees WHERE email = ?', [email]);
      if (existing) {
        return res.status(409).json({ error: { message: 'Email already exists' } });
      }

      const passwordHash = await bcrypt.hash(password, 10);
      const createdAt = new Date().toISOString();

      const result = await db.run(
        `INSERT INTO employees (name, email, phone, password_hash, position, department, photo_path, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
        [name, email, phone, passwordHash, position || null, department || null, photoPath || null, createdAt]
      );

      const employee = await db.get(
        `SELECT id, name, email, phone, position, department, photo_path as photoPath, created_at as createdAt
         FROM employees WHERE id = ?`,
        [result.lastID]
      );

      return res.status(201).json({ data: employee });
    } catch (e) {
      return next(e);
    }
  }
);

router.post(
  '/login',
  body('email').isEmail().normalizeEmail(),
  body('password').isString().notEmpty(),
  async (req, res, next) => {
    try {
      const errors = validationResult(req);
      if (!errors.isEmpty()) {
        return res.status(400).json({ error: { message: 'Validation error', details: errors.array() } });
      }

      const { email, password } = req.body;
      const db = getDb();

      const row = await db.get(
        `SELECT id, name, email, phone, position, department, photo_path as photoPath, created_at as createdAt, password_hash as passwordHash
         FROM employees WHERE email = ?`,
        [email]
      );

      if (!row) {
        return res.status(401).json({ error: { message: 'Email atau password salah' } });
      }

      const ok = await bcrypt.compare(password, row.passwordHash);
      if (!ok) {
        return res.status(401).json({ error: { message: 'Email atau password salah' } });
      }

      const token = jwt.sign(
        { sub: row.id, email: row.email, name: row.name },
        process.env.JWT_SECRET || 'change-me',
        { expiresIn: '7d' }
      );

      const employee = {
        id: row.id,
        name: row.name,
        email: row.email,
        phone: row.phone,
        position: row.position,
        department: row.department,
        photoPath: row.photoPath,
        createdAt: row.createdAt,
      };

      return res.json({ data: { token, employee } });
    } catch (e) {
      return next(e);
    }
  }
);

module.exports = router;
