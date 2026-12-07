-- ==============================
-- STEP 5. Fraud Risk Analysis
-- ==============================
-- 5.1 Fraud KPI Analysis 
-- 5.1.1 What is the overall level of fraud risk in the transaction portfolio? 
SELECT
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE is_fraud = 1
    ) AS fraud_count,
    COUNT(*) FILTER (
        WHERE is_fraud = 0
    ) AS legitimate_count,
    ROUND(
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    ROUND(SUM(amt)::numeric, 2)
        AS total_amount,
    ROUND(
        (SUM(amt) FILTER (
            WHERE is_fraud = 1
        ))::numeric, 2
    ) AS fraud_amount,
    ROUND(
        (SUM(amt) FILTER (
            WHERE is_fraud = 1
        ))::numeric * 100
        / NULLIF(SUM(amt)::numeric, 0), 4
    ) AS fraud_amount_rate,
    ROUND(
        (AVG(amt) FILTER (
            WHERE is_fraud = 1
        ))::numeric, 2
    ) AS avg_fraud_amount,
    ROUND(
        (AVG(amt) FILTER (
            WHERE is_fraud = 0
        ))::numeric, 2
    ) AS avg_legitimate_amount
FROM transactions_clean;
-- 5.2 Identify changes in fraud frequency and financial exposure over time.
-- 5.2.1 How does fraud risk change over time, and which months experience the highest fraud exposure?
SELECT
    DATE_TRUNC('month', trans_date_trans_time)::date
        AS transaction_month,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE is_fraud = 1
    ) AS fraud_count,
    ROUND(
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    ROUND(SUM(amt)::numeric, 2)
        AS total_amount,
    ROUND(
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
        ), 0)::numeric, 2
    ) AS fraud_amount,
    ROUND(
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
        ), 0)::numeric * 100
        / NULLIF(SUM(amt)::numeric, 0), 4
    ) AS fraud_amount_rate,
    ROUND(
        (AVG(amt) FILTER (
            WHERE is_fraud = 1
        ))::numeric, 2
    ) AS avg_fraud_amount
FROM transactions_clean
GROUP BY transaction_month
ORDER BY transaction_month;
-- 5.3 Category & Merchant Risk Analysis
-- 5.3.1 Which transaction categories have the highest fraud frequency and financial exposure?
SELECT
    category,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE is_fraud = 1
    ) AS fraud_count,
    ROUND(
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    ROUND(SUM(amt)::numeric, 2) AS total_amount,
    ROUND(
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
        ), 0)::numeric, 2
    ) AS fraud_amount,
    ROUND(
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
        ), 0)::numeric * 100
        / NULLIF(SUM(amt)::numeric, 0), 4
    ) AS fraud_amount_rate,
    ROUND(
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
        ), 0)::numeric * 100
        / NULLIF((
            SELECT SUM(amt)::numeric
            FROM transactions_clean
            WHERE is_fraud = 1
        ), 0), 2
    ) AS fraud_contribution_pct
FROM transactions_clean
GROUP BY category
ORDER BY fraud_rate DESC;
-- 5.3.2 Which merchants should be prioritized for fraud monitoring based on their fraud rates and transaction volume?
WITH overall_risk AS (
    SELECT
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0)
            AS overall_fraud_rate
    FROM transactions_clean
),
merchant_risk AS (
    SELECT
        merchant,
        COUNT(*) AS total_transactions,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
        ) AS fraud_count,
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0)
            AS fraud_rate,
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
        ), 0) AS fraud_amount
    FROM transactions_clean
    GROUP BY merchant
    HAVING COUNT(*) >= 100
)
SELECT
    merchant,
    total_transactions,
    fraud_count,
    ROUND(fraud_rate, 4) AS fraud_rate,
    ROUND(overall_fraud_rate, 4)
        AS overall_fraud_rate,
    ROUND(
        fraud_rate / NULLIF(overall_fraud_rate, 0), 2
    ) AS relative_risk,
    ROUND(fraud_amount::numeric, 2) AS fraud_amount
