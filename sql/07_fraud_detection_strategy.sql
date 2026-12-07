-- ==============================
-- STEP 7. Fraud Detection Strategy
-- 7.1 Feature Engineering: Transform raw transaction data into meaningful risk indicators for fraud detection.
-- 7.1.1 Can unusual spending behavior and rapid transaction activity indicate potential fraud?
CREATE VIEW fraud_behavioral_features AS
WITH behavioral_features AS (
    SELECT
        trans_num,
        cc_num,
        trans_date_trans_time,
        amt,
        LAG(trans_date_trans_time) OVER (
            PARTITION BY cc_num
            ORDER BY trans_date_trans_time, trans_num
        ) AS previous_trans_time,
        AVG(amt) OVER (
            PARTITION BY cc_num
            ORDER BY trans_date_trans_time, trans_num
            ROWS BETWEEN 10 PRECEDING
                 AND 1 PRECEDING
        ) AS historical_avg,
        COUNT(*) OVER (
            PARTITION BY cc_num
            ORDER BY trans_date_trans_time, trans_num
            ROWS BETWEEN 10 PRECEDING
                 AND 1 PRECEDING
        ) AS historical_count,
        COUNT(*) OVER (
            PARTITION BY cc_num
            ORDER BY trans_date_trans_time
            RANGE BETWEEN INTERVAL '1 hour' PRECEDING
                  AND CURRENT ROW
            EXCLUDE GROUP
        ) + 1 AS transaction_count_1h,
        COUNT(*) OVER (
            PARTITION BY cc_num
            ORDER BY trans_date_trans_time
            RANGE BETWEEN INTERVAL '24 hours' PRECEDING
                  AND CURRENT ROW
            EXCLUDE GROUP
        ) + 1 AS transaction_count_24h,
        COALESCE(
            SUM(amt) OVER (
                PARTITION BY cc_num
                ORDER BY trans_date_trans_time
                RANGE BETWEEN INTERVAL '24 hours' PRECEDING
                      AND CURRENT ROW
                EXCLUDE GROUP
            ), 0
        ) + amt AS transaction_amount_24h,
        is_fraud
    FROM fact_transactions
)
SELECT
    trans_num,
    cc_num,
    trans_date_trans_time,
    amt,
    ROUND(
        EXTRACT(EPOCH FROM (
            trans_date_trans_time - previous_trans_time
        )) / 60, 2
    ) AS minutes_since_last_trans,
    historical_avg,
    historical_count,
    amt / NULLIF(historical_avg, 0) AS amount_ratio,
    transaction_count_1h,
    transaction_count_24h,
    transaction_amount_24h,
    is_fraud
FROM behavioral_features;

SELECT *
FROM fraud_behavioral_features
ORDER BY cc_num, trans_date_trans_time, trans_num
LIMIT 30;

SELECT
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT trans_num) AS unique_transactions,
    COUNT(DISTINCT cc_num) AS total_cards,
    COUNT(*) FILTER (
        WHERE is_fraud = 1
    ) AS fraud_count,
    SUM(amt) AS total_amount
FROM fraud_behavioral_features;
-- 7.1.2 Can transaction timing and geographic distance help identify potentially fraudulent transactions?
CREATE VIEW fraud_temporal_geo_features AS
SELECT
    t.trans_num,
    EXTRACT(HOUR FROM t.trans_date_trans_time)
        AS transaction_hour,
    EXTRACT(ISODOW FROM t.trans_date_trans_time)
        AS day_of_week,
    CASE
        WHEN EXTRACT(ISODOW FROM
             t.trans_date_trans_time) IN (6, 7)
        THEN 1 ELSE 0
    END AS is_weekend,
    CASE
        WHEN EXTRACT(HOUR FROM
             t.trans_date_trans_time) >= 22
          OR EXTRACT(HOUR FROM
             t.trans_date_trans_time) < 4
        THEN 1 ELSE 0
    END AS is_late_night,
    CASE
        WHEN c.lat IS NULL OR c.long IS NULL
          OR t.merch_lat IS NULL
          OR t.merch_long IS NULL
        THEN NULL
        ELSE 2 * 6371 * ASIN(
            SQRT(
                LEAST(1.0,
                    POWER(SIN(RADIANS(
                        t.merch_lat - c.lat
                    ) / 2), 2)
                    + COS(RADIANS(c.lat))
                    * COS(RADIANS(t.merch_lat))
                    * POWER(SIN(RADIANS(
                        t.merch_long - c.long
                    ) / 2), 2)
                )
            )
        )
    END AS distance_km
