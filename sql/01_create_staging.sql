-- =====================================================================
-- 01_create_staging.sql
-- Purpose : Create the raw staging table and load salesdaily.csv
-- Run in  : PostgreSQL (psql or pgAdmin)
-- Note    : Every column is TEXT on purpose. Raw data is loaded as-is and
--           cast/cleaned in 02_clean_transform.sql.
-- =====================================================================

DROP TABLE IF EXISTS stg_sales_daily;

CREATE TABLE stg_sales_daily (
    datum         TEXT,   -- sale date, e.g. 1/2/2014
    m01ab         TEXT,   -- anti-inflammatory (acetic acid derivatives)
    m01ae         TEXT,   -- anti-inflammatory (propionic acid derivatives)
    n02ba         TEXT,   -- analgesics (salicylic acid derivatives)
    n02be         TEXT,   -- analgesics (anilides, e.g. paracetamol)
    n05b          TEXT,   -- psycholeptics: anxiolytics
    n05c          TEXT,   -- psycholeptics: hypnotics & sedatives
    r03           TEXT,   -- obstructive airway disease drugs
    r06           TEXT,   -- antihistamines for systemic use
    year          TEXT,
    month         TEXT,
    hour          TEXT,
    weekday_name  TEXT
);

-- ---------------------------------------------------------------------
-- Load the CSV. Option A (psql, run from the repo root):
--   \copy stg_sales_daily FROM 'data/raw/salesdaily.csv' CSV HEADER
--
-- Option B (pgAdmin): right-click stg_sales_daily > Import/Export Data >
--   choose salesdaily.csv, Format = csv, Header = ON, Delimiter = ,
-- ---------------------------------------------------------------------

-- Quick check after loading
SELECT COUNT(*)        AS rows_loaded,
       MIN(datum)      AS first_raw_date,
       MAX(datum)      AS last_raw_date
FROM stg_sales_daily;