FROM merchant_risk
CROSS JOIN overall_risk
WHERE fraud_rate > overall_fraud_rate
ORDER BY merchant_risk.fraud_rate DESC
LIMIT 10;
-- 5.4 Cardholder Risk Analysis
-- 5.4.1 Which cards have the highest financial exposure to fraud?
WITH overall_risk AS (
    SELECT
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0)
            AS overall_fraud_rate
    FROM transactions_clean
),
card_risk AS (
    SELECT
        cc_num,
        COUNT(*) AS total_transactions,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
        ) AS fraud_count,
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0)
            AS fraud_rate,
        SUM(amt) AS total_amount,
        SUM(amt) FILTER (
            WHERE is_fraud = 1
        ) AS fraud_amount
    FROM transactions_clean
    GROUP BY cc_num
    HAVING COUNT(*) FILTER (WHERE is_fraud = 1) > 0
)
SELECT
    cc_num,
    total_transactions,
    fraud_count,
    ROUND(fraud_rate, 4) AS fraud_rate,
    ROUND(total_amount::numeric, 2) AS total_amount,
    ROUND(fraud_amount::numeric, 2) AS fraud_amount,
    ROUND(
        fraud_rate / NULLIF(overall_fraud_rate, 0), 2
    ) AS relative_risk
FROM card_risk
CROSS JOIN overall_risk
ORDER BY card_risk.fraud_amount DESC
LIMIT 10;
-- 5.4.2 How concentrated is fraud among cards experiencing repeated fraud incidents?
WITH card_summary AS (
    SELECT
        cc_num,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
        ) AS fraud_count,
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
        ), 0) AS fraud_amount
    FROM transactions_clean
    GROUP BY cc_num
),
card_segments AS (
    SELECT
        *,
        CASE
            WHEN fraud_count = 0 THEN '1. No Fraud'
            WHEN fraud_count = 1 THEN '2. Single Fraud'
            WHEN fraud_count <= 5 THEN '3. Repeat Fraud'
            WHEN fraud_count <= 10 THEN '4. Frequent Fraud'
            ELSE '5. Severe Repeat Fraud'
        END AS fraud_group
    FROM card_summary
)
SELECT
    fraud_group,
    COUNT(*) AS card_count,
    ROUND(
        COUNT(*) * 100.0 /
        NULLIF((SELECT COUNT(*) FROM card_summary), 0), 2
    ) AS card_pct,
    SUM(fraud_count) AS fraud_count,
    ROUND(SUM(fraud_amount)::numeric, 2) AS fraud_amount,
    ROUND(
        SUM(fraud_amount)::numeric * 100 /
        NULLIF((
            SELECT SUM(fraud_amount)::numeric
            FROM card_summary
        ), 0), 2
    ) AS fraud_contribution_pct
FROM card_segments
GROUP BY fraud_group
ORDER BY fraud_group;
-- 5.5 Geographic Risk Analysis
-- 5.5.1 Which states have elevated fraud risk relative to the overall portfolio?
WITH overall_risk AS (
    SELECT
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0)
            AS overall_fraud_rate,
        SUM(amt) FILTER (WHERE is_fraud = 1)
            AS overall_fraud_amount
    FROM transactions_clean
),
state_risk AS (
    SELECT
        state,
        COUNT(DISTINCT cc_num) AS unique_cards,
        COUNT(*) AS total_transactions,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
        ) AS fraud_count,
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0)
            AS fraud_rate,
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
        ), 0) AS fraud_amount
    FROM transactions_clean
    GROUP BY state
)
SELECT
    state,
    unique_cards,
    total_transactions,
    fraud_count,
    ROUND(fraud_rate, 4) AS fraud_rate,
    ROUND(fraud_amount::numeric, 2) AS fraud_amount,
    ROUND(
        fraud_amount::numeric * 100 /
        NULLIF(overall_fraud_amount::numeric, 0), 2
    ) AS fraud_contribution_pct,
    ROUND(
        fraud_rate /
        NULLIF(overall_fraud_rate, 0), 2
    ) AS relative_risk
