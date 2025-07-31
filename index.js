import express from 'express';
import hanaClient from '@sap/hana-client';
import dotenv from 'dotenv';
import { v4 as uuidv4 } from 'uuid';
import bodyParser from 'body-parser';
import cors from 'cors';

dotenv.config();

const app = express();
app.use(cors());
app.use(bodyParser.json({ limit: '1mb' }));

const SCHEMA = process.env.HANA_SCHEMA || 'DBADMIN';

function getConnectionParams() {
  return {
    serverNode: `${process.env.HANA_HOST}:${process.env.HANA_PORT}`,
    uid: process.env.HANA_USER,
    pwd: process.env.HANA_PASSWORD,
    currentSchema: SCHEMA,
  };
}

function connectAsync(conn, params) {
  return new Promise((resolve, reject) => {
    conn.connect(params, (err) => {
      if (err) return reject(err);
      resolve();
    });
  });
}

function execSQL(conn, sql, params = []) {
  return new Promise((resolve, reject) => {
    conn.prepare(sql, (prepErr, stmt) => {
      if (prepErr) return reject(prepErr);
      stmt.exec(params, (execErr, rows) => {
        try {
          stmt.drop(() => {});
        } catch {}
        if (execErr) return reject(execErr);
        resolve(rows);
      });
    });
  });
}

async function withHanaConnection(fn) {
  const conn = hanaClient.createConnection();
  try {
    await connectAsync(conn, getConnectionParams());
    return await fn(conn);
  } finally {
    try {
      conn.disconnect();
    } catch {}
  }
}

function requireApiKey(req, res, next) {
  const expectedKey = process.env.API_KEY;
  if (!expectedKey) return next();
  if (req.headers['x-api-key'] !== expectedKey) {
    return res.status(401).json({ error: 'Unauthorized' });
  }
  next();
}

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

function computeZoneAverages(grid) {
  if (!Array.isArray(grid) || grid.length < 5) {
    return { toe: 0, ball: 0, arch: 0, heel: 0, avg: 0, peak: 0 };
  }
  const avgRow = (rows) => {
    const vals = rows.flatMap((r) => (Array.isArray(r) ? r.map(Number) : []));
    return vals.length ? Math.round(vals.reduce((a, b) => a + b, 0) / vals.length) : 0;
  };
  const all = grid.flatMap((r) => (Array.isArray(r) ? r.map(Number) : []));
  const avg = all.length ? Number((all.reduce((a, b) => a + b, 0) / all.length).toFixed(2)) : 0;
  const peak = all.length ? Math.max(...all) : 0;
  return {
    toe: avgRow([grid[0]]),
    ball: avgRow([grid[1]]),
    arch: avgRow([grid[2], grid[3]]),
    heel: avgRow([grid[4]]),
    avg,
    peak,
  };
}

app.use(requireApiKey);

app.get('/health', async (req, res) => {
  try {
    await withHanaConnection(async (conn) => {
      await execSQL(conn, 'SELECT 1 AS OK FROM DUMMY');
    });
    res.json({ status: 'ok', database: 'sap-hana-cloud', schema: SCHEMA });
  } catch (e) {
    console.error('Error in GET /health:', e);
    res.status(503).json({ status: 'error', error: e.message });
  }
});

app.post('/profile', requireFields(['user_id', 'pressure_profile']), async (req, res) => {
  const { user_id, name = '', pressure_profile, preferred_mode = 'Normal' } = req.body;
  try {
    await withHanaConnection(async (conn) => {
      const mergeSql = `
        MERGE INTO "${SCHEMA}"."Users" AS target
        USING (SELECT ? AS "user_id" FROM DUMMY) AS src
        ON target."user_id" = src."user_id"
        WHEN MATCHED THEN
          UPDATE SET "name" = ?, "pressure_profile" = ?, "preferred_mode" = ?, "updated_at" = CURRENT_TIMESTAMP
        WHEN NOT MATCHED THEN
          INSERT ("user_id", "name", "pressure_profile", "preferred_mode")
          VALUES (?, ?, ?, ?)
      `;
      const profileJson = JSON.stringify(pressure_profile);
      await execSQL(conn, mergeSql, [
        user_id,
        name,
        profileJson,
        preferred_mode,
        user_id,
        name,
        profileJson,
        preferred_mode,
      ]);
    });
    res.json({ status: 'ok', user_id });
  } catch (e) {
    console.error('Error in POST /profile:', e);
    res.status(500).json({ error: e.message });
  }
});

