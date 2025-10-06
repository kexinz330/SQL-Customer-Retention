/* ================================================================
   SALES TRENDS — core analysis queries
   Dataset: OnlineRetail.clean_tx  (cleaned transactional data)
   Notes:
   - clean_tx already excludes credit notes (returns) and invalid rows
   - Quantity > 0, UnitPrice > 0, CustomerID is not NULL
   - If your clean_tx does NOT contain TotalAmount, we recompute it
================================================================ */

-- 1. Use Database
USE OnlineRetail;


-- 2. Monthly Revenue (calendar month buckets)
CREATE OR REPLACE VIEW v_monthly_revenue AS
SELECT
  DATE_FORMAT(InvoiceDate, '%Y-%m')                          AS ym,
  ROUND(SUM(Quantity * UnitPrice), 2)                        AS revenue,
  COUNT(DISTINCT InvoiceNo)                                  AS orders,
  COUNT(DISTINCT CustomerID)                                 AS customers
FROM clean_tx
GROUP BY ym
ORDER BY ym;


-- 3. Year–Month trend (separate year & month columns)
SELECT
  YEAR(InvoiceDate)                                          AS yr,
  MONTH(InvoiceDate)                                         AS mo,
  ROUND(SUM(Quantity * UnitPrice), 2)                        AS revenue,
  COUNT(DISTINCT InvoiceNo)                                  AS orders,
  COUNT(DISTINCT CustomerID)                                 AS customers
FROM clean_tx
GROUP BY yr, mo
ORDER BY yr, mo;


-- 4. Top 10 products by UNITS sold
CREATE OR REPLACE VIEW v_top_products_units AS
SELECT
  StockCode,
  ANY_VALUE(Description)                                     AS Description,
  SUM(Quantity)                                              AS units_sold,
  ROUND(SUM(Quantity * UnitPrice), 2)                        AS revenue
FROM clean_tx
GROUP BY StockCode
ORDER BY units_sold DESC, revenue DESC
LIMIT 10;


-- 5. Top 10 products by REVENUE
CREATE OR REPLACE VIEW v_top_products_revenue AS
SELECT
  StockCode,
  ANY_VALUE(Description)                                     AS Description,
  ROUND(SUM(Quantity * UnitPrice), 2)                        AS revenue,
  SUM(Quantity)                                              AS units_sold
FROM clean_tx
GROUP BY StockCode
ORDER BY revenue DESC, units_sold DESC
LIMIT 10;


-- 6. Revenue by Country (ranking)
CREATE OR REPLACE VIEW v_country_revenue AS
SELECT
  Country,
  ROUND(SUM(Quantity * UnitPrice), 2)                        AS revenue,
  COUNT(DISTINCT InvoiceNo)                                  AS orders,
  COUNT(DISTINCT CustomerID)                                 AS customers
FROM clean_tx
GROUP BY Country
ORDER BY revenue DESC, customers DESC;


-- 7. Quarterly Seasonality (average revenue per quarter)
CREATE OR REPLACE VIEW v_quarterly_seasonality AS
SELECT
  CONCAT('Q', QUARTER(InvoiceDate)) AS quarter,
  ROUND(SUM(Quantity * UnitPrice), 2) AS total_revenue,
  COUNT(DISTINCT InvoiceNo) AS total_orders,
  COUNT(DISTINCT CustomerID) AS unique_customers
FROM clean_tx
GROUP BY QUARTER(InvoiceDate)
ORDER BY QUARTER(InvoiceDate);


/* ================================================================
   OPTIONAL: Cumulative Revenue Over Time
   ---------------------------------------------------------------
   Notes:
   - Useful for multi-year trend or KPI tracking.
   - Omitted here because this dataset covers only one year.
   - Can be re-enabled if extended data (multi-year) is available.
================================================================= */

/*
CREATE OR REPLACE VIEW v_cumulative_revenue AS
WITH monthly AS (
  SELECT
    DATE_FORMAT(InvoiceDate, '%Y-%m') AS ym,
    ROUND(SUM(Quantity * UnitPrice), 2) AS revenue
  FROM clean_tx
  GROUP BY ym
)
SELECT
  ym,
  revenue,
  ROUND(SUM(revenue) OVER (ORDER BY ym), 2) AS cumulative_revenue
FROM monthly
ORDER BY ym;
*/