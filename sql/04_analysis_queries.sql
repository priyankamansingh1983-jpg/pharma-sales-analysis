-- =====================================================================
-- 04_analysis_queries.sql
-- Business questions answered with SQL on pharma_sales_clean / _long.
-- NOTE: territory is simulated from weekday, so East (Sunday only) covers
--       1 weekday while the other territories cover 2. Compare territories
--       on revenue PER SELLING DAY (Q6) as well as on totals.
-- =====================================================================

-- Q1. Overall KPIs
SELECT SUM(revenue)              AS total_revenue,
       SUM(total_prescriptions)  AS total_units,
       ROUND(AVG(revenue), 0)    AS avg_daily_revenue,
       COUNT(*)                  AS selling_days
FROM pharma_sales_clean;

-- Q2. Yearly revenue and year-over-year growth
WITH yearly AS (
    SELECT sale_year, SUM(revenue) AS revenue
    FROM pharma_sales_clean
    GROUP BY sale_year
)
SELECT sale_year,
       revenue,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY sale_year))
             / NULLIF(LAG(revenue) OVER (ORDER BY sale_year), 0), 1) AS yoy_growth_pct
FROM yearly
ORDER BY sale_year;

-- Q3. Monthly revenue with month-over-month growth
WITH monthly AS (
    SELECT DATE_TRUNC('month', sale_date)::DATE AS month_start,
           SUM(revenue) AS revenue
    FROM pharma_sales_clean
    GROUP BY 1
)
SELECT month_start,
       revenue,
       LAG(revenue) OVER (ORDER BY month_start) AS prev_month_revenue,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY month_start))
             / NULLIF(LAG(revenue) OVER (ORDER BY month_start), 0), 1) AS mom_growth_pct
FROM monthly
ORDER BY month_start;

-- Q4. Revenue by territory and year, with each territory's share of the year
SELECT sale_year,
       territory,
       SUM(revenue) AS revenue,
       ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (PARTITION BY sale_year), 1) AS pct_of_year
FROM pharma_sales_clean
GROUP BY sale_year, territory
ORDER BY sale_year, revenue DESC;

-- Q5. Sales rep leaderboard
SELECT sales_rep,
       territory,
       SUM(total_prescriptions) AS total_units,
       SUM(revenue)             AS revenue,
       RANK() OVER (ORDER BY SUM(revenue) DESC) AS revenue_rank
FROM pharma_sales_clean
GROUP BY sales_rep, territory
ORDER BY revenue_rank;

-- Q6. Fair territory comparison: revenue per selling day
SELECT territory,
       COUNT(*)                   AS selling_days,
       SUM(revenue)               AS total_revenue,
       ROUND(AVG(revenue), 0)     AS avg_revenue_per_day
FROM pharma_sales_clean
GROUP BY territory
ORDER BY avg_revenue_per_day DESC;

-- Q7. Target attainment against the flat daily target
SELECT territory,
       SUM(revenue)      AS revenue,
       SUM(daily_target) AS target,
       ROUND(100.0 * SUM(revenue) / SUM(daily_target), 1) AS attainment_pct
FROM pharma_sales_clean
GROUP BY territory
ORDER BY attainment_pct DESC;

-- Q8. Is the flat 2,500 target realistic? Share of days above target
SELECT COUNT(*) FILTER (WHERE revenue >= daily_target) AS days_hit_target,
       COUNT(*)                                        AS total_days,
       ROUND(100.0 * COUNT(*) FILTER (WHERE revenue >= daily_target) / COUNT(*), 1) AS pct_days_hit,
       PERCENTILE_CONT(0.5)  WITHIN GROUP (ORDER BY revenue) AS median_daily_revenue,
       PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY revenue) AS p75_daily_revenue
FROM pharma_sales_clean;

-- Q9. Top drug classes within each territory
WITH drug_rev AS (
    SELECT l.territory, l.atc_code, d.drug_class,
           SUM(l.units)   AS units,
           SUM(l.revenue) AS revenue
    FROM pharma_sales_long l
    JOIN dim_drug d USING (atc_code)
    GROUP BY l.territory, l.atc_code, d.drug_class
)
SELECT *
FROM (
    SELECT territory, atc_code, drug_class, units, revenue,
           RANK() OVER (PARTITION BY territory ORDER BY revenue DESC) AS rnk
    FROM drug_rev
) t
WHERE rnk <= 3
ORDER BY territory, rnk;

-- Q10. Drug mix: share of total revenue by therapeutic area
SELECT d.therapeutic_area,
       SUM(l.revenue) AS revenue,
       ROUND(100.0 * SUM(l.revenue) / SUM(SUM(l.revenue)) OVER (), 1) AS pct_of_total
FROM pharma_sales_long l
JOIN dim_drug d USING (atc_code)
GROUP BY d.therapeutic_area
ORDER BY revenue DESC;

-- Q11. 7-day moving average of daily revenue (smooths daily noise)
SELECT sale_date,
       revenue,
       ROUND(AVG(revenue) OVER (ORDER BY sale_date
                                ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 0) AS revenue_7d_avg
FROM pharma_sales_clean
ORDER BY sale_date;

-- Q12. Seasonality: average revenue by calendar month
SELECT sale_month,
       ROUND(AVG(revenue), 0) AS avg_daily_revenue,
       SUM(revenue)           AS total_revenue
FROM pharma_sales_clean
GROUP BY sale_month
ORDER BY sale_month;

-- Q13. Weekday pattern
SELECT weekday_name,
       ROUND(AVG(revenue), 0) AS avg_daily_revenue
FROM pharma_sales_clean
GROUP BY weekday_name
ORDER BY avg_daily_revenue DESC;

-- Q14. Best and worst 5 days ever
(SELECT 'Best'  AS bucket, sale_date, territory, revenue FROM pharma_sales_clean ORDER BY revenue DESC LIMIT 5)
UNION ALL
(SELECT 'Worst' AS bucket, sale_date, territory, revenue FROM pharma_sales_clean ORDER BY revenue ASC  LIMIT 5);
