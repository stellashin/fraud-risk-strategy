-- ================================
-- STEP 4. Exploratory Data Analysis (EDA) 
-- 4.1 Transaction Summary - Establish baseline transaction metrics and understand the overall scale of the transaction dataset. 
-- 4.1.1 What is the overall scale of the transaction portfolio? 
SELECT
    COUNT(*) AS total_transactions,
    ROUND(SUM(amt)::numeric, 2)
        AS total_transaction_amount,
    ROUND(AVG(amt)::numeric, 2)
        AS avg_transaction_amount,
    COUNT(DISTINCT cc_num) AS unique_cards,
    COUNT(DISTINCT merchant) AS unique_merchants,
    COUNT(DISTINCT category) AS unique_categories,
    COUNT(DISTINCT state) AS unique_states
FROM transactions_clean;
--4.1.2 How frequently do cardholders transact, and how much do they spend on avg? 
SELECT
    ROUND(
        COUNT(*)::numeric /
        NULLIF(COUNT(DISTINCT cc_num), 0), 2
    ) AS avg_transactions_per_card,
    ROUND(
        SUM(amt)::numeric /
        NULLIF(COUNT(DISTINCT cc_num), 0), 2
    ) AS avg_spending_per_card,
    ROUND(
        COUNT(*)::numeric /
        NULLIF(COUNT(DISTINCT merchant), 0), 2
    ) AS avg_transactions_per_merchant,
    ROUND(
        SUM(amt)::numeric /
        NULLIF(COUNT(DISTINCT merchant), 0), 2
    ) AS avg_amount_per_merchant
FROM transactions_clean;
-- 4.2 Descriptive Statistics 
-- 4.2.1 What is the typical transaction amount, and is the average influenced by unusually large transactions?
SELECT
    ROUND(AVG(amt)::numeric, 2)
        AS mean_amount,
    ROUND(
        (PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY amt))::numeric,
        2
    ) AS median_amount,
    ROUND(
        AVG(amt)::numeric -
        (PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY amt))::numeric,
        2
    ) AS mean_median_difference
FROM transactions_clean;
-- 4.2.2 How much do transaction amounts vary?
SELECT
    ROUND(AVG(amt)::numeric, 2)
        AS avg_amount,
    ROUND(STDDEV_SAMP(amt)::numeric, 2)
        AS stddev_amount,
    ROUND(VAR_SAMP(amt)::numeric, 2)
        AS variance_amount,
    ROUND(
        STDDEV_SAMP(amt)::numeric /
        NULLIF(AVG(amt)::numeric, 0) * 100,
        2
    ) AS coefficient_of_variation
FROM transactions_clean;
-- 4.2.3 What transaction amount thresholds distinguish typical transactions from unusually high-value transactions?
SELECT
    PERCENTILE_CONT(0.25)
        WITHIN GROUP (ORDER BY amt) AS p25,
    PERCENTILE_CONT(0.50)
        WITHIN GROUP (ORDER BY amt) AS p50,
    PERCENTILE_CONT(0.75)
        WITHIN GROUP (ORDER BY amt) AS p75,
    PERCENTILE_CONT(0.90)
        WITHIN GROUP (ORDER BY amt) AS p90,
    PERCENTILE_CONT(0.95)
        WITHIN GROUP (ORDER BY amt) AS p95,
    PERCENTILE_CONT(0.99)
        WITHIN GROUP (ORDER BY amt) AS p99,
    PERCENTILE_CONT(0.999)
        WITHIN GROUP (ORDER BY amt) AS p999,
    PERCENTILE_DISC(0.99)
        WITHIN GROUP (ORDER BY amt) AS p99_disc
FROM transactions_clean;
-- 4.3 Category Analysis: Identify transaction behavior, spending patterns, and financial concentration across transaction categories.
-- 4.3.1 Which transaction categories generate the highest transaction volume and spending?
SELECT
    category,
    COUNT(*) AS transaction_count,
    ROUND(SUM(amt)::numeric, 2) AS total_amount,
    ROUND(AVG(amt)::numeric, 2) AS avg_amount,
    COUNT(DISTINCT cc_num) AS unique_cards