FROM fact_transactions AS t
INNER JOIN cards AS ca
    ON t.cc_num = ca.cc_num
INNER JOIN customers AS c
    ON ca.customer_id = c.customer_id;

SELECT *
FROM fraud_temporal_geo_features
LIMIT 20;

SELECT
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT trans_num) AS unique_transactions,
    MIN(distance_km) AS min_distance,
    MAX(distance_km) AS max_distance,
    AVG(distance_km) AS avg_distance,
    COUNT(*) FILTER (
        WHERE distance_km IS NULL
    ) AS missing_distance,
    SUM(is_late_night) AS late_night_transactions,
    SUM(is_weekend) AS weekend_transactions
FROM fraud_temporal_geo_features;

-- 7.1.3 Can historical fraud patterns associated with merchants and transaction categories help predict future fraud risk?
-- (a) Historical Merchant Risk 
CREATE VIEW historical_merchant_risk AS
SELECT
    merchant_id,
    COUNT(*) AS historical_transaction_count,
    COUNT(*) FILTER (
        WHERE is_fraud = 1
    ) AS historical_fraud_count,
    100.0 * COUNT(*) FILTER (
        WHERE is_fraud = 1
    ) / NULLIF(COUNT(*), 0)
        AS historical_fraud_rate
FROM fact_transactions
WHERE trans_date_trans_time < '2020-11-01'
GROUP BY merchant_id;

-- (b) Historical Category Risk 
CREATE VIEW historical_category_risk AS
SELECT
    category,
    COUNT(*) AS historical_transaction_count,
    COUNT(*) FILTER (
        WHERE is_fraud = 1
    ) AS historical_fraud_count,
    100.0 * COUNT(*) FILTER (
        WHERE is_fraud = 1
    ) / NULLIF(COUNT(*), 0)
        AS historical_fraud_rate
FROM fact_transactions
WHERE trans_date_trans_time < '2020-11-01'
GROUP BY category;

SELECT *
FROM historical_merchant_risk
ORDER BY historical_fraud_rate DESC
LIMIT 10;

SELECT *
FROM historical_category_risk
ORDER BY historical_fraud_rate DESC;

SELECT
    COUNT(*) AS total_groups,
    SUM(historical_transaction_count),
    SUM(historical_fraud_count)
FROM historical_merchant_risk;

-- 7.1.4 How can we combine all engineered features into a single dataset for fraud detection and strategy evaluation?
CREATE VIEW fraud_detection_features AS
SELECT
    t.trans_num,
    t.cc_num,
    t.merchant_id,
    t.category,
    t.trans_date_trans_time,
    t.amt,
    -- Behavioral Features
    b.minutes_since_last_trans,
    b.historical_avg,
    b.historical_count,
    b.amount_ratio,
    b.transaction_count_1h,
    b.transaction_count_24h,
    b.transaction_amount_24h,
    -- Temporal & Geographic Features
    g.transaction_hour,
    g.day_of_week,
    g.is_weekend,
    g.is_late_night,
    g.distance_km,
    -- Historical Risk Features
    m.historical_fraud_rate
        AS merchant_fraud_rate,
    c.historical_fraud_rate
        AS category_fraud_rate,
    m.historical_transaction_count
        AS merchant_history_count,
    c.historical_transaction_count
        AS category_history_count,
    -- Data Split
    CASE
        WHEN t.trans_date_trans_time < '2020-12-01'
        THEN 'Validation'
        ELSE 'Test'
    END AS data_split,
    -- Actual Label
    t.is_fraud