app.get('/profiles', async (req, res) => {
  try {
    const rows = await withHanaConnection(async (conn) => {
      const sql = `
        SELECT "user_id", "name", "pressure_profile", "preferred_mode", "updated_at"
        FROM "${SCHEMA}"."Users"
        ORDER BY "updated_at" DESC
      `;
      return execSQL(conn, sql);
    });
    const profiles = (rows || []).map((r) => ({
      user_id: r.user_id ?? r.USER_ID,
      name: r.name ?? r.NAME,
      pressure_profile: JSON.parse(r.pressure_profile ?? r.PRESSURE_PROFILE ?? '[]'),
      preferred_mode: r.preferred_mode ?? r.PREFERRED_MODE ?? 'Normal',
      updated_at: r.updated_at ?? r.UPDATED_AT,
    }));
    res.json({ status: 'ok', profiles });
  } catch (e) {
    console.error('Error in GET /profiles:', e);
    res.status(500).json({ error: e.message });
  }
});

app.get('/profile/:userId', async (req, res) => {
  const userId = req.params.userId;
  try {
    const rows = await withHanaConnection(async (conn) => {
      const sql = `
        SELECT "user_id", "name", "pressure_profile", "preferred_mode"
        FROM "${SCHEMA}"."Users"
        WHERE "user_id" = ?
      `;
      return execSQL(conn, sql, [userId]);
    });
    if (rows && rows.length) {
      const r = rows[0];
      res.json({
        user_id: r.user_id ?? r.USER_ID,
        name: r.name ?? r.NAME,
        pressure_profile: JSON.parse(r.pressure_profile ?? r.PRESSURE_PROFILE),
        preferred_mode: r.preferred_mode ?? r.PREFERRED_MODE ?? 'Normal',
      });
    } else {
      res.status(404).json({ error: 'Not found' });
    }
  } catch (e) {
    console.error('Error in GET /profile:', e);
    res.status(500).json({ error: e.message });
  }
});

app.delete('/profile/:userId', async (req, res) => {
  const userId = req.params.userId;
  try {
    await withHanaConnection(async (conn) => {
      await execSQL(conn, `DELETE FROM "${SCHEMA}"."Users" WHERE "user_id" = ?`, [userId]);
    });
    res.json({ status: 'ok', deleted: userId });
  } catch (e) {
    console.error('Error in DELETE /profile:', e);
    res.status(500).json({ error: e.message });
  }
});

async function insertSessionRecord(conn, item) {
  const sessionId = item.session_id || uuidv4();
  const userId = item.user_id || 'anonymous';
  const deviceId = item.device_id || 'ZENSOLE_ESP32';
  const mode = item.mode || 'Normal';
  const acupointFocus = item.acupoint_focus || 'Arch';
  const targetTemp = Number(item.target_temp ?? 38.0);
  const matchAccuracy = Number(item.match_accuracy ?? 0.0);
  const pressureData = item.pressure_data || [];
  const zones = computeZoneAverages(pressureData);

  const insertSessionSql = `
    INSERT INTO "${SCHEMA}"."PressureSessions"
    ("session_id", "user_id", "device_id", "mode", "acupoint_focus", "target_temp", "match_accuracy", "avg_pressure", "peak_pressure", "pressure_data")
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  `;
  await execSQL(conn, insertSessionSql, [
    sessionId,
    userId,
    deviceId,
    mode,
    acupointFocus,
    targetTemp,
    matchAccuracy,
    zones.avg,
    zones.peak,
    JSON.stringify(pressureData),
  ]);

  const zoneMap = {
    toe: zones.toe,
    ball: zones.ball,
    arch: zones.arch,
    heel: zones.heel,
  };
  const insertReadingSql = `
    INSERT INTO "${SCHEMA}"."FootReadings"
    ("reading_id", "session_id", "user_id", "zone", "pressure_raw", "temperature", "mode")
    VALUES (?, ?, ?, ?, ?, ?, ?)
  `;
  for (const [zone, pressureRaw] of Object.entries(zoneMap)) {
    await execSQL(conn, insertReadingSql, [
      uuidv4(),
      sessionId,
      userId,
      zone,
      pressureRaw,
      targetTemp,
      mode,
    ]);
  }
  return sessionId;
}

