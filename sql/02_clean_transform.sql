-- =====================================================================
-- 02_clean_transform.sql
-- Purpose : Build pharma_sales_clean, the table the Power BI report reads.
-- IMPORTANT: Column names are unchanged so the existing .pbix keeps working:
--   sale_date, sale_year, sale_month, weekday_name, territory, sales_rep,
--   total_prescriptions, revenue, daily_target
--
-- SIMULATED FIELDS (the Kaggle data has no geography or reps):
--   territory, sales_rep, revenue (units x flat price), daily_target
-- =====================================================================

DROP TABLE IF EXISTS pharma_sales_clean;

CREATE TABLE pharma_sales_clean AS
WITH base AS (
    SELECT
        TO_DATE(datum, 'MM/DD/YYYY')               AS sale_date,  -- use 'YYYY-MM-DD' if your CSV differs
        year::INT                                  AS sale_year,
        month::INT                                 AS sale_month,
        weekday_name,
        -- NULLIF + COALESCE: blank cells become 0 instead of crashing the cast
        COALESCE(NULLIF(TRIM(m01ab), '')::NUMERIC, 0) AS m01ab,
        COALESCE(NULLIF(TRIM(m01ae), '')::NUMERIC, 0) AS m01ae,
        COALESCE(NULLIF(TRIM(n02ba), '')::NUMERIC, 0) AS n02ba,
        COALESCE(NULLIF(TRIM(n02be), '')::NUMERIC, 0) AS n02be,
        COALESCE(NULLIF(TRIM(n05b),  '')::NUMERIC, 0) AS n05b,
        COALESCE(NULLIF(TRIM(n05c),  '')::NUMERIC, 0) AS n05c,
        COALESCE(NULLIF(TRIM(r03),   '')::NUMERIC, 0) AS r03,
        COALESCE(NULLIF(TRIM(r06),   '')::NUMERIC, 0) AS r06
    FROM stg_sales_daily
)
SELECT
    sale_date,
    sale_year,
    sale_month,
    weekday_name,

    -- 1. Territory (simulated, based on day of week)
    CASE
        WHEN weekday_name IN ('Monday', 'Tuesday')     THEN 'South - Hyderabad & Bengaluru'
        WHEN weekday_name IN ('Wednesday', 'Thursday') THEN 'West - Mumbai & Pune'
        WHEN weekday_name IN ('Friday', 'Saturday')    THEN 'North - Delhi NCR'
        ELSE 'East - Kolkata'
    END AS territory,

    -- 2. Sales rep per territory (simulated)
    CASE
        WHEN weekday_name IN ('Monday', 'Tuesday')     THEN 'Karthik Reddy'
        WHEN weekday_name IN ('Wednesday', 'Thursday') THEN 'Priya Nair'
        WHEN weekday_name IN ('Friday', 'Saturday')    THEN 'Aarav Sharma'
        ELSE 'Ananya Das'
    END AS sales_rep,

    -- 3. Total units sold across all 8 drug classes
    --    (called total_prescriptions because the dashboard uses this name;
    --     it equals total boxes / units sold)
    (m01ab + m01ae + n02ba + n02be + n05b + n05c + r03 + r06) AS total_prescriptions,

    -- 4. Revenue = units x assumed flat price of 50 per unit (simulated)
    (m01ab + m01ae + n02ba + n02be + n05b + n05c + r03 + r06) * 50 AS revenue,

    -- 5. Flat daily target of 2,500 (simulated)
    2500 AS daily_target
FROM base;

-- ---------------------------------------------------------------------
-- Data quality checks
-- ---------------------------------------------------------------------
-- a) Row count must match the staging table
SELECT (SELECT COUNT(*) FROM stg_sales_daily)  AS staging_rows,
       (SELECT COUNT(*) FROM pharma_sales_clean) AS clean_rows;

-- b) No NULL dates, duplicate dates or negative values
SELECT COUNT(*) FILTER (WHERE sale_date IS NULL)         AS null_dates,
       COUNT(*) - COUNT(DISTINCT sale_date)              AS duplicate_dates,
       COUNT(*) FILTER (WHERE total_prescriptions < 0)   AS negative_units
FROM pharma_sales_clean;

-- c) Date range covered
SELECT MIN(sale_date) AS first_date, MAX(sale_date) AS last_date
FROM pharma_sales_clean;

SELECT * FROM pharma_sales_clean ORDER BY sale_date LIMIT 20;
