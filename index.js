import express from 'express';
import hanaClient from '@sap/hana-client';
import dotenv from 'dotenv';
import { v4 as uuidv4 } from 'uuid';
import bodyParser from 'body-parser';
import cors from 'cors';

dotenv.config();

const app = express();
app.use(cors());
app.use(bodyParser.json());

// Build connection parameters from .env
function getConnection() {
  const conn = hanaClient.createConnection();
  const params = {
    serverNode: `${process.env.HANA_HOST}:${process.env.HANA_PORT}`,
    uid: process.env.HANA_USER,
    pwd: process.env.HANA_PASSWORD,
    currentSchema: process.env.HANA_SCHEMA,
    // encryption is default on HANA Cloud; additional TLS options could go here
  };
  return { conn, params };
}

function execSQL(conn, sql, params = []) {
  return new Promise((resolve, reject) => {
    conn.prepare(sql, (prepErr, stmt) => {
      if (prepErr) return reject(prepErr);
      stmt.exec(params, (execErr, rows) => {
        if (execErr) return reject(execErr);
        resolve(rows);
      });
    });
  });
}

// Middleware to sanity-check required fields
function requireFields(fields) {
  return (req, res, next) => {
    for (const f of fields) {
      if (req.body[f] === undefined) {
        return res.status(400).json({ error: `Missing required field: ${f}` });
      }
    }
    next();
  };
}

app.post('/profile', requireFields(['user_id', 'pressure_profile']), async (req, res) => {
  const { user_id, name = '', pressure_profile } = req.body;
  let { conn, params } = getConnection();
  try {
    conn.connect(params, (err) => {
      if (err) throw err;
    });
    // Upsert via MERGE
    const mergeSql = `
      MERGE INTO "${process.env.HANA_SCHEMA}"."Users" AS target
      USING (SELECT ? AS user_id FROM DUMMY) AS src
      ON target.user_id = src.user_id
      WHEN MATCHED THEN
        UPDATE SET name = ?, pressure_profile = ?
      WHEN NOT MATCHED THEN
        INSERT (user_id, name, pressure_profile) VALUES (?, ?, ?)
    `;
    await execSQL(conn, mergeSql, [
      user_id,
      name,
      JSON.stringify(pressure_profile),
      user_id,
      name,
      JSON.stringify(pressure_profile),
    ]);
    res.json({ status: 'ok', user_id });
  } catch (e) {
    console.error('Error in /profile:', e);
    res.status(500).json({ error: e.message });
  } finally {
    try { conn.disconnect(); } catch {}
  }
});

app.post('/session', requireFields(['user_id', 'pressure_data']), async (req, res) => {
  const { user_id, device_id = '', pressure_data } = req.body;
  const session_id = uuidv4();
  let { conn, params } = getConnection();
  try {
    conn.connect(params);
    const insertSql = `
      INSERT INTO "${process.env.HANA_SCHEMA}"."PressureSessions"
      (session_id, user_id, device_id, pressure_data)
      VALUES (?, ?, ?, ?)
    `;
    await execSQL(conn, insertSql, [
      session_id,
      user_id,
      device_id,
      JSON.stringify(pressure_data),
    ]);
    res.json({ status: 'ok', session_id });
  } catch (e) {
    console.error('Error in /session:', e);
    res.status(500).json({ error: e.message });
  } finally {
    try { conn.disconnect(); } catch {}
  }
});

app.get('/profile/:userId', async (req, res) => {
  const userId = req.params.userId;
  let { conn, params } = getConnection();
  try {
    conn.connect(params);
    const sql = `
      SELECT user_id, name, pressure_profile
      FROM "${process.env.HANA_SCHEMA}"."Users"
      WHERE user_id = ?
    `;
    const rows = await execSQL(conn, sql, [userId]);
    if (rows && rows.length) {
      const r = rows[0];
      res.json({
        user_id: r.USER_ID,
        name: r.NAME,
        pressure_profile: JSON.parse(r.PRESSURE_PROFILE),
      });
    } else {
      res.status(404).json({ error: 'Not found' });
    }
  } catch (e) {
    console.error('Error in GET /profile:', e);
    res.status(500).json({ error: e.message });
  } finally {
    try { conn.disconnect(); } catch {}
  }
});

const PORT = process.env.PORT || 4000;
app.listen(PORT, () => {
  console.log(`Backend running on ${PORT}`);
});