FROM state_risk
CROSS JOIN overall_risk
ORDER BY state_risk.fraud_rate DESC
LIMIT 10;
-- 5.6 Temporal Fraud Analysis
-- 5.6.1 During which hours are transactions most vulnerable to fraud?
WITH overall_risk AS (
    SELECT
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0)
            AS overall_fraud_rate,
        SUM(amt) FILTER (WHERE is_fraud = 1)
            AS overall_fraud_amount
    FROM transactions_clean
),
hourly_risk AS (
    SELECT
        EXTRACT(HOUR FROM trans_date_trans_time)
            AS transaction_hour,
        COUNT(*) AS total_transactions,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
        ) AS fraud_count,
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0)
            AS fraud_rate,
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
        ), 0) AS fraud_amount
    FROM transactions_clean
    GROUP BY transaction_hour
)
SELECT
    transaction_hour,
    total_transactions,
    fraud_count,
    ROUND(fraud_rate, 4) AS fraud_rate,
    ROUND(fraud_amount::numeric, 2) AS fraud_amount,
    ROUND(
        fraud_amount::numeric * 100 /
        NULLIF(overall_fraud_amount::numeric, 0), 2
    ) AS fraud_contribution_pct,
    ROUND(
        fraud_rate /
        NULLIF(overall_fraud_rate, 0), 2
    ) AS relative_risk
FROM hourly_risk
CROSS JOIN overall_risk
ORDER BY transaction_hour;
-- 5.6.2 Does fraud risk vary across different days of the week?
SELECT
    EXTRACT(ISODOW FROM trans_date_trans_time)
        AS day_number,
    TO_CHAR(trans_date_trans_time, 'FMDay')
        AS day_name,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE is_fraud = 1
    ) AS fraud_count,
    ROUND(
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    ROUND(
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
        ), 0)::numeric, 2
    ) AS fraud_amount,
    ROUND(
        (AVG(amt) FILTER (
            WHERE is_fraud = 1
        ))::numeric, 2
    ) AS avg_fraud_amount
FROM transactions_clean
GROUP BY day_number, day_name
ORDER BY day_number;
-- 5.7 Transaction Amount Risk Analysis
-- 5.7.1 Which transaction amount ranges have the highest fraud risk and financial exposure?
WITH amount_groups AS (
    SELECT
        amt,
        is_fraud,
        CASE
            WHEN amt IS NULL OR amt < 0 THEN '0. Invalid'
            WHEN amt < 10 THEN '1. Very Low'
            WHEN amt < 50 THEN '2. Low'
            WHEN amt < 100 THEN '3. Medium'
            WHEN amt < 500 THEN '4. High'
            WHEN amt < 1000 THEN '5. Very High'
            ELSE '6. Extreme'
        END AS amount_group
    FROM transactions_clean
),
overall_risk AS (
    SELECT
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0)
            AS overall_fraud_rate,
        SUM(amt) FILTER (WHERE is_fraud = 1)
            AS overall_fraud_amount
    FROM transactions_clean
),
group_risk AS (
    SELECT
        amount_group,
        COUNT(*) AS total_transactions,
        COUNT(*) FILTER (WHERE is_fraud = 1)
            AS fraud_count,
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0)
            AS fraud_rate,
        SUM(amt) AS total_amount,
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
        ), 0) AS fraud_amount
    FROM amount_groups
    GROUP BY amount_group
)
SELECT
    amount_group,
    total_transactions,
    fraud_count,
    ROUND(fraud_rate, 4) AS fraud_rate,
    ROUND(total_amount::numeric, 2) AS total_amount,
    ROUND(fraud_amount::numeric, 2) AS fraud_amount,
    ROUND(
        fraud_amount::numeric * 100 /
        NULLIF(overall_fraud_amount::numeric, 0), 2
    ) AS fraud_contribution_pct,
    ROUND(
        fraud_rate /
        NULLIF(overall_fraud_rate, 0), 2
    ) AS relative_risk
