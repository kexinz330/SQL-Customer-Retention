/* ================================================================
   RFM MODEL — CUSTOMER SEGMENTATION
   Dataset: OnlineRetail.clean_tx
   Purpose:
     - Compute Recency, Frequency, Monetary metrics per customer
     - Assign RFM scores (1–5) using NTILE()
================================================================= */

-- 1. Use Database
USE OnlineRetail;


-- 2. Define the snapshot date (latest invoice date)
-- This ensures recency is calculated relative to the dataset's end
CREATE OR REPLACE VIEW v_snapshot AS
SELECT MAX(InvoiceDate) AS snapshot_date
FROM clean_tx;

-- 3. Compute base R/F/M metrics
CREATE OR REPLACE VIEW v_rfm_base AS
SELECT
  t.CustomerID,
  DATEDIFF(MAX(s.snapshot_date), MAX(t.InvoiceDate))          AS recency,    -- days since last purchase
  COUNT(DISTINCT t.InvoiceNo)                            AS frequency,  -- number of purchases
  ROUND(SUM(t.Quantity * t.UnitPrice), 2)                AS monetary    -- total spending
FROM clean_tx t
CROSS JOIN v_snapshot s
GROUP BY t.CustomerID;


-- 4. Add scoring using NTILE(5)
-- NTILE(5) splits customers into 5 buckets (1 = lowest, 5 = highest)
CREATE OR REPLACE VIEW v_rfm_scored AS
SELECT
  CustomerID,
  recency,
  frequency,
  monetary,
  6 - NTILE(5) OVER (ORDER BY recency ASC) AS r_score,   -- lower recency is better -> invert
  NTILE(5)  OVER (ORDER BY frequency DESC) AS f_score,   -- higher is better
  NTILE(5)  OVER (ORDER BY monetary  DESC) AS m_score
FROM v_rfm_base;


-- 5. Compute total RFM score (optional)
CREATE OR REPLACE VIEW v_rfm_final AS
SELECT
  CustomerID,
  recency,
  frequency,
  monetary,
  r_score,
  f_score,
  m_score,
  (r_score + f_score + m_score) AS rfm_score
FROM v_rfm_scored
ORDER BY rfm_score DESC, monetary DESC;


-- 6. Quick check
SELECT
  COUNT(*) AS total_customers,
  ROUND(AVG(recency), 1)   AS avg_recency_days,
  ROUND(AVG(frequency), 2) AS avg_frequency,
  ROUND(AVG(monetary), 2)  AS avg_monetary
FROM v_rfm_base;