FROM fact_transactions AS t
LEFT JOIN fraud_behavioral_features AS b
    ON t.trans_num = b.trans_num
LEFT JOIN fraud_temporal_geo_features AS g
    ON t.trans_num = g.trans_num
LEFT JOIN historical_merchant_risk AS m
    ON t.merchant_id = m.merchant_id
LEFT JOIN historical_category_risk AS c
    ON t.category = c.category
WHERE t.trans_date_trans_time >= '2020-11-01'
  AND t.trans_date_trans_time < '2021-01-01';

-- (a) Data Integrity 
SELECT
    data_split,
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT trans_num) AS unique_transactions,
    COUNT(*) FILTER (
        WHERE is_fraud = 1
    ) AS fraud_count,
    SUM(amt) AS total_amount,
    SUM(amt) FILTER (
        WHERE is_fraud = 1
    ) AS fraud_amount
FROM fraud_detection_features
GROUP BY data_split;
-- (b) Feature Completeness 
SELECT
    COUNT(*) - COUNT(historical_avg)
        AS missing_historical_avg,
    COUNT(*) - COUNT(amount_ratio)
        AS missing_amount_ratio,
    COUNT(*) - COUNT(transaction_count_1h)
        AS missing_velocity,
    COUNT(*) - COUNT(distance_km)
        AS missing_distance,
    COUNT(*) - COUNT(merchant_fraud_rate)
        AS missing_merchant_risk,
    COUNT(*) - COUNT(category_fraud_rate)
        AS missing_category_risk
FROM fraud_detection_features;
-- 7.2 Rule-Based Detection: Develop fraud detection rules using engineered transaction features.
-- 7.2.1 Which transaction characteristics should trigger a fraud alert?
CREATE VIEW fraud_rule_flags AS
SELECT
    f.*,
    CASE
        WHEN amt >= 500
        THEN 1 ELSE 0
    END AS rule_high_amount,
    CASE
        WHEN amount_ratio >= 3
         AND historical_count >= 5
        THEN 1 ELSE 0
    END AS rule_unusual_spending,
    CASE
        WHEN transaction_count_1h >= 3
        THEN 1 ELSE 0
    END AS rule_high_velocity,
    CASE
        WHEN is_late_night = 1
        THEN 1 ELSE 0
    END AS rule_late_night,
    CASE
        WHEN merchant_fraud_rate >= 1
        THEN 1 ELSE 0
    END AS rule_risky_merchant,
    CASE
        WHEN category_fraud_rate >= 1
        THEN 1 ELSE 0
    END AS rule_risky_category
FROM fraud_detection_features AS f;

SELECT
    COUNT(*) AS total_transactions,
    SUM(rule_high_amount) AS high_amount_alerts,
    SUM(rule_unusual_spending) AS unusual_spending_alerts,
    SUM(rule_high_velocity) AS velocity_alerts,
    SUM(rule_late_night) AS late_night_alerts,
    SUM(rule_risky_merchant) AS risky_merchant_alerts,
    SUM(rule_risky_category) AS risky_category_alerts
