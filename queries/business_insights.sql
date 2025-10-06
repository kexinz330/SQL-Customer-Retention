/* ================================================================
   BUSINESS INSIGHTS — Pareto, Repeat Rate, Seasonality
   Dataset: OnlineRetail.clean_tx
   MySQL 8 (window functions enabled)
================================================================ */

-- Use database
USE OnlineRetail;

/* ----------------------------------------------------------------
   1. Pareto / 80-20 Analysis (customer contribution by revenue)
      - Builds a ranked table of customers by Monetary (total spend)
      - Returns cumulative revenue share & cumulative customer share
      - v_pareto_80_20 summarizes “% of customers to reach 80% revenue”
---------------------------------------------------------------- */

-- Per-customer monetary (revenue)
CREATE OR REPLACE VIEW v_customer_monetary AS
SELECT
  CustomerID,
  ROUND(SUM(Quantity * UnitPrice), 2) AS monetary
FROM clean_tx
GROUP BY CustomerID;

-- Ranked contribution with cumulative shares
CREATE OR REPLACE VIEW v_pareto_customer_contrib AS
SELECT
  CustomerID,
  monetary,
  ROW_NUMBER() OVER (ORDER BY monetary DESC)                     AS rn,
  COUNT(*)     OVER ()                                           AS n_customers,
  SUM(monetary) OVER ()                                          AS total_revenue,
  SUM(monetary) OVER (ORDER BY monetary DESC)                    AS cum_revenue,
  ROUND(SUM(monetary) OVER (ORDER BY monetary DESC)
        / NULLIF(SUM(monetary) OVER (),0) * 100, 2)              AS cum_revenue_pct,
  -- Position-based cumulative share of customers (0..1]
  CUME_DIST() OVER (ORDER BY monetary DESC)                      AS cum_customer_share
FROM v_customer_monetary;

-- “What % of customers generate 80% of revenue?”
CREATE OR REPLACE VIEW v_pareto_80_20 AS
SELECT
  MIN(rn)                                                         AS customers_to_80pct,
  MAX(n_customers)                                                AS total_customers,
  ROUND(MIN(rn) / MAX(n_customers) * 100, 2)                      AS pct_customers_for_80pct
FROM v_pareto_customer_contrib
WHERE cum_revenue_pct >= 80;

-- Quick look (run ad-hoc)
-- SELECT * FROM v_pareto_80_20;
-- SELECT * FROM v_pareto_customer_contrib ORDER BY rn LIMIT 20;


------------------------------------------------------------------
-- 2. Countries ranked by repeat-purchase rate
--    Definition:
--      - Repeat customer = placed >= 2 distinct invoices in dataset
--    Output columns:
--      country, customers, repeat_customers, repeat_rate_pct, revenue
------------------------------------------------------------------
CREATE OR REPLACE VIEW v_country_repeat_rate AS
SELECT
  country,
  COUNT(*)                                                     AS customers,
  SUM(CASE WHEN orders >= 2 THEN 1 ELSE 0 END)                 AS repeat_customers,
  ROUND(100 * SUM(CASE WHEN orders >= 2 THEN 1 ELSE 0 END)
        / NULLIF(COUNT(*),0), 2)                               AS repeat_rate_pct,
  ROUND(SUM(revenue), 2)                                       AS revenue
FROM (
  SELECT
    Country  AS country,
    CustomerID,
    COUNT(DISTINCT InvoiceNo)                                  AS orders,
    SUM(Quantity * UnitPrice)                                  AS revenue
  FROM clean_tx
  GROUP BY Country, CustomerID
) s
GROUP BY country
ORDER BY repeat_rate_pct DESC, customers DESC;

-- Quick look:
-- SELECT * FROM v_country_repeat_rate ORDER BY repeat_rate_pct DESC, customers DESC LIMIT 20;


------------------------------------------------------------------
-- 3) Seasonality — average orders & revenue by month of year
--    (month-of-year buckets; averages across years if multi-year data)
--    Output columns: month_num (1-12), month_name (Jan..Dec),
--                    avg_orders, avg_revenue
------------------------------------------------------------------
CREATE OR REPLACE VIEW v_month_seasonality AS
SELECT
  mo                                                           AS month_num,
  DATE_FORMAT(STR_TO_DATE(mo, '%m'), '%b')                     AS month_name,
  ROUND(AVG(month_orders),   2)                                AS avg_orders,
  ROUND(AVG(month_revenue),  2)                                AS avg_revenue
FROM (
  SELECT
    YEAR(InvoiceDate)                                          AS yr,
    MONTH(InvoiceDate)                                         AS mo,
    COUNT(DISTINCT InvoiceNo)                                  AS month_orders,
    SUM(Quantity * UnitPrice)                                  AS month_revenue
  FROM clean_tx
  GROUP BY yr, mo
) t
GROUP BY mo, month_name
ORDER BY month_num;

-- Quick look:
-- SELECT * FROM v_month_seasonality ORDER BY month_num;