-- existing views check 
SELECT table_name AS view_name
FROM information_schema.views
WHERE table_schema = 'public'
ORDER BY table_name;

-- executive overview 
CREATE OR REPLACE VIEW dashboard_overview AS
SELECT
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT cc_num) AS total_cards,
    COUNT(DISTINCT merchant_id) AS total_merchants,
    COUNT(*) FILTER (WHERE is_fraud = 1) AS fraud_count,
    COUNT(*) FILTER (WHERE is_fraud = 0) AS legitimate_count,
    SUM(amt) AS total_amount,
    SUM(amt) FILTER (WHERE is_fraud = 1) AS fraud_amount,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE is_fraud = 1)
        / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    ROUND(
        100.0 * SUM(amt) FILTER (WHERE is_fraud = 1)
        / NULLIF(SUM(amt), 0), 4
    ) AS fraud_amount_rate
FROM fact_transactions;

SELECT * FROM dashboard_overview;

-- monthly fraud risk 
CREATE OR REPLACE VIEW dashboard_monthly_risk AS
SELECT
    DATE_TRUNC('month', trans_date_trans_time)::date AS month,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (WHERE is_fraud = 1) AS fraud_count,
    SUM(amt) AS total_amount,
    SUM(amt) FILTER (WHERE is_fraud = 1) AS fraud_amount,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE is_fraud = 1)
        / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    ROUND(
        100.0 * SUM(amt) FILTER (WHERE is_fraud = 1)
        / NULLIF(SUM(amt), 0), 4
    ) AS fraud_amount_rate
FROM fact_transactions
GROUP BY 1;

SELECT *
FROM dashboard_monthly_risk
ORDER BY month;

-- category fraud risk 
CREATE OR REPLACE VIEW dashboard_category_risk AS
SELECT
    category,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (WHERE is_fraud = 1) AS fraud_count,
    SUM(amt) AS total_amount,
    SUM(amt) FILTER (WHERE is_fraud = 1) AS fraud_amount,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE is_fraud = 1)
        / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    ROUND(
        100.0 * SUM(amt) FILTER (WHERE is_fraud = 1)
        / NULLIF(SUM(amt), 0), 4
    ) AS fraud_amount_rate,
    ROUND(
        100.0 * SUM(amt) FILTER (WHERE is_fraud = 1)
        / NULLIF(SUM(SUM(amt) FILTER (WHERE is_fraud = 1)) OVER (), 0), 2
    ) AS fraud_amount_contribution
FROM fact_transactions
GROUP BY category;

SELECT *
FROM dashboard_category_risk
ORDER BY fraud_amount DESC;

-- state fraud risk 
CREATE OR REPLACE VIEW dashboard_state_risk AS
SELECT
    c.state,
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT c.customer_id) AS total_customers,
    COUNT(*) FILTER (WHERE t.is_fraud = 1) AS fraud_count,
    SUM(t.amt) AS total_amount,
    COALESCE(
        SUM(t.amt) FILTER (WHERE t.is_fraud = 1), 0
    ) AS fraud_amount,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE t.is_fraud = 1)
        / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    ROUND(
        100.0 * COALESCE(
            SUM(t.amt) FILTER (WHERE t.is_fraud = 1), 0
        ) / NULLIF(SUM(t.amt), 0), 4
    ) AS fraud_amount_rate
FROM fact_transactions t
INNER JOIN cards ca
    ON t.cc_num = ca.cc_num
INNER JOIN customers c
    ON ca.customer_id = c.customer_id
GROUP BY c.state;

SELECT *
FROM dashboard_state_risk
ORDER BY fraud_rate DESC;

-- hourly fraud risk 
CREATE OR REPLACE VIEW dashboard_hourly_risk AS
SELECT
    EXTRACT(HOUR FROM trans_date_trans_time)::integer AS transaction_hour,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (WHERE is_fraud = 1) AS fraud_count,
    SUM(amt) AS total_amount,
    COALESCE(
        SUM(amt) FILTER (WHERE is_fraud = 1), 0
    ) AS fraud_amount,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE is_fraud = 1)
        / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    ROUND(
        100.0 * COALESCE(
            SUM(amt) FILTER (WHERE is_fraud = 1), 0
        ) / NULLIF(SUM(amt), 0), 4
    ) AS fraud_amount_rate
