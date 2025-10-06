# Customer Retention & Business Insights (SQL)

## Overview

This project analyzes customer behavior and business performance for an online retail company using SQL.
Starting from a raw transactional dataset, it walks through a full analytical workflow — from data cleaning and transformation to customer segmentation, cohort retention, and strategic insights.

The goal is to demonstrate **end-to-end SQL skills**:
data preparation → analytical querying → insight generation — all in pure SQL (MySQL 8).

---

## Dataset

**Source:** [Online Retail Dataset (UCI Machine Learning Repository)](https://archive.ics.uci.edu/ml/datasets/Online+Retail)

* 541,909 transaction records between **Dec 2010 – Dec 2011**
* Variables include `InvoiceNo`, `StockCode`, `Description`, `Quantity`, `InvoiceDate`, `UnitPrice`, `CustomerID`, and `Country`
* Each row represents one product item within an invoice

---

## Project Structure

```
SQL-Customer-Retention/
│
├── data/
│   └── OnlineRetail.csv
│
├── queries/
│   ├── setup.sql
│   ├── cleaning.sql
│   ├── analysis_sales_trend.sql
│   ├── customer_value.sql
│   ├── rfm_model.sql
│   ├── retention_analysis.sql
│   └── business_insights.sql
│
├── visualizations/            # (to be added later: Tableau dashboards)
│
├── README.md
└── report.pdf                 # optional summary or presentation
```

---

## Analytical Modules

| Query File                 | Purpose                                                                    |
| -------------------------- | -------------------------------------------------------------------------- |
| `setup.sql`                | Creates database & table, imports raw CSV                                  |
| `cleaning.sql`             | Cleans missing values, removes duplicates, filters invalid/return records  |
| `analysis_sales_trend.sql` | Tracks monthly & quarterly revenue, top products, top countries            |
| `customer_value.sql`       | Calculates total spend, total orders, and average order value per customer |
| `rfm_model.sql`            | Builds Recency–Frequency–Monetary segmentation                             |
| `retention_analysis.sql`   | Defines cohorts and computes monthly retention rates                       |
| `business_insights.sql`    | Produces Pareto (80/20), repeat-rate, and seasonality insights             |

---