app.post('/session', requireFields(['user_id', 'pressure_data']), async (req, res) => {
  try {
    const sessionId = await withHanaConnection((conn) => insertSessionRecord(conn, req.body));
    res.json({ status: 'ok', session_id: sessionId });
  } catch (e) {
    console.error('Error in POST /session:', e);
    res.status(500).json({ error: e.message });
  }
});

app.post('/sessions/batch', requireFields(['sessions']), async (req, res) => {
  const { sessions } = req.body;
  if (!Array.isArray(sessions) || sessions.length === 0) {
    return res.status(400).json({ error: 'sessions must be a non-empty array' });
  }
  try {
    const insertedIds = await withHanaConnection(async (conn) => {
      const ids = [];
      for (const s of sessions) {
        ids.push(await insertSessionRecord(conn, s));
      }
      return ids;
    });
    res.json({ status: 'ok', count: insertedIds.length, session_ids: insertedIds });
  } catch (e) {
    console.error('Error in POST /sessions/batch:', e);
    res.status(500).json({ error: e.message });
  }
});

app.get('/sessions', async (req, res) => {
  const limit = Math.min(Number(req.query.limit) || 50, 200);
  try {
    const rows = await withHanaConnection(async (conn) => {
      const sql = `
        SELECT TOP ${limit} "session_id", "user_id", "device_id", "mode", "acupoint_focus",
               "target_temp", "match_accuracy", "avg_pressure", "peak_pressure", "pressure_data", "created_at"
        FROM "${SCHEMA}"."PressureSessions"
        ORDER BY "created_at" DESC
      `;
      return execSQL(conn, sql);
    });
    res.json({
      status: 'ok',
      sessions: (rows || []).map((r) => ({
        session_id: r.session_id ?? r.SESSION_ID,
        user_id: r.user_id ?? r.USER_ID,
        device_id: r.device_id ?? r.DEVICE_ID,
        mode: r.mode ?? r.MODE,
        acupoint_focus: r.acupoint_focus ?? r.ACUPOINT_FOCUS,
        target_temp: Number(r.target_temp ?? r.TARGET_TEMP ?? 38.0),
        match_accuracy: Number(r.match_accuracy ?? r.MATCH_ACCURACY ?? 0),
        avg_pressure: Number(r.avg_pressure ?? r.AVG_PRESSURE ?? 0),
        peak_pressure: Number(r.peak_pressure ?? r.PEAK_PRESSURE ?? 0),
        pressure_data: JSON.parse(r.pressure_data ?? r.PRESSURE_DATA ?? '[]'),
        created_at: r.created_at ?? r.CREATED_AT,
      })),
    });
  } catch (e) {
    console.error('Error in GET /sessions:', e);
    res.status(500).json({ error: e.message });
  }
});

app.get('/analytics', async (req, res) => {
  try {
    const analytics = await withHanaConnection(async (conn) => {
      const zoneSql = `
        SELECT "zone",
               ROUND(AVG("pressure_raw"), 2) AS "avg_pressure",
               MAX("pressure_raw") AS "peak_pressure",
               COUNT(*) AS "sample_count"
        FROM "${SCHEMA}"."FootReadings"
        GROUP BY "zone"
      `;
      const modeSql = `
        SELECT "mode",
               COUNT(*) AS "session_count",
               ROUND(AVG("avg_pressure"), 2) AS "mean_pressure",
               ROUND(AVG("match_accuracy"), 1) AS "mean_match_accuracy"
        FROM "${SCHEMA}"."PressureSessions"
        GROUP BY "mode"
      `;
      const [zones, modes] = await Promise.all([
        execSQL(conn, zoneSql),
        execSQL(conn, modeSql),
      ]);
      return { zones, modes };
    });
    res.json({ status: 'ok', analytics });
  } catch (e) {
    console.error('Error in GET /analytics:', e);
    res.status(500).json({ error: e.message });
  }
});

const PORT = process.env.PORT || 4000;
app.listen(PORT, () => {
  console.log(`SootheFoot SAP HANA Cloud backend running on port ${PORT}`);
});
