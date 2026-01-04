const fs = require('fs');
const path = require('path');
const sqlite3 = require('sqlite3');
const { open } = require('sqlite');
const mysql = require('mysql2/promise');

let db;
let dialect;

function getDbPath() {
  const configured = process.env.DATABASE_PATH;
  return configured || path.join(__dirname, '..', 'data', 'hr.sqlite');
}

function getDialect() {
  return (process.env.DB_DIALECT || 'sqlite').toLowerCase();
}

async function ensureSchemaSqlite(sqliteDb) {
  await sqliteDb.exec('PRAGMA foreign_keys = ON;');

  await sqliteDb.exec(`
    CREATE TABLE IF NOT EXISTS employees (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE,
      phone TEXT NOT NULL,
      password_hash TEXT NOT NULL,
      position TEXT,
      department TEXT,
      photo_path TEXT,
      created_at TEXT NOT NULL
    );
  `);

  await sqliteDb.exec(`
    CREATE TABLE IF NOT EXISTS requests (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      type TEXT NOT NULL,
      employee_id INTEGER NOT NULL,
      start_date TEXT NOT NULL,
      end_date TEXT,
      reason TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'Pending',
      created_at TEXT NOT NULL,
      FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE
    );
  `);
}

async function ensureSchemaMysql(pool) {
  await pool.query(`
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

  await pool.query(`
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
}

function createMysqlAdapter(pool) {
  return {
    async exec(sql) {
      await pool.query(sql);
    },
    async get(sql, params = []) {
      const [rows] = await pool.execute(sql, params);
      return rows && rows.length ? rows[0] : undefined;
    },
    async all(sql, params = []) {
      const [rows] = await pool.execute(sql, params);
      return rows;
    },
    async run(sql, params = []) {
      const [result] = await pool.execute(sql, params);
      return {
        lastID: result.insertId,
        changes: result.affectedRows,
      };
    },
  };
}

async function initDb() {
  dialect = getDialect();

  if (dialect === 'mysql') {
    const url = process.env.MYSQL_URL || process.env.DATABASE_URL;
    if (!url) {
      const err = new Error('MYSQL_URL or DATABASE_URL is required when DB_DIALECT=mysql');
      err.statusCode = 500;
      throw err;
    }

    const pool = mysql.createPool(url);
    await ensureSchemaMysql(pool);
    db = createMysqlAdapter(pool);
    return db;
  }

  const dbPath = getDbPath();
  const dir = path.dirname(dbPath);
  if (!fs.existsSync(dir)) fs.mkdirSync(dir, { recursive: true });

  const sqliteDb = await open({
    filename: dbPath,
    driver: sqlite3.Database,
  });

  await ensureSchemaSqlite(sqliteDb);
  db = sqliteDb;
  return db;
}

function getDb() {
  if (!db) {
    const err = new Error('DB not initialized');
    err.statusCode = 500;
    throw err;
  }
  return db;
}

module.exports = { initDb, getDb };
