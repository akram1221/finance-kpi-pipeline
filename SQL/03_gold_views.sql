-- ============================================================
-- PROJECT 3: FINANCE KPI REPORTING PIPELINE
-- File: 03_gold_views.sql
-- Purpose: Gold layer — KPI views with window functions for
--          YoY growth, rolling averages, and YTD cumulatives.
--          Powers the Power BI executive dashboard.
-- ============================================================

USE finance_analytics;
GO

-- ----------------------------------------------------------------
-- 1. MONTHLY REVENUE KPIs WITH YoY GROWTH
-- One row per (year-month, business_unit) with comparisons.
-- ----------------------------------------------------------------
CREATE OR ALTER VIEW vw_kpi_revenue_monthly AS
WITH monthly_aggregates AS (
    SELECT
        DATEFROMPARTS(YEAR(transaction_date), MONTH(transaction_date), 1)  AS month_start,
        YEAR(transaction_date)        AS year,
        MONTH(transaction_date)       AS month,
        business_unit,
        SUM(revenue_usd)              AS revenue,
        SUM(transaction_count)        AS transactions,
        COUNT(DISTINCT transaction_date) AS active_days
    FROM stg_revenue
    GROUP BY
        DATEFROMPARTS(YEAR(transaction_date), MONTH(transaction_date), 1),
        YEAR(transaction_date),
        MONTH(transaction_date),
        business_unit
)
SELECT
    month_start,
    year,
    month,
    business_unit,
    revenue,
    transactions,
    active_days,
    ROUND(revenue / NULLIF(transactions, 0), 2)            AS avg_revenue_per_transaction,
    -- Year-over-year: same month, previous year
    LAG(revenue, 12) OVER (PARTITION BY business_unit ORDER BY year, month) AS revenue_prior_year,
    ROUND(
        100.0 * (revenue - LAG(revenue, 12) OVER (PARTITION BY business_unit ORDER BY year, month))
        / NULLIF(LAG(revenue, 12) OVER (PARTITION BY business_unit ORDER BY year, month), 0),
        2
    ) AS yoy_growth_pct,
    -- Month-over-month
    LAG(revenue, 1) OVER (PARTITION BY business_unit ORDER BY year, month) AS revenue_prior_month,
    ROUND(
        100.0 * (revenue - LAG(revenue, 1) OVER (PARTITION BY business_unit ORDER BY year, month))
        / NULLIF(LAG(revenue, 1) OVER (PARTITION BY business_unit ORDER BY year, month), 0),
        2
    ) AS mom_growth_pct,
    -- Rolling 3-month average for trend smoothing
    AVG(revenue) OVER (
        PARTITION BY business_unit
        ORDER BY year, month
        ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
    ) AS revenue_3mo_rolling_avg
FROM monthly_aggregates;
GO

-- ----------------------------------------------------------------
-- 2. MONTHLY EXPENSES WITH CATEGORY BREAKDOWN
-- ----------------------------------------------------------------
CREATE OR ALTER VIEW vw_kpi_expenses_monthly AS
WITH monthly_aggregates AS (
    SELECT
        DATEFROMPARTS(YEAR(expense_date), MONTH(expense_date), 1) AS month_start,
        YEAR(expense_date)        AS year,
        MONTH(expense_date)       AS month,
        department,
        category,
        SUM(amount_usd)           AS expense_amount
    FROM stg_expenses
    GROUP BY
        DATEFROMPARTS(YEAR(expense_date), MONTH(expense_date), 1),
        YEAR(expense_date),
        MONTH(expense_date),
        department,
        category
)
SELECT
    month_start,
    year,
    month,
    department,
    category,
    expense_amount,
    -- Department total per month (for % of department spend)
    SUM(expense_amount) OVER (PARTITION BY month_start, department) AS department_month_total,
    ROUND(
        100.0 * expense_amount / NULLIF(SUM(expense_amount) OVER (PARTITION BY month_start, department), 0),
        2
    ) AS pct_of_department_spend,
    -- YoY change for same dept/category
    LAG(expense_amount, 12) OVER (PARTITION BY department, category ORDER BY year, month) AS expense_prior_year,
    ROUND(
        100.0 * (expense_amount - LAG(expense_amount, 12) OVER (PARTITION BY department, category ORDER BY year, month))
        / NULLIF(LAG(expense_amount, 12) OVER (PARTITION BY department, category ORDER BY year, month), 0),
        2
    ) AS yoy_change_pct
FROM monthly_aggregates;
GO

-- ----------------------------------------------------------------
-- 3. EXECUTIVE SUMMARY: P&L METRICS BY MONTH
-- The headline view for the CFO dashboard.
-- ----------------------------------------------------------------
CREATE OR ALTER VIEW vw_kpi_executive_summary AS
WITH revenue_monthly AS (
    SELECT
        DATEFROMPARTS(YEAR(transaction_date), MONTH(transaction_date), 1) AS month_start,
        SUM(revenue_usd) AS total_revenue
    FROM stg_revenue
    GROUP BY DATEFROMPARTS(YEAR(transaction_date), MONTH(transaction_date), 1)
),
expenses_monthly AS (
    SELECT
        DATEFROMPARTS(YEAR(expense_date), MONTH(expense_date), 1) AS month_start,
        SUM(amount_usd) AS total_expenses
    FROM stg_expenses
    GROUP BY DATEFROMPARTS(YEAR(expense_date), MONTH(expense_date), 1)
),
headcount_monthly AS (
    SELECT
        snapshot_date AS month_start,
        SUM(headcount) AS total_headcount
    FROM stg_headcount
    GROUP BY snapshot_date
)
SELECT
    r.month_start,
    YEAR(r.month_start)  AS year,
    MONTH(r.month_start) AS month,
    DATENAME(MONTH, r.month_start) AS month_name,
    r.total_revenue,
    e.total_expenses,
    r.total_revenue - e.total_expenses AS net_income,
    ROUND(100.0 * (r.total_revenue - e.total_expenses) / NULLIF(r.total_revenue, 0), 2) AS net_margin_pct,
    h.total_headcount,
    ROUND(r.total_revenue / NULLIF(h.total_headcount, 0), 2)  AS revenue_per_employee,
    ROUND(e.total_expenses / NULLIF(h.total_headcount, 0), 2) AS cost_per_employee,
    -- YTD cumulatives
    SUM(r.total_revenue) OVER (PARTITION BY YEAR(r.month_start) ORDER BY r.month_start) AS ytd_revenue,
    SUM(e.total_expenses) OVER (PARTITION BY YEAR(r.month_start) ORDER BY r.month_start) AS ytd_expenses,
    SUM(r.total_revenue - e.total_expenses) OVER (PARTITION BY YEAR(r.month_start) ORDER BY r.month_start) AS ytd_net_income,
    -- YoY net income comparison
    LAG(r.total_revenue - e.total_expenses, 12) OVER (ORDER BY r.month_start) AS net_income_prior_year,
    ROUND(
        100.0 * ((r.total_revenue - e.total_expenses) - LAG(r.total_revenue - e.total_expenses, 12) OVER (ORDER BY r.month_start))
        / NULLIF(LAG(r.total_revenue - e.total_expenses, 12) OVER (ORDER BY r.month_start), 0),
        2
    ) AS net_income_yoy_pct
FROM revenue_monthly r
LEFT JOIN expenses_monthly e ON r.month_start = e.month_start
LEFT JOIN headcount_monthly h ON r.month_start = h.month_start;
GO