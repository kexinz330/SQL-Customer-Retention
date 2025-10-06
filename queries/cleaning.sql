-- 1. Select database
USE OnlineRetail;


-- 2.Inspect basic structure & data quality

-- Count total rows in the raw dataset
SELECT COUNT(*) AS total_rows FROM transactions;

-- Check for missing or empty values across all fields
SELECT
  SUM(CASE WHEN InvoiceNo  IS NULL OR TRIM(InvoiceNo)  = '' THEN 1 ELSE 0 END) AS missing_invoiceno,
  SUM(CASE WHEN StockCode  IS NULL OR TRIM(StockCode)  = '' THEN 1 ELSE 0 END) AS missing_stockcode,
  SUM(CASE WHEN Description IS NULL OR TRIM(Description)= '' THEN 1 ELSE 0 END) AS missing_description,
  SUM(CASE WHEN Quantity   IS NULL THEN 1 ELSE 0 END) AS missing_quantity,
  SUM(CASE WHEN InvoiceDate IS NULL THEN 1 ELSE 0 END) AS missing_invoicedate,
  SUM(CASE WHEN UnitPrice  IS NULL THEN 1 ELSE 0 END) AS missing_unitprice,
  SUM(CASE WHEN CustomerID IS NULL OR TRIM(CustomerID) = '' THEN 1 ELSE 0 END) AS missing_customerid,
  SUM(CASE WHEN Country    IS NULL OR TRIM(Country)    = '' THEN 1 ELSE 0 END) AS missing_country
FROM transactions;

-- Check for duplicate records
-- 1) Strict row-level duplicates (robust to NUlLs)
SELECT
  COUNT(*) - COUNT(DISTINCT CONCAT_WS('|',
    COALESCE(TRIM(InvoiceNo),'<NULL>'),
    COALESCE(TRIM(StockCode),'<NULL>'),
    COALESCE(TRIM(Description),'<NULL>'),
    COALESCE(Quantity, -999999),
    COALESCE(DATE_FORMAT(InvoiceDate,'%Y-%m-%d %H:%i:%s'),'<NULL>'),
    COALESCE(UnitPrice, -999999.99),
    COALESCE(TRIM(CustomerID),'<NULL>'),
    COALESCE(TRIM(Country),'<NULL>')
  )) AS strict_duplicate_rows
FROM transactions;

-- 2) Business-level duplicates (exclude credit notes; normalize whitespace)
WITH norm AS (
  SELECT
    TRIM(InvoiceNo) AS InvoiceNo, TRIM(StockCode) AS StockCode, UnitPrice
  FROM transactions
  WHERE InvoiceNo NOT LIKE 'C%'  -- exclude returns (Credit Notes = returns/refunds)
)
SELECT
  COUNT(*) AS total_lines,
  COUNT(DISTINCT CONCAT_WS('|', InvoiceNo, StockCode, UnitPrice)) AS distinct_lines,
  COUNT(*) - COUNT(DISTINCT CONCAT_WS('|', InvoiceNo, StockCode, UnitPrice)) AS business_duplicates
FROM norm;

-- 3) Show top repeating groups for manual inspection
WITH norm AS (
  SELECT TRIM(InvoiceNo) AS InvoiceNo, TRIM(StockCode) AS StockCode, UnitPrice
  FROM transactions
  WHERE InvoiceNo NOT LIKE 'C%'
)
SELECT InvoiceNo, StockCode, UnitPrice, COUNT(*) AS line_count
FROM transactions
GROUP BY InvoiceNo, StockCode, UnitPrice
HAVING COUNT(*) > 1
ORDER BY line_count DESC, InvoiceNo
LIMIT 10;


-- 3.Clean Data

/* ==============================================
   A) Remove strict row-level duplicates
   ------------------------------------------------
   Rationale:
   - Rows that are 100% identical across all columns
     are most likely import duplicates.
   - Use ROW_NUMBER() so the rule for keeping one row
     is explicit and auditable.
================================================= */
CREATE OR REPLACE VIEW v_no_strict_dups AS
SELECT *
FROM (
  SELECT
    t.*,
    ROW_NUMBER() OVER (
      PARTITION BY
        InvoiceNo, StockCode, Description, Quantity,
        InvoiceDate, UnitPrice, CustomerID, Country
      ORDER BY InvoiceDate  -- deterministic keeper: earliest timestamp
    ) AS rn
  FROM transactions t
) s
WHERE rn = 1;

/* ==============================================
   B) Normalize business-level duplicates
   ------------------------------------------------
   Rationale:
   - Within the same invoice, the same product can appear
     in multiple rows (split entry, partial picking, etc.).
   - For analysis, collapse those repeated line items by
     (InvoiceNo, StockCode [, UnitPrice]) and sum quantities.
   - Exclude credit notes (InvoiceNo starting with 'C'),
     because they represent returns/refunds.
   - Keep a representative Description/Customer/Country via ANY_VALUE.
================================================= */
CREATE OR REPLACE VIEW v_invoice_lines_normalized AS
SELECT
  TRIM(InvoiceNo)                AS InvoiceNo,
  TRIM(StockCode)                AS StockCode,
  ANY_VALUE(Description)         AS Description,  -- representative text
  SUM(Quantity)                  AS Quantity,     -- merge split lines
  MAX(InvoiceDate)               AS InvoiceDate,  -- invoice-level timestamp
  MAX(UnitPrice)                 AS UnitPrice,    -- use AVG() if multi-price exists
  ANY_VALUE(CustomerID)          AS CustomerID,
  ANY_VALUE(Country)             AS Country,
  SUM(Quantity) * MAX(UnitPrice) AS TotalAmount
FROM v_no_strict_dups
WHERE InvoiceNo NOT LIKE 'C%'   -- exclude returns (credit notes)
GROUP BY TRIM(InvoiceNo), TRIM(StockCode), UnitPrice;

/* ==============================================
   C) Final clean view for downstream analysis
   ------------------------------------------------
   Rationale:
   - Apply core quality filters (positive qty/price, known customer).
   - This is the single source of truth for analysis notebooks,
     dashboards, and SQL queries.
================================================= */
CREATE OR REPLACE VIEW clean_tx AS
SELECT *
FROM v_invoice_lines_normalized
WHERE CustomerID IS NOT NULL
  AND Quantity  > 0
  AND UnitPrice > 0;

/* ==============================================
   D) Sanity checks after normalization
   ------------------------------------------------
   Rationale:
   - Validate scale reduction at each stage.
   - Ensure invoice/product lines are no longer duplicated.
================================================= */

-- Row counts at each stage
SELECT
  (SELECT COUNT(*) FROM transactions)               AS raw_rows,
  (SELECT COUNT(*) FROM v_no_strict_dups)           AS no_strict_dups_rows,
  (SELECT COUNT(*) FROM v_invoice_lines_normalized) AS normalized_rows,
  (SELECT COUNT(*) FROM clean_tx)                   AS clean_rows;

-- After normalization, each (InvoiceNo, StockCode) ideally collapses to 1 row
SELECT InvoiceNo, StockCode, COUNT(*) AS lines_after
FROM clean_tx
GROUP BY InvoiceNo, StockCode
HAVING COUNT(*) > 1
ORDER BY lines_after DESC, InvoiceNo
LIMIT 10;