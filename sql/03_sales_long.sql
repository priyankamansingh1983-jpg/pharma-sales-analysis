-- =====================================================================
-- 03_sales_long.sql
-- Purpose : Build a drug-level (long format) table plus a drug dimension
--           table, for product analysis and extra Power BI visuals.
-- Does NOT modify pharma_sales_clean, so the existing dashboard is safe.
-- =====================================================================

-- ---------------------------------------------------------------------
-- Dimension: ATC code -> drug class description
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS dim_drug;

CREATE TABLE dim_drug (
    atc_code     VARCHAR(5) PRIMARY KEY,
    drug_class   TEXT,
    therapeutic_area TEXT
);

INSERT INTO dim_drug (atc_code, drug_class, therapeutic_area) VALUES
('M01AB', 'Anti-inflammatory - acetic acid derivatives',  'Musculoskeletal'),
('M01AE', 'Anti-inflammatory - propionic acid derivatives','Musculoskeletal'),
('N02BA', 'Analgesics - salicylic acid derivatives',      'Pain / Nervous system'),
('N02BE', 'Analgesics - anilides (paracetamol)',          'Pain / Nervous system'),
('N05B',  'Psycholeptics - anxiolytics',                  'Nervous system'),
('N05C',  'Psycholeptics - hypnotics & sedatives',        'Nervous system'),
('R03',   'Drugs for obstructive airway diseases',        'Respiratory'),
('R06',   'Antihistamines for systemic use',              'Respiratory / Allergy');

-- ---------------------------------------------------------------------
-- Fact (long): one row per date x drug
-- Joins staging back to the clean table on date so territory, rep and
-- price logic stay defined in one place (02_clean_transform.sql).
-- ---------------------------------------------------------------------
DROP TABLE IF EXISTS pharma_sales_long;

CREATE TABLE pharma_sales_long AS
SELECT
    c.sale_date,
    c.sale_year,
    c.sale_month,
    c.weekday_name,
    c.territory,
    c.sales_rep,
    v.atc_code,
    v.units,
    v.units * 50 AS revenue          -- same flat price as 02_clean_transform.sql
FROM stg_sales_daily s
JOIN pharma_sales_clean c
  ON TO_DATE(s.datum, 'MM/DD/YYYY') = c.sale_date
CROSS JOIN LATERAL (VALUES
    ('M01AB', COALESCE(NULLIF(TRIM(s.m01ab), '')::NUMERIC, 0)),
    ('M01AE', COALESCE(NULLIF(TRIM(s.m01ae), '')::NUMERIC, 0)),
    ('N02BA', COALESCE(NULLIF(TRIM(s.n02ba), '')::NUMERIC, 0)),
    ('N02BE', COALESCE(NULLIF(TRIM(s.n02be), '')::NUMERIC, 0)),
    ('N05B',  COALESCE(NULLIF(TRIM(s.n05b),  '')::NUMERIC, 0)),
    ('N05C',  COALESCE(NULLIF(TRIM(s.n05c),  '')::NUMERIC, 0)),
    ('R03',   COALESCE(NULLIF(TRIM(s.r03),   '')::NUMERIC, 0)),
    ('R06',   COALESCE(NULLIF(TRIM(s.r06),   '')::NUMERIC, 0))
) AS v(atc_code, units);

CREATE INDEX idx_long_date ON pharma_sales_long (sale_date);
CREATE INDEX idx_long_atc  ON pharma_sales_long (atc_code);

-- ---------------------------------------------------------------------
-- Reconciliation: long table total must equal the clean table total
-- ---------------------------------------------------------------------
SELECT
    (SELECT SUM(total_prescriptions) FROM pharma_sales_clean) AS clean_units,
    (SELECT SUM(units)               FROM pharma_sales_long)  AS long_units,
    (SELECT COUNT(*) FROM pharma_sales_long)                  AS long_rows;   -- expect clean rows x 8
