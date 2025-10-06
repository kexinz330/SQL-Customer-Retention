/* ================================================================
   CUSTOMER VALUE ANALYSIS
   Dataset: OnlineRetail.clean_tx
   Purpose:
     - Calculate total spending, number of orders, and average order value
       for each unique customer.
================================================================= */

-- 1. Use Database
USE OnlineRetail;


-- 2. Compute key customer-level metrics
CREATE OR REPLACE VIEW v_customer_value AS
SELECT
  CustomerID,
  COUNT(DISTINCT InvoiceNo) AS total_orders,                        -- number of unique invoices
  ROUND(SUM(Quantity * UnitPrice), 2) AS total_spent,               -- total revenue contributed
  ROUND(SUM(Quantity * UnitPrice) / COUNT(DISTINCT InvoiceNo), 2) AS avg_order_value  -- AOV per customer
FROM clean_tx
GROUP BY CustomerID
ORDER BY total_spent DESC;

-- 3. (Optional) Quick summary stats for validation
SELECT
  COUNT(*) AS total_customers,
  ROUND(AVG(total_spent), 2) AS avg_spent_per_customer,
  ROUND(AVG(avg_order_value), 2) AS avg_aov,
  ROUND(MAX(total_spent), 2) AS top_customer_spent
FROM v_customer_value;