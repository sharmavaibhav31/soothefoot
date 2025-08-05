-- SAP HANA Cloud Schema for SootheFoot (Zensole)
-- Column-oriented tables optimized for analytical scans and time-series aggregation.

-- 1. User profiles and calibrated baseline pressure grids
CREATE COLUMN TABLE "Users" (
  "user_id"          NVARCHAR(36) PRIMARY KEY,
  "name"             NVARCHAR(120) NOT NULL DEFAULT '',
  "pressure_profile" NCLOB NOT NULL,
  "preferred_mode"   NVARCHAR(20) DEFAULT 'Normal',
  "updated_at"       TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Session-level summaries uploaded by the Flutter app
CREATE COLUMN TABLE "PressureSessions" (
  "session_id"     NVARCHAR(36) PRIMARY KEY,
  "user_id"        NVARCHAR(36) NOT NULL,
  "device_id"      NVARCHAR(64) DEFAULT 'ZENSOLE_ESP32',
  "mode"           NVARCHAR(20) DEFAULT 'Normal',
  "acupoint_focus" NVARCHAR(20) DEFAULT 'Arch',
  "target_temp"    DECIMAL(4, 1) DEFAULT 38.0,
  "match_accuracy" DECIMAL(5, 2) DEFAULT 0.0,
  "avg_pressure"   DECIMAL(6, 2) DEFAULT 0.0,
  "peak_pressure"  DECIMAL(6, 2) DEFAULT 0.0,
  "pressure_data"  NCLOB NOT NULL,
  "created_at"     TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 3. Zone-level time-series readings (Heel, Arch, Ball, Toe)
CREATE COLUMN TABLE "FootReadings" (
  "reading_id"    NVARCHAR(36) PRIMARY KEY,
  "session_id"    NVARCHAR(36) NOT NULL,
  "user_id"       NVARCHAR(36) NOT NULL,
  "ts"            TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "zone"          NVARCHAR(10) NOT NULL,
  "pressure_raw"  INTEGER NOT NULL,
  "temperature"   DECIMAL(4, 1) DEFAULT 38.0,
  "mode"          NVARCHAR(20) DEFAULT 'Normal'
);

-- Example SAP HANA Cloud Analytics Queries:

-- Average and peak pressure by foot zone for a session or user
-- SELECT "zone",
--        ROUND(AVG("pressure_raw"), 2) AS "avg_pressure",
--        MAX("pressure_raw") AS "peak_pressure",
--        COUNT(*) AS "sample_count"
-- FROM "FootReadings"
-- WHERE "session_id" = ?
-- GROUP BY "zone";

-- Usage and comfort trend by wellness mode
-- SELECT "mode",
--        COUNT(*) AS "session_count",
--        ROUND(AVG("avg_pressure"), 2) AS "mean_pressure",
--        ROUND(AVG("match_accuracy"), 1) AS "mean_match_accuracy"
-- FROM "PressureSessions"
-- GROUP BY "mode";