FROM fraud_rule_flags
WHERE data_split = 'Validation';
-- 7.2.2 Which fraud detection rules are most effective at capturing fraudulent transactions while minimizing unnecessary alerts?
WITH rule_evaluation AS (
    SELECT
        r.rule_name,
        r.rule_flag,
        f.is_fraud,
        f.amt
    FROM fraud_rule_flags AS f
    CROSS JOIN LATERAL (
        VALUES
            ('R1 - High Amount',
             f.rule_high_amount),
            ('R2 - Unusual Spending',
             f.rule_unusual_spending),
            ('R3 - High Velocity',
             f.rule_high_velocity),
            ('R4 - Late Night',
             f.rule_late_night),
            ('R5 - Risky Merchant',
             f.rule_risky_merchant),
            ('R6 - Risky Category',
             f.rule_risky_category)
    ) AS r(rule_name, rule_flag)
    WHERE f.data_split = 'Validation'
),
rule_metrics AS (
    SELECT
        rule_name,
        COUNT(*) AS total_transactions,
        SUM(rule_flag) AS alert_count,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
        ) AS total_fraud_count,
        COUNT(*) FILTER (
            WHERE rule_flag = 1
              AND is_fraud = 1
        ) AS true_positives,
        COUNT(*) FILTER (
            WHERE rule_flag = 1
              AND is_fraud = 0
        ) AS false_positives,
        COALESCE(SUM(amt) FILTER (
            WHERE rule_flag = 1
              AND is_fraud = 1
        ), 0) AS captured_fraud_amount,
        SUM(amt) FILTER (
            WHERE is_fraud = 1
        ) AS total_fraud_amount
    FROM rule_evaluation
    GROUP BY rule_name
)
SELECT
    rule_name,
    alert_count,
    ROUND(
        100.0 * alert_count
        / NULLIF(total_transactions, 0), 2
    ) AS alert_rate,
    true_positives,
    false_positives,
    ROUND(
        100.0 * true_positives
        / NULLIF(alert_count, 0), 2
    ) AS precision,
    ROUND(
        100.0 * true_positives
        / NULLIF(total_fraud_count, 0), 2
    ) AS recall,
    captured_fraud_amount,
    ROUND(
        100.0 * captured_fraud_amount
        / NULLIF(total_fraud_amount, 0), 2
    ) AS fraud_amount_capture_rate
FROM rule_metrics
ORDER BY recall DESC;
-- 7.2.3 Can combining multiple fraud detection rules improve fraud capture while reducing unnecessary alerts?
WITH strategy_evaluation AS (
    SELECT
        s.strategy_name,
        s.strategy_flag,
        f.is_fraud,
        f.amt
    FROM fraud_rule_flags AS f
    CROSS JOIN LATERAL (
        VALUES
            ('S1 - High Amount',
             f.rule_high_amount),
            ('S2 - Amount OR Late Night',
             CASE
                 WHEN f.rule_high_amount = 1
                   OR f.rule_late_night = 1
                 THEN 1 ELSE 0
             END),
            ('S3 - Amount AND Late Night',
             CASE
                 WHEN f.rule_high_amount = 1
                  AND f.rule_late_night = 1
                 THEN 1 ELSE 0
             END),
            ('S4 - Balanced Strategy',
             CASE
                 WHEN f.rule_high_amount = 1
                   OR (
                       f.rule_late_night = 1
                       AND f.rule_risky_category = 1
                   )
                 THEN 1 ELSE 0
             END),
            ('S5 - Any Rule',
             CASE
                 WHEN f.rule_high_amount
                    + f.rule_unusual_spending
                    + f.rule_high_velocity
                    + f.rule_late_night
                    + f.rule_risky_merchant
                    + f.rule_risky_category >= 1
                 THEN 1 ELSE 0
             END)
    ) AS s(strategy_name, strategy_flag)
    WHERE f.data_split = 'Validation'
),
strategy_metrics AS (
    SELECT
        strategy_name,
        COUNT(*) AS total_transactions,
        SUM(strategy_flag) AS alert_count,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
        ) AS total_fraud_count,
        COUNT(*) FILTER (
            WHERE strategy_flag = 1
              AND is_fraud = 1
        ) AS true_positives,
        COUNT(*) FILTER (
            WHERE strategy_flag = 1
              AND is_fraud = 0
        ) AS false_positives,
        COALESCE(SUM(amt) FILTER (
            WHERE strategy_flag = 1
              AND is_fraud = 1
        ), 0) AS captured_fraud_amount,
        SUM(amt) FILTER (
            WHERE is_fraud = 1
        ) AS total_fraud_amount
    FROM strategy_evaluation
    GROUP BY strategy_name
)
SELECT
    strategy_name,
    alert_count,
    ROUND(
        100.0 * alert_count
        / NULLIF(total_transactions, 0), 2
    ) AS alert_rate,
    true_positives,
    false_positives,
    ROUND(
        100.0 * true_positives
        / NULLIF(alert_count, 0), 2
    ) AS precision,
    ROUND(
        100.0 * true_positives
        / NULLIF(total_fraud_count, 0), 2
    ) AS recall,
    captured_fraud_amount,
    ROUND(
        100.0 * captured_fraud_amount
        / NULLIF(total_fraud_amount, 0), 2
    ) AS fraud_amount_capture_rate