FROM fact_transactions
GROUP BY 1;

SELECT *
FROM dashboard_hourly_risk
ORDER BY transaction_hour;

-- amount fraud risk 
CREATE OR REPLACE VIEW dashboard_amount_risk AS
WITH amount_groups AS (
    SELECT
        amt,
        is_fraud,
        CASE
            WHEN amt < 10 THEN '< $10'
            WHEN amt < 50 THEN '$10 - $49.99'
            WHEN amt < 100 THEN '$50 - $99.99'
            WHEN amt < 500 THEN '$100 - $499.99'
            WHEN amt < 1000 THEN '$500 - $999.99'
            ELSE '$1,000+'
        END AS amount_group,
        CASE
            WHEN amt < 10 THEN 1
            WHEN amt < 50 THEN 2
            WHEN amt < 100 THEN 3
            WHEN amt < 500 THEN 4
            WHEN amt < 1000 THEN 5
            ELSE 6
        END AS group_order
    FROM fact_transactions
)
SELECT
    amount_group,
    group_order,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (WHERE is_fraud = 1) AS fraud_count,
    SUM(amt) AS total_amount,
    COALESCE(
        SUM(amt) FILTER (WHERE is_fraud = 1), 0
    ) AS fraud_amount,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE is_fraud = 1)
        / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    ROUND(
        100.0 * COALESCE(
            SUM(amt) FILTER (WHERE is_fraud = 1), 0
        ) / NULLIF(SUM(amt), 0), 4
    ) AS fraud_amount_rate
FROM amount_groups
GROUP BY amount_group, group_order;

SELECT *
FROM dashboard_amount_risk
ORDER BY group_order;

-- dashboard data validation 
SELECT
    'Overview' AS data_source,
    SUM(total_transactions) AS total_transactions,
    SUM(fraud_count) AS fraud_count,
    SUM(total_amount) AS total_amount,
    SUM(fraud_amount) AS fraud_amount
FROM dashboard_overview
UNION ALL
SELECT 'Monthly',
    SUM(total_transactions),
    SUM(fraud_count),
    SUM(total_amount),
    SUM(fraud_amount)
FROM dashboard_monthly_risk
UNION ALL
SELECT 'Category',
    SUM(total_transactions),
    SUM(fraud_count),
    SUM(total_amount),
    SUM(fraud_amount)
FROM dashboard_category_risk
UNION ALL
SELECT 'State',
    SUM(total_transactions),
    SUM(fraud_count),
    SUM(total_amount),
    SUM(fraud_amount)
FROM dashboard_state_risk
UNION ALL
SELECT 'Hourly',
    SUM(total_transactions),
    SUM(fraud_count),
    SUM(total_amount),
    SUM(fraud_amount)
FROM dashboard_hourly_risk
UNION ALL
SELECT 'Amount',
    SUM(total_transactions),
    SUM(fraud_count),
    SUM(total_amount),
    SUM(fraud_amount)
FROM dashboard_amount_risk;

-- views validation 
SELECT 'merchant_fraud_summary' AS view_name,
    COUNT(*) AS row_count
FROM merchant_fraud_summary
UNION ALL
SELECT 'fraud_threshold_performance',
    COUNT(*)
FROM fraud_threshold_performance
UNION ALL
SELECT 'fraud_financial_performance',
    COUNT(*)
FROM fraud_financial_performance
UNION ALL
SELECT 'fraud_final_evaluation',
    COUNT(*)
FROM fraud_final_evaluation;

-- merchant fraud summary 
SELECT
    SUM(total_transactions) AS total_transactions,
    SUM(fraud_count) AS fraud_count,
    SUM(fraud_amount) AS fraud_amount
FROM merchant_fraud_summary;
-- threshold performance 
SELECT *
FROM fraud_threshold_performance
WHERE threshold = 60;
-- financial performance 
SELECT *
FROM fraud_financial_performance
WHERE threshold = 60;
-- final evaluation 
SELECT *
FROM fraud_final_evaluation;