FROM transactions_clean
GROUP BY category
ORDER BY total_amount DESC;
-- 4.3.2 Which categories account for the largest proportion of total transactions and financial activity?
SELECT
    category,
    COUNT(*) AS transaction_count,
    ROUND(
        COUNT(*) * 100.0 /
        NULLIF(
            (SELECT COUNT(*) FROM transactions_clean),
            0
        ), 2
    ) AS transaction_pct,
    ROUND(SUM(amt)::numeric, 2) AS total_amount,
    ROUND(
        SUM(amt)::numeric * 100 /
        NULLIF(
            (SELECT SUM(amt)::numeric
             FROM transactions_clean),
            0
        ), 2
    ) AS amount_pct
FROM transactions_clean
GROUP BY category
ORDER BY amount_pct DESC;
-- 4.3.3 Do typical transaction amounts and high-value thresholds differ across transaction categories?
SELECT
    category,
    COUNT(*) AS transaction_count,
    ROUND(AVG(amt)::numeric, 2)
        AS mean_amount,
    ROUND(
        (PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY amt))::numeric,
        2
    ) AS median_amount,
    ROUND(STDDEV_SAMP(amt)::numeric, 2)
        AS stddev_amount,
    ROUND(
        (PERCENTILE_CONT(0.95)
        WITHIN GROUP (ORDER BY amt))::numeric,
        2
    ) AS p95_amount,
    ROUND(
        (PERCENTILE_CONT(0.99)
        WITHIN GROUP (ORDER BY amt))::numeric,
        2
    ) AS p99_amount
FROM transactions_clean
GROUP BY category
ORDER BY p99_amount DESC;
-- 4.4 Merchant Analysis: Identify high-volume merchants and merchants with unusually high average transaction amounts.
-- 4.4.1 Which merchants account for the largest transaction amounts?
SELECT
    merchant,
    COUNT(*) AS transaction_count,
    ROUND(SUM(amt)::numeric, 2) AS total_amount,
    ROUND(AVG(amt)::numeric, 2) AS avg_amount,
    COUNT(DISTINCT cc_num) AS unique_cards
FROM transactions_clean
GROUP BY merchant
ORDER BY total_amount DESC
LIMIT 10;
-- 4.4.2 Which merchants have higher average transaction amounts than the overall portfolio?
SELECT
    merchant,
    COUNT(*) AS transaction_count,
    ROUND(AVG(amt)::numeric, 2) AS avg_amount,
    ROUND(
        (SELECT AVG(amt)::numeric
         FROM transactions_clean), 2
    ) AS overall_avg,
    ROUND(
        AVG(amt)::numeric -
        (SELECT AVG(amt)::numeric
         FROM transactions_clean), 2
    ) AS amount_difference
FROM transactions_clean
GROUP BY merchant
HAVING COUNT(*) >= 100
    AND AVG(amt) > (
        SELECT AVG(amt)
        FROM transactions_clean
    )
ORDER BY avg_amount DESC
LIMIT 10;
-- 4.5 Customer Analysis: Understand cardholder spending behavior and establish individual spending baselines for fraud detection.
-- 4.5.1 What are the typical spending patterns of each card?
SELECT
    cc_num,
    COUNT(*) AS transaction_count,
    ROUND(SUM(amt)::numeric, 2) AS total_amount,
    ROUND(AVG(amt)::numeric, 2) AS avg_amount,
    ROUND(
        (PERCENTILE_CONT(0.5)
        WITHIN GROUP (ORDER BY amt))::numeric, 2
    ) AS median_amount,
    ROUND(STDDEV_SAMP(amt)::numeric, 2)
        AS stddev_amount,
    COUNT(DISTINCT merchant) AS unique_merchants,
    COUNT(DISTINCT category) AS unique_categories