FROM strategy_metrics
ORDER BY strategy_name;
-- 7.3 Fraud Risk Scoring: Assign a risk score to each transaction based on multiple fraud risk indicators.
-- 7.3.1 How can a bank prioritize suspicious transactions based on their overall risk level?
CREATE VIEW fraud_risk_scores AS
SELECT
    f.*,
    (
        rule_high_amount * 35
        + rule_unusual_spending * 10
        + rule_high_velocity * 10
        + rule_late_night * 25
        + rule_risky_merchant * 5
        + rule_risky_category * 15
    ) AS risk_score
FROM fraud_rule_flags AS f;

SELECT
    COUNT(*) AS total_transactions,
    MIN(risk_score) AS min_score,
    MAX(risk_score) AS max_score,
    ROUND(AVG(risk_score), 2) AS avg_score,
    ROUND(AVG(risk_score) FILTER (
        WHERE is_fraud = 1
    ), 2) AS avg_fraud_score,
    ROUND(AVG(risk_score) FILTER (
        WHERE is_fraud = 0
    ), 2) AS avg_legitimate_score,
    COUNT(*) - COUNT(risk_score) AS missing_scores
FROM fraud_risk_scores
WHERE data_split = 'Validation';
-- 7.3.2 How can transactions be segmented into actionable risk levels based on their fraud risk scores?
-- (a) Create Risk Segments 
CREATE VIEW fraud_risk_segments AS
SELECT
    f.*,
    CASE
        WHEN risk_score >= 60 THEN 'High'
        WHEN risk_score >= 30 THEN 'Medium'
        ELSE 'Low'
    END AS risk_level
FROM fraud_risk_scores AS f;
-- (b) Evaluate Risk Segments 
WITH segment_metrics AS (
    SELECT
        risk_level,
        COUNT(*) AS transaction_count,
        ROUND(AVG(risk_score), 2)
            AS avg_risk_score,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
        ) AS fraud_count,
        SUM(amt) AS total_amount,
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
        ), 0) AS fraud_amount
    FROM fraud_risk_segments
    WHERE data_split = 'Validation'
    GROUP BY risk_level
)
SELECT
    risk_level,
    transaction_count,
    ROUND(
        100.0 * transaction_count
        / SUM(transaction_count) OVER (), 2
    ) AS transaction_pct,
    avg_risk_score,
    fraud_count,
    ROUND(
        100.0 * fraud_count
        / NULLIF(transaction_count, 0), 2
    ) AS fraud_rate,
    total_amount,
    fraud_amount,
    ROUND(
        100.0 * fraud_count
        / NULLIF(SUM(fraud_count) OVER (), 0), 2
    ) AS fraud_capture_rate,
    ROUND(
        100.0 * fraud_amount
        / NULLIF(SUM(fraud_amount) OVER (), 0), 2
    ) AS fraud_amount_capture_rate
