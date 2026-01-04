/* eslint-disable no-console */
require('dotenv').config();

const path = require('path');
const sqlite3 = require('sqlite3');
const { open } = require('sqlite');
const mysql = require('mysql2/promise');

function getSqlitePath() {
  const configured = process.env.DATABASE_PATH;
  return configured || path.join(__dirname, '..', 'data', 'hr.sqlite');
}

async function migrate() {
  const mysqlUrl = process.env.MYSQL_URL || process.env.DATABASE_URL;
  if (!mysqlUrl) {
    throw new Error('MYSQL_URL or DATABASE_URL is required');
  }

  const sqlitePath = getSqlitePath();

  const sqliteDb = await open({
    filename: sqlitePath,
    driver: sqlite3.Database,
  });
  await sqliteDb.exec('PRAGMA foreign_keys = ON;');

  const pool = mysql.createPool(mysqlUrl);
  const conn = await pool.getConnection();

  try {
    await conn.query(`
      CREATE TABLE IF NOT EXISTS employees (
        id INT NOT NULL AUTO_INCREMENT,
        name VARCHAR(255) NOT NULL,
        email VARCHAR(255) NOT NULL,
        phone VARCHAR(100) NOT NULL,
        password_hash VARCHAR(255) NOT NULL,
        position VARCHAR(255) NULL,
        department VARCHAR(255) NULL,
        photo_path TEXT NULL,
        created_at VARCHAR(32) NOT NULL,
        PRIMARY KEY (id),
        UNIQUE KEY uq_employees_email (email)
      ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    `);

    await conn.query(`
      CREATE TABLE IF NOT EXISTS requests (
        id INT NOT NULL AUTO_INCREMENT,
        type VARCHAR(50) NOT NULL,
        employee_id INT NOT NULL,
        start_date VARCHAR(50) NOT NULL,
        end_date VARCHAR(50) NULL,
        reason TEXT NOT NULL,
        status VARCHAR(20) NOT NULL DEFAULT 'Pending',
        created_at VARCHAR(32) NOT NULL,
        PRIMARY KEY (id),
        KEY idx_requests_employee_id (employee_id),
        CONSTRAINT fk_requests_employee FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE
      ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    `);

    console.log('Reading data from SQLite:', sqlitePath);

    const employees = await sqliteDb.all(
      `SELECT id, name, email, phone, password_hash, position, department, photo_path, created_at
       FROM employees
       ORDER BY id ASC`
    );

    const requests = await sqliteDb.all(
      `SELECT id, type, employee_id, start_date, end_date, reason, status, created_at
       FROM requests
       ORDER BY id ASC`
    );

    console.log(`Employees: ${employees.length}`);
    console.log(`Requests: ${requests.length}`);

    await conn.beginTransaction();

    await conn.query('SET FOREIGN_KEY_CHECKS = 0');
    await conn.query('TRUNCATE TABLE requests');
    await conn.query('TRUNCATE TABLE employees');

    if (employees.length) {
      const empSql = `
        INSERT INTO employees
          (id, name, email, phone, password_hash, position, department, photo_path, created_at)
        VALUES
          (?, ?, ?, ?, ?, ?, ?, ?, ?)
      `;

      for (const e of employees) {
        await conn.execute(empSql, [
          e.id,
          e.name,
          e.email,
          e.phone,
          e.password_hash,
          e.position,
          e.department,
          e.photo_path,
          e.created_at,
        ]);
      }

      const maxEmpId = Math.max(...employees.map((e) => Number(e.id)));
      await conn.query(`ALTER TABLE employees AUTO_INCREMENT = ${maxEmpId + 1}`);
    }

    if (requests.length) {
      const reqSql = `
        INSERT INTO requests
          (id, type, employee_id, start_date, end_date, reason, status, created_at)
        VALUES
          (?, ?, ?, ?, ?, ?, ?, ?)
      `;

      for (const r of requests) {
        await conn.execute(reqSql, [
          r.id,
          r.type,
          r.employee_id,
          r.start_date,
          r.end_date,
          r.reason,
          r.status,
          r.created_at,
        ]);
      }

      const maxReqId = Math.max(...requests.map((r) => Number(r.id)));
      await conn.query(`ALTER TABLE requests AUTO_INCREMENT = ${maxReqId + 1}`);
    }

    await conn.query('SET FOREIGN_KEY_CHECKS = 1');
    await conn.commit();

    console.log('Migration completed successfully.');
  } catch (e) {
    await conn.rollback();
    throw e;
  } finally {
    conn.release();
    await pool.end();
    await sqliteDb.close();
  }
}

migrate().catch((e) => {
  console.error('Migration failed:', e);
  process.exit(1);
});