FROM transactions_clean
GROUP BY cc_num
ORDER BY total_amount DESC;
-- 4.5.2 Which cards have a transaction frequency within the top 5% of all cards?
WITH card_summary AS (
    SELECT
        cc_num,
        COUNT(*) AS transaction_count,
        ROUND(SUM(amt)::numeric, 2) AS total_amount,
        ROUND(AVG(amt)::numeric, 2) AS avg_amount
    FROM transactions_clean
    GROUP BY cc_num
)
SELECT *
FROM card_summary
WHERE transaction_count >= (
    SELECT PERCENTILE_CONT(0.95)
        WITHIN GROUP (ORDER BY transaction_count)
    FROM card_summary
)
ORDER BY transaction_count DESC;
-- 4.6 Geographic Analysis: Analyze transaction activity and spending patterns across geographic regions.
-- 4.6.1 Which states account for the largest transaction amounts?
SELECT
    state,
    COUNT(*) AS transaction_count,
    ROUND(SUM(amt)::numeric, 2) AS total_amount,
    ROUND(AVG(amt)::numeric, 2) AS avg_amount,
    COUNT(DISTINCT cc_num) AS unique_cards,
    ROUND(
        SUM(amt)::numeric /
        NULLIF(COUNT(DISTINCT cc_num), 0), 2
    ) AS avg_spending_per_card
FROM transactions_clean
GROUP BY state
ORDER BY total_amount DESC
LIMIT 10;
-- 4.6.2 How do spending patterns across transaction categories differ by state?
SELECT
    state,
    category,
    COUNT(*) AS transaction_count,
    ROUND(SUM(amt)::numeric, 2) AS total_amount,
    ROUND(AVG(amt)::numeric, 2) AS avg_amount
FROM transactions_clean
WHERE state IN ('TX', 'CA', 'NY')
GROUP BY state, category
ORDER BY state ASC, total_amount DESC;
-- 4.7 Demographic Analysis: Understand transaction patterns across demographic segments.
-- 4.7.1 How old was each cardholder at the time of the transaction?
SELECT
    trans_num,
    dob,
    trans_date_trans_time,
    EXTRACT(YEAR FROM AGE(
        trans_date_trans_time::date,
        dob::date
    )) AS customer_age
FROM transactions_clean
LIMIT 10;
-- 4.7.2 How do transaction patterns differ across age groups?
WITH age_data AS (
    SELECT
        cc_num,
        amt,
        EXTRACT(YEAR FROM AGE(
            trans_date_trans_time::date,
            dob::date
        )) AS customer_age
    FROM transactions_clean
),
age_groups AS (
    SELECT
        cc_num,
        amt,
        CASE
            WHEN customer_age IS NULL THEN 'Unknown'
            WHEN customer_age < 18 THEN 'Under 18'
            WHEN customer_age < 30 THEN '18-29'
            WHEN customer_age < 45 THEN '30-44'
            WHEN customer_age < 60 THEN '45-59'
            ELSE '60+'
        END AS age_group
    FROM age_data
)
SELECT
    age_group,
    COUNT(DISTINCT cc_num) AS unique_cards,
    COUNT(*) AS transaction_count,
    ROUND(SUM(amt)::numeric, 2) AS total_amount,
    ROUND(AVG(amt)::numeric, 2) AS avg_amount,
    ROUND(
        SUM(amt)::numeric /
        NULLIF(COUNT(DISTINCT cc_num), 0), 2
    ) AS avg_spending_per_card
FROM age_groups
GROUP BY age_group
ORDER BY total_amount DESC;
-- 4.8 Time-Series Analysis: Identify temporal transaction patterns and establish time-based baselines for fraud risk analysis.
-- 4.8.1 How do transaction volume and spending change over time?
SELECT
    DATE_TRUNC('month', trans_date_trans_time)::date
        AS transaction_month,
    COUNT(*) AS transaction_count,
    ROUND(SUM(amt)::numeric, 2) AS total_amount,
    ROUND(AVG(amt)::numeric, 2) AS avg_amount,
    COUNT(DISTINCT cc_num) AS unique_cards
FROM transactions_clean
GROUP BY transaction_month
ORDER BY transaction_month;
-- 4.8.2 Which days of the week have the highest transaction activity?
SELECT
    EXTRACT(ISODOW FROM trans_date_trans_time)
        AS day_number,
    TO_CHAR(trans_date_trans_time, 'FMDay')
        AS day_name,
    COUNT(*) AS transaction_count,
    ROUND(SUM(amt)::numeric, 2) AS total_amount,
    ROUND(AVG(amt)::numeric, 2) AS avg_amount