FROM segment_metrics
ORDER BY avg_risk_score DESC;
-- 7.4 Detection Performance Evaluation: Evaluate fraud detection performance using a confusion matrix and key risk metrics.
-- 7.4.1 How accurately does the risk scoring system distinguish fraudulent transactions from legitimate transactions?
WITH predictions AS (
    SELECT
        t.threshold,
        f.is_fraud,
        CASE
            WHEN f.risk_score >= t.threshold
            THEN 1 ELSE 0
        END AS predicted_fraud
    FROM fraud_risk_scores AS f
    CROSS JOIN (VALUES (30), (60))
        AS t(threshold)
    WHERE f.data_split = 'Validation'
),
confusion_matrix AS (
    SELECT
        threshold,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
              AND predicted_fraud = 1
        ) AS tp,
        COUNT(*) FILTER (
            WHERE is_fraud = 0
              AND predicted_fraud = 1
        ) AS fp,
        COUNT(*) FILTER (
            WHERE is_fraud = 0
              AND predicted_fraud = 0
        ) AS tn,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
              AND predicted_fraud = 0
        ) AS fn
    FROM predictions
    GROUP BY threshold
)
SELECT
    threshold,
    tp,
    fp,
    tn,
    fn,
    ROUND(
        100.0 * (tp + tn)
        / NULLIF(tp + fp + tn + fn, 0), 2
    ) AS accuracy,
    ROUND(
        100.0 * tp
        / NULLIF(tp + fp, 0), 2
    ) AS precision,
    ROUND(
        100.0 * tp
        / NULLIF(tp + fn, 0), 2
    ) AS recall,
    ROUND(
        100.0 * fp
        / NULLIF(fp + tn, 0), 2
    ) AS false_positive_rate,
    ROUND(
        100.0 * fn
        / NULLIF(fn + tp, 0), 2
    ) AS false_negative_rate,
    ROUND(
        100.0 * 2 * tp
        / NULLIF(2 * tp + fp + fn, 0), 2
    ) AS f1_score
FROM confusion_matrix
ORDER BY threshold DESC;

-- 7.5 Threshold Opimization: Identify an appropriate risk score threshold that balances fraud detection performance and operational efficiency.
-- 7.5.1 Which risk score threshold provides the best balance between fraud capture and unnecessary alerts?
WITH predictions AS (
    SELECT
        t.threshold,
        f.is_fraud,
        f.amt,
        CASE
            WHEN f.risk_score >= t.threshold
            THEN 1 ELSE 0
        END AS predicted_fraud
    FROM fraud_risk_scores AS f
    CROSS JOIN GENERATE_SERIES(5, 100, 5)
        AS t(threshold)
    WHERE f.data_split = 'Validation'
),
threshold_metrics AS (
    SELECT
        threshold,
        COUNT(*) AS total_transactions,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
              AND predicted_fraud = 1
        ) AS tp,
        COUNT(*) FILTER (
            WHERE is_fraud = 0
              AND predicted_fraud = 1
        ) AS fp,
        COUNT(*) FILTER (
            WHERE is_fraud = 0
              AND predicted_fraud = 0
        ) AS tn,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
              AND predicted_fraud = 0
        ) AS fn,
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
              AND predicted_fraud = 1
        ), 0) AS captured_fraud_amount,
        SUM(amt) FILTER (
            WHERE is_fraud = 1
        ) AS total_fraud_amount
    FROM predictions
    GROUP BY threshold
)
SELECT
    threshold,
    tp + fp AS alert_count,
    ROUND(
        100.0 * (tp + fp)
        / total_transactions, 2
    ) AS alert_rate,
    tp,
    fp,
    fn,
    ROUND(
        100.0 * tp
        / NULLIF(tp + fp, 0), 2
    ) AS precision,
    ROUND(
        100.0 * tp
        / NULLIF(tp + fn, 0), 2
    ) AS recall,
    ROUND(
        100.0 * fp
        / NULLIF(fp + tn, 0), 2
    ) AS false_positive_rate,
    ROUND(
        200.0 * tp
        / NULLIF(2 * tp + fp + fn, 0), 2
    ) AS f1_score,
    captured_fraud_amount,
    ROUND(
        100.0 * captured_fraud_amount
        / NULLIF(total_fraud_amount, 0), 2
    ) AS fraud_amount_capture_rate
FROM threshold_metrics
ORDER BY threshold;

