-- ============================================================
-- PROJECT 3: FINANCE KPI REPORTING PIPELINE
-- File: 02_staging_views.sql
-- Purpose: Silver layer — read raw CSVs from data lake,
--          cast types, add audit columns.
-- Note:    Each CREATE OR ALTER VIEW must be its own batch (GO).
-- ============================================================

USE finance_analytics;
GO

-- ----------------------------------------------------------------
-- 1. STG_REVENUE — daily revenue per business unit
-- ----------------------------------------------------------------
CREATE OR ALTER VIEW stg_revenue AS
SELECT
    CAST(transaction_date AS DATE)                  AS transaction_date,
    business_unit,
    CAST(revenue_usd AS DECIMAL(18,2))              AS revenue_usd,
    CAST(transaction_count AS INT)                  AS transaction_count,
    'finance' AS source_domain,
    'revenue' AS source_dataset,
    CAST('2026-05-15' AS DATE) AS ingest_date
FROM OPENROWSET(
    BULK 'finance/revenue/ingest_date=2026-05-15/revenue.csv',
    DATA_SOURCE = 'FinanceLake',
    FORMAT = 'CSV',
    PARSER_VERSION = '2.0',
    HEADER_ROW = TRUE
) WITH (
    transaction_date    VARCHAR(20)  COLLATE Latin1_General_100_BIN2_UTF8,
    business_unit       VARCHAR(50)  COLLATE Latin1_General_100_BIN2_UTF8,
    revenue_usd         VARCHAR(20)  COLLATE Latin1_General_100_BIN2_UTF8,
    transaction_count   VARCHAR(20)  COLLATE Latin1_General_100_BIN2_UTF8
) AS r;
GO

-- ----------------------------------------------------------------
-- 2. STG_EXPENSES — daily expenses per department and category
-- ----------------------------------------------------------------
CREATE OR ALTER VIEW stg_expenses AS
SELECT
    CAST(expense_date AS DATE)                      AS expense_date,
    department,
    category,
    CAST(amount_usd AS DECIMAL(18,2))               AS amount_usd,
    'finance' AS source_domain,
    'expenses' AS source_dataset,
    CAST('2026-05-15' AS DATE) AS ingest_date
FROM OPENROWSET(
    BULK 'finance/expenses/ingest_date=2026-05-15/expenses.csv',
    DATA_SOURCE = 'FinanceLake',
    FORMAT = 'CSV',
    PARSER_VERSION = '2.0',
    HEADER_ROW = TRUE
) WITH (
    expense_date    VARCHAR(20)  COLLATE Latin1_General_100_BIN2_UTF8,
    department      VARCHAR(50)  COLLATE Latin1_General_100_BIN2_UTF8,
    category        VARCHAR(50)  COLLATE Latin1_General_100_BIN2_UTF8,
    amount_usd      VARCHAR(20)  COLLATE Latin1_General_100_BIN2_UTF8
) AS e;
GO

-- ----------------------------------------------------------------
-- 3. STG_HEADCOUNT — monthly headcount per department
-- ----------------------------------------------------------------
CREATE OR ALTER VIEW stg_headcount AS
SELECT
    CAST(snapshot_date AS DATE)                     AS snapshot_date,
    department,
    CAST(headcount AS INT)                          AS headcount,
    'hr' AS source_domain,
    'headcount' AS source_dataset,
    CAST('2026-05-15' AS DATE) AS ingest_date
FROM OPENROWSET(
    BULK 'hr/headcount/ingest_date=2026-05-15/headcount.csv',
    DATA_SOURCE = 'FinanceLake',
    FORMAT = 'CSV',
    PARSER_VERSION = '2.0',
    HEADER_ROW = TRUE
) WITH (
    snapshot_date   VARCHAR(20)  COLLATE Latin1_General_100_BIN2_UTF8,
    department      VARCHAR(50)  COLLATE Latin1_General_100_BIN2_UTF8,
    headcount       VARCHAR(20)  COLLATE Latin1_General_100_BIN2_UTF8
) AS h;
GO

-- ----------------------------------------------------------------
-- 4. VERIFICATION
-- ----------------------------------------------------------------
SELECT 'stg_revenue' AS view_name, COUNT(*) AS row_count FROM stg_revenue
UNION ALL
SELECT 'stg_expenses', COUNT(*) FROM stg_expenses
UNION ALL
SELECT 'stg_headcount', COUNT(*) FROM stg_headcount;

-- Expected:
--   stg_revenue:    5,480
--   stg_expenses:   50,031
--   stg_headcount:    324