FROM transactions_clean
GROUP BY day_number, day_name
ORDER BY day_number;
-- 4.8.3 During which hours do customers make the most transactions?
SELECT
    EXTRACT(HOUR FROM trans_date_trans_time)
        AS transaction_hour,
    COUNT(*) AS transaction_count,
    ROUND(
        COUNT(*) * 100.0 /
        NULLIF((SELECT COUNT(*)
                FROM transactions_clean), 0), 2
    ) AS transaction_pct,
    ROUND(SUM(amt)::numeric, 2) AS total_amount,
    ROUND(AVG(amt)::numeric, 2) AS avg_amount
FROM transactions_clean
GROUP BY transaction_hour
ORDER BY transaction_hour;
-- 4.9 Transaction Distribution: Understand the distribution of transaction amounts to support fraud detection threshold development.
-- 4.9.1 How are transaction volume and financial exposure distributed across different transaction amount ranges?
WITH amount_groups AS (
    SELECT
        amt,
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
)
SELECT
    amount_group,
    COUNT(*) AS transaction_count,
    ROUND(
        COUNT(*) * 100.0 /
        NULLIF((SELECT COUNT(*) FROM amount_groups), 0), 2
    ) AS transaction_pct,
    ROUND(SUM(amt)::numeric, 2) AS total_amount,
    ROUND(
        SUM(amt)::numeric * 100 /
        NULLIF((SELECT SUM(amt)::numeric
                FROM amount_groups), 0), 2
    ) AS amount_pct,
    ROUND(AVG(amt)::numeric, 2) AS avg_amount
FROM amount_groups
GROUP BY amount_group
ORDER BY amount_group;
-- 4.9.2 What does the transaction amount distribution look like when divided into equal-width intervals?
SELECT
    WIDTH_BUCKET(amt, 0, 500, 10) AS amount_bucket,
    COUNT(*) AS transaction_count,
    MIN(amt) AS min_amount,
    MAX(amt) AS max_amount,
    ROUND(SUM(amt)::numeric, 2) AS total_amount
FROM transactions_clean
GROUP BY amount_bucket
ORDER BY amount_bucket;
-- 4.10 Outlier Analysis: Identify statistically unusual transactions and establish preliminary anomaly detection thresholds.
-- 4.10.1 How many transactions are unusually large based on the interquartile range?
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
        q1,
        q3,
        q3 - q1 AS iqr,
        q3 + 1.5 * (q3 - q1) AS upper_bound
    FROM quartiles
)
SELECT
    ROUND(q1::numeric, 2) AS q1,
    ROUND(q3::numeric, 2) AS q3,
    ROUND(iqr::numeric, 2) AS iqr,
    ROUND(upper_bound::numeric, 2) AS upper_bound,
    COUNT(*) FILTER (
        WHERE amt > upper_bound
    ) AS outlier_count,
    ROUND(
        COUNT(*) FILTER (WHERE amt > upper_bound)
        * 100.0 / NULLIF(COUNT(*), 0), 2
    ) AS outlier_pct,
    ROUND(
        (SUM(amt) FILTER (
            WHERE amt > upper_bound
        ))::numeric, 2
    ) AS outlier_amount
FROM transactions_clean
CROSS JOIN bounds
GROUP BY q1, q3, iqr, upper_bound;
-- 4.10.2 Which transactions deviate significantly from the average transaction amount?
WITH stats AS (
    SELECT
        AVG(amt) AS mean_amount,
        STDDEV_SAMP(amt) AS stddev_amount
    FROM transactions_clean
),
scored_transactions AS (
    SELECT
        trans_num,
        amt,
        mean_amount,
        stddev_amount,
        (amt - mean_amount) /
            NULLIF(stddev_amount, 0) AS z_score
    FROM transactions_clean
    CROSS JOIN stats
)
SELECT
    trans_num,
    amt,
    ROUND(mean_amount::numeric, 2) AS mean_amount,
    ROUND(stddev_amount::numeric, 2) AS stddev_amount,
    ROUND(z_score::numeric, 2) AS z_score
FROM scored_transactions
WHERE ABS(z_score) > 3
ORDER BY ABS(scored_transactions.z_score) DESC
LIMIT 20;