-- 7.5.2 Which threshold maximizes fraud amount capture while satisfying operational constraints?
-- (a) create view 
CREATE VIEW fraud_threshold_performance AS
WITH predictions AS (
    SELECT
        t.threshold,
        f.is_fraud,
        f.amt,
        CASE
            WHEN f.risk_score >= t.threshold
            THEN 1 ELSE 0
        END AS predicted_fraud
    FROM fraud_risk_scores AS f
    CROSS JOIN GENERATE_SERIES(5, 100, 5)
        AS t(threshold)
    WHERE f.data_split = 'Validation'
),
threshold_metrics AS (
    SELECT
        threshold,
        COUNT(*) AS total_transactions,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
              AND predicted_fraud = 1
        ) AS tp,
        COUNT(*) FILTER (
            WHERE is_fraud = 0
              AND predicted_fraud = 1
        ) AS fp,
        COUNT(*) FILTER (
            WHERE is_fraud = 0
              AND predicted_fraud = 0
        ) AS tn,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
              AND predicted_fraud = 0
        ) AS fn,
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
              AND predicted_fraud = 1
        ), 0) AS captured_fraud_amount,
        SUM(amt) FILTER (
            WHERE is_fraud = 1
        ) AS total_fraud_amount
    FROM predictions
    GROUP BY threshold
)
SELECT
    threshold,
    tp + fp AS alert_count,
    ROUND(
        100.0 * (tp + fp)
        / total_transactions, 2
    ) AS alert_rate,
    tp,
    fp,
    fn,
    ROUND(
        100.0 * tp
        / NULLIF(tp + fp, 0), 2
    ) AS precision,
    ROUND(
        100.0 * tp
        / NULLIF(tp + fn, 0), 2
    ) AS recall,
    ROUND(
        100.0 * fp
        / NULLIF(fp + tn, 0), 2
    ) AS false_positive_rate,
    ROUND(
        200.0 * tp
        / NULLIF(2 * tp + fp + fn, 0), 2
    ) AS f1_score,
    captured_fraud_amount,
    ROUND(
        100.0 * captured_fraud_amount
        / NULLIF(total_fraud_amount, 0), 2
    ) AS fraud_amount_capture_rate
FROM threshold_metrics
ORDER BY threshold;
-- (b) Eligible Thresholds 
SELECT *
FROM fraud_threshold_performance
WHERE alert_rate <= 2
  AND false_positive_rate <= 1
  AND fraud_amount_capture_rate >= 75
ORDER BY fraud_amount_capture_rate DESC;
-- (c) select optimal Thresold 
SELECT *
FROM fraud_threshold_performance
WHERE alert_rate <= 2
  AND false_positive_rate <= 1
  AND fraud_amount_capture_rate >= 75
ORDER BY fraud_amount_capture_rate DESC,
         alert_count ASC
LIMIT 1;
-- 7.6 Financial Loss Optimization: Minimize financial losses and fraud investigation costs while maintaining effective fraud detection.
-- 7.6.1 Which fraud detection threshold minimizes the bank's total estimated financial cost?
CREATE VIEW fraud_financial_performance AS
WITH cost_components AS (
    SELECT
        threshold,
        alert_count,
        fp,
        captured_fraud_amount,
        153182.19 - captured_fraud_amount
            AS undetected_fraud_loss,
        alert_count * 5
            AS investigation_cost,
        fp * 10
            AS false_positive_cost
    FROM fraud_threshold_performance
),
total_cost AS (
    SELECT
        *,
        undetected_fraud_loss
        + investigation_cost
        + false_positive_cost
            AS total_estimated_cost
    FROM cost_components
)
SELECT
    *,
    153182.19 - total_estimated_cost
        AS net_estimated_savings,
    ROUND(
        100.0 * (153182.19 - total_estimated_cost)
        / 153182.19, 2
    ) AS cost_reduction_rate
FROM total_cost;

