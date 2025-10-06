-- Create database and use it
CREATE DATABASE IF NOT EXISTS OnlineRetail;
USE OnlineRetail;


-- Create table structure
DROP TABLE IF EXISTS transactions;
CREATE TABLE transactions (
  InvoiceNo    VARCHAR(20),
  StockCode    VARCHAR(20),
  Description  TEXT,
  Quantity     INT,
  InvoiceDate  DATETIME,
  UnitPrice    DECIMAL(10,2),
  CustomerID   VARCHAR(20),
  Country      VARCHAR(100)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;


-- Enable local file
SET GLOBAL local_infile = 1;


-- Load data from CSV file into the table

-- NOTE:
--   • Update the file path below to the exact absolute path of your CSV file.
--   • Use double backslashes (\\) for Windows paths or forward slashes (/).
--   • CHARACTER SET latin1 prevents encoding errors with special characters.
--   • LINES TERMINATED BY '\r\n' works best for Windows-generated CSV files.
--   • Adjust the STR_TO_DATE() pattern if the date format differs.

TRUNCATE TABLE transactions;
LOAD DATA LOCAL INFILE 'C:\\Users\\kexin\\iCloudDrive\\Desktop\\ds projects\\SQL-Customer-Retention\\data\\OnlineRetail.csv'
INTO TABLE transactions
CHARACTER SET latin1
FIELDS TERMINATED BY ',' ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(InvoiceNo, StockCode, Description, Quantity, @InvoiceDate, UnitPrice, CustomerID, Country)
SET InvoiceDate = STR_TO_DATE(@InvoiceDate, '%m/%d/%Y %H:%i');


-- Verify data load
SELECT DATABASE();
SHOW TABLES;
SELECT COUNT(*) AS rows_loaded FROM transactions;
SELECT * FROM transactions LIMIT 5;