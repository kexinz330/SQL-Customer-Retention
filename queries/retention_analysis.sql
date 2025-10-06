/* ================================================================
   RETENTION ANALYSIS — COHORTS & MONTHLY ACTIVE RATES
   Dataset: OnlineRetail.clean_tx
   Goal:
     1) Define cohort = first purchase month per customer
     2) For each cohort, compute monthly active customers and retention rate
     3) Provide both LONG (tidy) and WIDE (matrix) outputs
================================================================ */

-- 1. Use database
USE OnlineRetail;


-- 2. First purchase month (cohort) per customer
CREATE OR REPLACE VIEW v_cohort_first_purchase AS
SELECT
  CustomerID,
  DATE_SUB(DATE(MIN(InvoiceDate)), INTERVAL DAY(MIN(InvoiceDate)) - 1 DAY) AS cohort_month
FROM clean_tx
GROUP BY CustomerID;


-- 3. Activity month per customer (months they were active)
CREATE OR REPLACE VIEW v_cohort_activity AS
SELECT
  CustomerID,
  DATE_SUB(DATE(InvoiceDate), INTERVAL DAY(InvoiceDate) - 1 DAY) AS activity_month,
  COUNT(DISTINCT InvoiceNo) AS orders_in_month
FROM clean_tx
GROUP BY CustomerID, activity_month;


-- 4. Label each (customer, activity_month) with its cohort,
--    and compute months_since (0 = cohort month)
CREATE OR REPLACE VIEW v_cohort_labeled AS
SELECT
  a.CustomerID,
  f.cohort_month,
  a.activity_month,
  TIMESTAMPDIFF(MONTH, f.cohort_month, a.activity_month) AS months_since
FROM v_cohort_activity a
JOIN v_cohort_first_purchase f
  ON a.CustomerID = f.CustomerID
WHERE a.activity_month >= f.cohort_month;


-- 5. Cohort sizes (denominator) = number of customers in each cohort
CREATE OR REPLACE VIEW v_cohort_sizes AS
SELECT
  cohort_month,
  COUNT(DISTINCT CustomerID) AS cohort_size
FROM v_cohort_labeled
WHERE months_since = 0
GROUP BY cohort_month;

-- 6. Active customers per cohort per months_since (numerator)
CREATE OR REPLACE VIEW v_cohort_active AS
SELECT
  cohort_month,
  months_since,
  COUNT(DISTINCT CustomerID) AS active_customers
FROM v_cohort_labeled
GROUP BY cohort_month, months_since;

-- 7. Retention (LONG format): one row per (cohort_month, months_since)
--    retention_rate = active_customers / cohort_size
CREATE OR REPLACE VIEW v_retention_long AS
SELECT
  a.cohort_month,
  a.months_since,
  s.cohort_size,
  a.active_customers,
  ROUND(100 * a.active_customers / s.cohort_size, 2) AS retention_pct
FROM v_cohort_active a
JOIN v_cohort_sizes s
  ON a.cohort_month = s.cohort_month
WHERE a.months_since BETWEEN 0 AND 12   -- keep first 13 months (0..12), adjust as you wish
ORDER BY cohort_month, months_since;


-- 8. Retention (WIDE matrix): columns M0..M12 for months_since
--    Handy for heatmap-style display (e.g., in a BI tool or spreadsheet)
CREATE OR REPLACE VIEW v_retention_wide AS
SELECT
  s.cohort_month,
  s.cohort_size,
  ROUND(100 * MAX(CASE WHEN a.months_since = 0  THEN a.active_customers END) / s.cohort_size, 2) AS M0,
  ROUND(100 * MAX(CASE WHEN a.months_since = 1  THEN a.active_customers END) / s.cohort_size, 2) AS M1,
  ROUND(100 * MAX(CASE WHEN a.months_since = 2  THEN a.active_customers END) / s.cohort_size, 2) AS M2,
  ROUND(100 * MAX(CASE WHEN a.months_since = 3  THEN a.active_customers END) / s.cohort_size, 2) AS M3,
  ROUND(100 * MAX(CASE WHEN a.months_since = 4  THEN a.active_customers END) / s.cohort_size, 2) AS M4,
  ROUND(100 * MAX(CASE WHEN a.months_since = 5  THEN a.active_customers END) / s.cohort_size, 2) AS M5,
  ROUND(100 * MAX(CASE WHEN a.months_since = 6  THEN a.active_customers END) / s.cohort_size, 2) AS M6,
  ROUND(100 * MAX(CASE WHEN a.months_since = 7  THEN a.active_customers END) / s.cohort_size, 2) AS M7,
  ROUND(100 * MAX(CASE WHEN a.months_since = 8  THEN a.active_customers END) / s.cohort_size, 2) AS M8,
  ROUND(100 * MAX(CASE WHEN a.months_since = 9  THEN a.active_customers END) / s.cohort_size, 2) AS M9,
  ROUND(100 * MAX(CASE WHEN a.months_since = 10 THEN a.active_customers END) / s.cohort_size, 2) AS M10,
  ROUND(100 * MAX(CASE WHEN a.months_since = 11 THEN a.active_customers END) / s.cohort_size, 2) AS M11,
  ROUND(100 * MAX(CASE WHEN a.months_since = 12 THEN a.active_customers END) / s.cohort_size, 2) AS M12
FROM v_cohort_sizes s
LEFT JOIN v_cohort_active a
  ON s.cohort_month = a.cohort_month
GROUP BY s.cohort_month, s.cohort_size
ORDER BY s.cohort_month;


-- 9. Quick checks (run ad-hoc; not views)
-- A) Inspect first few cohorts (long format)
SELECT * FROM v_retention_long
ORDER BY cohort_month, months_since
LIMIT 50;

-- B) Heatmap-ready matrix (wide)
SELECT * FROM v_retention_wide
ORDER BY cohort_month;