FROM group_risk
CROSS JOIN overall_risk
ORDER BY amount_group;
-- 5.7.2 How much actual fraud is captured by the IQR-based outlier threshold?
WITH quartiles AS (
    SELECT
        PERCENTILE_CONT(0.25)
            WITHIN GROUP (ORDER BY amt) AS q1,
        PERCENTILE_CONT(0.75)
            WITHIN GROUP (ORDER BY amt) AS q3
    FROM transactions_clean
),
bounds AS (
    SELECT
        q3 + 1.5 * (q3 - q1) AS upper_bound
    FROM quartiles
),
classified AS (
    SELECT
        amt,
        is_fraud,
        CASE
            WHEN amt > upper_bound THEN 'Outlier'
            ELSE 'Normal Range'
        END AS transaction_group
    FROM transactions_clean
    CROSS JOIN bounds
)
SELECT
    transaction_group,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (WHERE is_fraud = 1)
        AS fraud_count,
    ROUND(
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    ROUND(
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
        ), 0)::numeric, 2
    ) AS fraud_amount,
    ROUND(
        COUNT(*) FILTER (WHERE is_fraud = 1)
        * 100.0 / NULLIF((
            SELECT COUNT(*)
            FROM transactions_clean
            WHERE is_fraud = 1
        ), 0), 2
    ) AS fraud_capture_rate,
    ROUND(
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
        ), 0)::numeric * 100 /
        NULLIF((
            SELECT SUM(amt)::numeric
            FROM transactions_clean
            WHERE is_fraud = 1
        ), 0), 2
    ) AS fraud_amount_capture_rate
FROM classified
GROUP BY transaction_group;
-- 5.8 Financial Exposure Analysis
-- 5.8.1 What proportion of total fraud exposure is concentrated among the highest-value fraudulent transactions?
WITH fraud_transactions AS (
    SELECT amt
    FROM transactions_clean
    WHERE is_fraud = 1
),
thresholds AS (
    SELECT
        MIN(amt) AS min_amount,
        PERCENTILE_CONT(0.80)
            WITHIN GROUP (ORDER BY amt) AS p80,
        PERCENTILE_CONT(0.90)
            WITHIN GROUP (ORDER BY amt) AS p90,
        PERCENTILE_CONT(0.95)
            WITHIN GROUP (ORDER BY amt) AS p95,
        PERCENTILE_CONT(0.99)
            WITHIN GROUP (ORDER BY amt) AS p99
    FROM fraud_transactions
),
exposure_groups AS (
    SELECT '1. All Fraud' AS exposure_group,
           min_amount AS amount_threshold
    FROM thresholds
    UNION ALL
    SELECT '2. Top 20%', p80
    FROM thresholds
    UNION ALL
    SELECT '3. Top 10%', p90
    FROM thresholds
    UNION ALL
    SELECT '4. Top 5%', p95
    FROM thresholds
    UNION ALL
    SELECT '5. Top 1%', p99
    FROM thresholds
)
SELECT
    exposure_group,
    ROUND(amount_threshold::numeric, 2)
        AS amount_threshold,
    COUNT(*) AS fraud_count,
    ROUND(
        COUNT(*) * 100.0 / NULLIF((
            SELECT COUNT(*)
            FROM fraud_transactions
        ), 0), 2
    ) AS fraud_count_pct,
    ROUND(SUM(amt)::numeric, 2)
        AS fraud_amount,
    ROUND(
        SUM(amt)::numeric * 100 / NULLIF((
            SELECT SUM(amt)::numeric
            FROM fraud_transactions
        ), 0), 2
    ) AS fraud_amount_pct
FROM fraud_transactions
CROSS JOIN exposure_groups
WHERE amt >= amount_threshold
GROUP BY exposure_group, amount_threshold
ORDER BY exposure_group;