SELECT *
FROM fraud_financial_performance
ORDER BY total_estimated_cost ASC;
-- 7.6.2 How does the optimal fraud detection threshold change under different financial and operational assumptions?
WITH scenarios AS (
    SELECT *
    FROM (
        VALUES
            ('Low Cost', 2, 3, 1.00),
            ('Base Case', 5, 10, 1.00),
            ('High Cost', 10, 20, 1.00),
            ('Conservative', 5, 10, 0.70)
    ) AS s(
        scenario,
        investigation_unit_cost,
        fp_unit_cost,
        prevention_rate
    )
),
cost_components AS (
    SELECT
        s.*,
        t.threshold,
        ROUND(
            t.captured_fraud_amount
            * s.prevention_rate, 2
        ) AS estimated_prevented_amount,
        ROUND(
            153182.19
            - t.captured_fraud_amount
            * s.prevention_rate, 2
        ) AS residual_fraud_loss,
        t.alert_count
        * s.investigation_unit_cost
            AS investigation_cost,
        t.fp * s.fp_unit_cost
            AS false_positive_cost
    FROM fraud_threshold_performance AS t
    CROSS JOIN scenarios AS s
    WHERE t.alert_rate <= 2
      AND t.false_positive_rate <= 1
      AND t.fraud_amount_capture_rate >= 75
),
total_cost AS (
    SELECT
        *,
        residual_fraud_loss
        + investigation_cost
        + false_positive_cost
            AS total_estimated_cost
    FROM cost_components
),
ranked_strategies AS (
    SELECT
        *,
        153182.19 - total_estimated_cost
            AS net_estimated_savings,
        ROW_NUMBER() OVER (
            PARTITION BY scenario
            ORDER BY total_estimated_cost ASC,
                     threshold DESC
        ) AS cost_rank
    FROM total_cost
)
SELECT *
FROM ranked_strategies
WHERE cost_rank = 1
ORDER BY scenario;
-- 7.6.3 Does the selected fraud detection strategy maintain its performance on a different time period?
CREATE VIEW fraud_final_evaluation AS
WITH predictions AS (
    SELECT
        data_split,
        is_fraud,
        amt,
        CASE
            WHEN risk_score >= 60
            THEN 1 ELSE 0
        END AS predicted_fraud
    FROM fraud_risk_scores
),
evaluation AS (
    SELECT
        data_split,
        COUNT(*) AS total_transactions,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
        ) AS total_fraud_count,
        SUM(amt) FILTER (
            WHERE is_fraud = 1
        ) AS total_fraud_amount,
        COUNT(*) FILTER (
            WHERE predicted_fraud = 1
        ) AS alert_count,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
              AND predicted_fraud = 1
        ) AS tp,
        COUNT(*) FILTER (
            WHERE is_fraud = 0
              AND predicted_fraud = 1
        ) AS fp,
        COUNT(*) FILTER (
            WHERE is_fraud = 0
              AND predicted_fraud = 0
        ) AS tn,
        COUNT(*) FILTER (
            WHERE is_fraud = 1
              AND predicted_fraud = 0
        ) AS fn,
        COALESCE(SUM(amt) FILTER (
            WHERE is_fraud = 1
              AND predicted_fraud = 1
        ), 0) AS captured_fraud_amount
    FROM predictions
    GROUP BY data_split
),
financial_metrics AS (
    SELECT
        *,
        total_fraud_amount
        - captured_fraud_amount
        + alert_count * 5
        + fp * 10 AS total_estimated_cost
    FROM evaluation
)
SELECT
    data_split,
    total_transactions,
    total_fraud_count,
    total_fraud_amount,
    alert_count,
    tp,
    fp,
    tn,
    fn,
    ROUND(
        100.0 * alert_count
        / NULLIF(total_transactions, 0), 2
    ) AS alert_rate,
    ROUND(
        100.0 * tp
        / NULLIF(tp + fp, 0), 2
    ) AS precision,
    ROUND(
        100.0 * tp
        / NULLIF(tp + fn, 0), 2
    ) AS recall,
    ROUND(
        100.0 * fp
        / NULLIF(fp + tn, 0), 2
    ) AS false_positive_rate,
    captured_fraud_amount,
    ROUND(
        100.0 * captured_fraud_amount
        / NULLIF(total_fraud_amount, 0), 2
    ) AS fraud_amount_capture_rate,
    total_estimated_cost,
    total_fraud_amount - total_estimated_cost
        AS net_estimated_savings,
    ROUND(
        100.0 * (
            total_fraud_amount
            - total_estimated_cost
        ) / NULLIF(total_fraud_amount, 0), 2
    ) AS cost_reduction_rate
FROM financial_metrics;

SELECT *
FROM fraud_final_evaluation
ORDER BY
    CASE
        WHEN data_split = 'Validation' THEN 1
        ELSE 2
    END;
-- 
-- ==============================
