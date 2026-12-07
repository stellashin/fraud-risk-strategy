-- ==============================
-- STEP 6. Advanced SQL & Database Design
-- 6.1 Relational Database Design 
-- 6.1.1 How should transaction data be organized to reduce redundancy and support efficient banking analytics?
-- 6.1.2 Can the existing data be reliably separated into customer, card, merchant, and transaction tables?
-- (a) card to customer relationship
SELECT
    cc_num,
    COUNT(DISTINCT (first, last, dob))
        AS customer_count
FROM transactions_clean
GROUP BY cc_num
HAVING COUNT(DISTINCT (first, last, dob)) > 1;
-- (b) Customer to card Relationship 
SELECT
    first,
    last,
    dob,
    COUNT(DISTINCT cc_num) AS card_count
FROM transactions_clean
GROUP BY first, last, dob
HAVING COUNT(DISTINCT cc_num) > 1
ORDER BY card_count DESC;
-- 6.2 Table Creation & Constraints 
-- 6.2.1 How can we store customer information without repeating it for every transaction?
-- 6.2.1 a Validate Customer Attributes 
SELECT
    cc_num,
    COUNT(DISTINCT (
        first, last, gender, dob, job,
        street, city, state, zip,
        lat, long, city_pop
    )) AS profile_count
FROM transactions_clean
GROUP BY cc_num
HAVING COUNT(DISTINCT (
    first, last, gender, dob, job,
    street, city, state, zip,
    lat, long, city_pop
)) > 1;
-- 6.2.1 (b) Create Table 
CREATE TABLE customers (
    customer_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    first TEXT,
    last TEXT,
    gender VARCHAR(10),
    dob DATE,
    job TEXT,
    street TEXT,
    city TEXT,
    state VARCHAR(2),
    zip VARCHAR(5),
    lat DOUBLE PRECISION,
    long DOUBLE PRECISION,
    city_pop INTEGER,
    UNIQUE (first, last, dob)
);
-- 6.2.2 (c) Insert customer data 
INSERT INTO customers (
    first, last, gender, dob, job,
    street, city, state, zip,
    lat, long, city_pop
)
SELECT DISTINCT
    first, last, gender, dob, job,
    street, city, state, zip,
    lat, long, city_pop
FROM transactions_clean;

-- Completion Criteria 
SELECT COUNT(*) FROM customers;

SELECT *
FROM customers
LIMIT 10;
-- 6.2.2 Create Crads Table & Foreign Key 
-- 6.2.2 (a) Create Cards Table 
CREATE TABLE cards (
    cc_num VARCHAR(19) PRIMARY KEY,
    customer_id BIGINT NOT NULL,
    FOREIGN KEY (customer_id)
        REFERENCES customers(customer_id)
);
-- 6.2.2 (b) Insert Card Data 
INSERT INTO cards (
    cc_num,
    customer_id
)
SELECT DISTINCT
    t.cc_num,
    c.customer_id
FROM transactions_clean AS t
INNER JOIN customers AS c
    ON t.first = c.first
    AND t.last = c.last
    AND t.dob = c.dob;
-- 6.2.2 (c) Validate Cards Table 
SELECT
    COUNT(*) AS total_cards,
    COUNT(DISTINCT cc_num) AS unique_cards,
    COUNT(DISTINCT customer_id) AS unique_customers
FROM cards;
-- 6.2.3 How can we manage merchant information independently of transaction records?
-- 6.2.3 (a) Create table 
CREATE TABLE merchants (
    merchant_id BIGINT GENERATED ALWAYS AS IDENTITY
        PRIMARY KEY,
    merchant_name TEXT NOT NULL UNIQUE
);
-- 6.2.3 (b) Insert Merchant Data 
INSERT INTO merchants (merchant_name)
SELECT DISTINCT merchant
FROM transactions_clean;
-- 6.2.3 (c) Validate Table 
SELECT
    COUNT(*) AS total_merchants,
    COUNT(DISTINCT merchant_id) AS unique_ids,
    COUNT(DISTINCT merchant_name) AS unique_merchants
FROM merchants;
-- 6.2.4 How can we connect transaction records with card, customer, and merchant information through a relational database?
-- 6.2.4 (a) Create Table 
CREATE TABLE fact_transactions (
    trans_num VARCHAR(32) PRIMARY KEY,
    cc_num VARCHAR(19) NOT NULL,
    merchant_id BIGINT NOT NULL,
    trans_date_trans_time TIMESTAMP NOT NULL,
    unix_time BIGINT,
    category TEXT,
    amt NUMERIC(12,2) NOT NULL,
    merch_lat DOUBLE PRECISION,
    merch_long DOUBLE PRECISION,
    is_fraud SMALLINT NOT NULL,
    FOREIGN KEY (cc_num)
        REFERENCES cards(cc_num),
    FOREIGN KEY (merchant_id)
        REFERENCES merchants(merchant_id),
    CHECK (amt >= 0),
    CHECK (is_fraud IN (0, 1))
);
-- 6.2.4 (b) Insert Transaction Data 
INSERT INTO fact_transactions (
    trans_num,
    cc_num,
    merchant_id,
    trans_date_trans_time,
    unix_time,
    category,
    amt,
    merch_lat,
    merch_long,
    is_fraud
)
SELECT
    t.trans_num,
    t.cc_num,
    m.merchant_id,
    t.trans_date_trans_time,
    t.unix_time,
    t.category,
    t.amt,
    t.merch_lat,
    t.merch_long,
    t.is_fraud
FROM transactions_clean AS t
INNER JOIN cards AS c
    ON t.cc_num = c.cc_num
INNER JOIN merchants AS m
    ON t.merchant = m.merchant_name;
-- 6.2.4 (c) Validate Table 
SELECT
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT trans_num) AS unique_transactions,
    COUNT(DISTINCT cc_num) AS unique_cards,
    COUNT(DISTINCT merchant_id) AS unique_merchants,
    SUM(amt) AS total_amount,
    COUNT(*) FILTER (WHERE is_fraud = 1)
        AS fraud_count
FROM fact_transactions;
-- 6.2.5 Verify that the relational database maintains its intended constraints and relationships.
-- 6.2.5 (a) Are the intended PK, FK and other constraints properly configured? 
SELECT
    table_name,
    constraint_name,
    constraint_type
FROM information_schema.table_constraints
WHERE table_schema = 'public'
    AND table_name IN (
        'customers',
        'cards',
        'merchants',
        'fact_transactions'
    )
ORDER BY table_name, constraint_type;
-- 6.2.5 (b) Are there any records referencing nonexistent customers, cards, or merchants?
SELECT
    'Cards without Customers' AS validation_check,
    COUNT(*) AS orphan_count
FROM cards AS ca
LEFT JOIN customers AS cu
    ON ca.customer_id = cu.customer_id
WHERE cu.customer_id IS NULL
UNION ALL
SELECT
    'Transactions without Cards',
    COUNT(*)
FROM fact_transactions AS t
LEFT JOIN cards AS ca
    ON t.cc_num = ca.cc_num
WHERE ca.cc_num IS NULL
UNION ALL
SELECT
    'Transactions without Merchants',
    COUNT(*)
FROM fact_transactions AS t
LEFT JOIN merchants AS m
    ON t.merchant_id = m.merchant_id
WHERE m.merchant_id IS NULL;
-- 6.3 Entity Relationship Diagram (ERD): Visualize and understand the relationships between database tables.
-- 6.3.1 Generate ERD in DBeaver 
-- 6.3.1 (a) Open ER Diagram 
-- 6.3.1 (b) Verify ERD 
-- 6.4 Multi-Table Analysis (JOIN): Perform fraud risk analysis by combining data from multiple relational tables.
-- 6.4.1 Which merchants have the highest fraud transaction amounts?
SELECT
    m.merchant_name,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE t.is_fraud = 1
    ) AS fraud_count,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE t.is_fraud = 1
        ) / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    COALESCE(SUM(t.amt) FILTER (
        WHERE t.is_fraud = 1
    ), 0) AS fraud_amount
FROM fact_transactions AS t
INNER JOIN merchants AS m
    ON t.merchant_id = m.merchant_id
GROUP BY m.merchant_name
ORDER BY fraud_amount DESC
LIMIT 10;
-- 6.4.2 Which customers have the highest fraud exposure?
SELECT
    cu.customer_id,
    cu.first,
    cu.last,
    cu.state,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE t.is_fraud = 1
    ) AS fraud_count,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE t.is_fraud = 1
        ) / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    COALESCE(SUM(t.amt) FILTER (
        WHERE t.is_fraud = 1
    ), 0) AS fraud_amount
FROM fact_transactions AS t
INNER JOIN cards AS ca
    ON t.cc_num = ca.cc_num
INNER JOIN customers AS cu
    ON ca.customer_id = cu.customer_id
GROUP BY
    cu.customer_id,
    cu.first,
    cu.last,
    cu.state
ORDER BY fraud_amount DESC
LIMIT 10;
-- 6.4.3 How can we monitor all customers, including those without fraud or transaction history?
SELECT
    cu.customer_id,
    COUNT(DISTINCT ca.cc_num) AS total_cards,
    COUNT(t.trans_num) AS total_transactions,
    COUNT(t.trans_num) FILTER (
        WHERE t.is_fraud = 1
    ) AS fraud_count,
    COALESCE(SUM(t.amt) FILTER (
        WHERE t.is_fraud = 1
    ), 0) AS fraud_amount,
    CASE
        WHEN COUNT(t.trans_num) = 0
            THEN 'No Transactions'
        WHEN COUNT(t.trans_num) FILTER (
            WHERE t.is_fraud = 1
        ) = 0
            THEN 'No Fraud'
        ELSE 'Fraud Observed'
    END AS risk_status
FROM customers AS cu
LEFT JOIN cards AS ca
    ON cu.customer_id = ca.customer_id
LEFT JOIN fact_transactions AS t
    ON ca.cc_num = t.cc_num
GROUP BY cu.customer_id
ORDER BY fraud_amount DESC;
-- 6.4.4 Which combinations of customer location, merchant, and transaction category have the highest fraud exposure?
SELECT
    cu.state,
    m.merchant_name,
    t.category,
    COUNT(DISTINCT cu.customer_id)
        AS total_customers,
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE t.is_fraud = 1
    ) AS fraud_count,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE t.is_fraud = 1
        ) / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    SUM(t.amt) FILTER (
        WHERE t.is_fraud = 1
    ) AS fraud_amount
FROM fact_transactions AS t
INNER JOIN cards AS ca
    ON t.cc_num = ca.cc_num
INNER JOIN customers AS cu
    ON ca.customer_id = cu.customer_id
INNER JOIN merchants AS m
    ON t.merchant_id = m.merchant_id
GROUP BY
    cu.state,
    m.merchant_name,
    t.category
HAVING COUNT(*) >= 30
    AND COUNT(*) FILTER (
        WHERE t.is_fraud = 1
    ) >= 1
ORDER BY fraud_amount DESC
LIMIT 20;
-- 6.5 Join Validation: Ensure that JOIN operations do not introduce duplicated, missing, or incorrectly matched records.
-- 6.5.1 Does joining all four tables preserve the original transaction granularity?
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT t.trans_num)
        AS unique_transactions,
    COUNT(*) - COUNT(DISTINCT t.trans_num)
        AS duplicate_rows,
    SUM(t.amt) AS total_amount,
    COUNT(*) FILTER (WHERE t.is_fraud = 1)
        AS fraud_count
FROM fact_transactions AS t
INNER JOIN cards AS ca
    ON t.cc_num = ca.cc_num
INNER JOIN customers AS cu
    ON ca.customer_id = cu.customer_id
INNER JOIN merchants AS m
    ON t.merchant_id = m.merchant_id;
-- 6.5.2 Are individual transaction records consistent with the original cleaned dataset?
SELECT
    COUNT(*) FILTER (
        WHERE t.trans_num IS NULL
    ) AS missing_transactions,
    COUNT(*) FILTER (
        WHERE s.amt IS DISTINCT FROM t.amt
    ) AS amount_mismatches,
    COUNT(*) FILTER (
        WHERE s.is_fraud IS DISTINCT FROM t.is_fraud
    ) AS fraud_label_mismatches,
    COUNT(*) FILTER (
        WHERE s.cc_num IS DISTINCT FROM t.cc_num
    ) AS card_mismatches,
    COUNT(*) FILTER (
        WHERE s.merchant IS DISTINCT FROM m.merchant_name
    ) AS merchant_mismatches,
    COUNT(*) FILTER (
        WHERE s.first IS DISTINCT FROM cu.first
           OR s.last IS DISTINCT FROM cu.last
           OR s.dob IS DISTINCT FROM cu.dob
    ) AS customer_mismatches
FROM transactions_clean AS s
LEFT JOIN fact_transactions AS t
    ON s.trans_num = t.trans_num
LEFT JOIN cards AS ca
    ON t.cc_num = ca.cc_num
LEFT JOIN customers AS cu
    ON ca.customer_id = cu.customer_id
LEFT JOIN merchants AS m
    ON t.merchant_id = m.merchant_id;
-- 6.6 Advanced Subqueries & CTE: Perform multi-stage risk analysis using advanced SQL queries.
-- 6.6.1 Which transactions exceed three times the average transaction amount of their own category?
WITH category_stats AS (
    SELECT
        category,
        AVG(amt) AS category_avg
    FROM fact_transactions
    GROUP BY category
)
SELECT
    t.trans_num,
    t.category,
    t.amt,
    ROUND(s.category_avg, 2) AS category_avg,
    ROUND(
        t.amt / NULLIF(s.category_avg, 0), 2
    ) AS amount_ratio,
    t.is_fraud
FROM fact_transactions AS t
JOIN category_stats AS s
    ON t.category = s.category
WHERE t.amt > s.category_avg * 3
ORDER BY amount_ratio DESC
LIMIT 20;
-- 6.6.2 How can we segment customers based on historical fraud frequency and financial exposure?
WITH customer_metrics AS (
    SELECT
        cu.customer_id,
        COUNT(t.trans_num) AS total_transactions,
        COUNT(t.trans_num) FILTER (
            WHERE t.is_fraud = 1
        ) AS fraud_count,
        COALESCE(SUM(t.amt) FILTER (
            WHERE t.is_fraud = 1
        ), 0) AS fraud_amount
    FROM customers AS cu
    LEFT JOIN cards AS ca
        ON cu.customer_id = ca.customer_id
    LEFT JOIN fact_transactions AS t
        ON ca.cc_num = t.cc_num
    GROUP BY cu.customer_id
),
risk_classification AS (
    SELECT *,
        CASE
            WHEN fraud_count = 0 THEN 'No Fraud'
            WHEN fraud_count >= 10
                AND fraud_amount >= 5000 THEN 'High'
            WHEN fraud_count >= 5
                OR fraud_amount >= 2000 THEN 'Medium'
            ELSE 'Low'
        END AS risk_level
    FROM customer_metrics
)
SELECT
    risk_level,
    COUNT(*) AS total_customers,
    ROUND(
        100.0 * COUNT(*) /
        (SELECT COUNT(*) FROM customer_metrics), 2
    ) AS customer_pct,
    SUM(fraud_count) AS total_fraud_count,
    SUM(fraud_amount) AS total_fraud_amount,
    ROUND(
        100.0 * SUM(fraud_amount) /
        NULLIF(
            (SELECT SUM(fraud_amount)
             FROM customer_metrics), 0
        ), 2
    ) AS fraud_amount_pct
FROM risk_classification
GROUP BY risk_level
ORDER BY total_fraud_amount DESC;
-- 6.7 Window Functions: Analyze transaction sequences, rankings, and customer behavior without losing individual transaction records.
-- 6.7.1 How can we identify the chronological sequence of transactions for each card?
SELECT
    cc_num,
    trans_num,
    trans_date_trans_time,
    amt,
    is_fraud,
    ROW_NUMBER() OVER (
        PARTITION BY cc_num
        ORDER BY trans_date_trans_time, trans_num
    ) AS transaction_sequence
FROM fact_transactions
ORDER BY cc_num, transaction_sequence
LIMIT 30;
-- 6.7.2 How can we rank merchants based on fraud frequency and financial exposure?
WITH merchant_metrics AS (
    SELECT
        m.merchant_name,
        COUNT(*) AS total_transactions,
        COUNT(*) FILTER (
            WHERE t.is_fraud = 1
        ) AS fraud_count,
        SUM(t.amt) FILTER (
            WHERE t.is_fraud = 1
        ) AS fraud_amount
    FROM fact_transactions AS t
    INNER JOIN merchants AS m
        ON t.merchant_id = m.merchant_id
    GROUP BY m.merchant_name
    HAVING COUNT(*) FILTER (
        WHERE t.is_fraud = 1
    ) > 0
)
SELECT *,
    RANK() OVER (
        ORDER BY fraud_count DESC
    ) AS fraud_count_rank,
    DENSE_RANK() OVER (
        ORDER BY fraud_count DESC
    ) AS fraud_count_dense_rank,
    RANK() OVER (
        ORDER BY fraud_amount DESC
    ) AS fraud_amount_rank
FROM merchant_metrics
ORDER BY fraud_count_rank, fraud_amount DESC,
         merchant_name
LIMIT 20;
-- 6.7.3 What were the previous and next transactions for each card?
SELECT
    cc_num,
    trans_num,
    trans_date_trans_time,
    amt,
    LAG(trans_date_trans_time) OVER (
        PARTITION BY cc_num
        ORDER BY trans_date_trans_time, trans_num
    ) AS previous_trans_time,
    LAG(amt) OVER (
        PARTITION BY cc_num
        ORDER BY trans_date_trans_time, trans_num
    ) AS previous_amt,
    LEAD(trans_date_trans_time) OVER (
        PARTITION BY cc_num
        ORDER BY trans_date_trans_time, trans_num
    ) AS next_trans_time,
    LEAD(amt) OVER (
        PARTITION BY cc_num
        ORDER BY trans_date_trans_time, trans_num
    ) AS next_amt
FROM fact_transactions
ORDER BY cc_num, trans_date_trans_time, trans_num
LIMIT 30;
-- 6.7.4 How can we identify sudden changes in transaction amounts and unusually short intervals between transactions?
WITH transaction_history AS (
    SELECT
        cc_num,
        trans_num,
        trans_date_trans_time,
        amt,
        is_fraud,
        LAG(trans_date_trans_time) OVER (
            PARTITION BY cc_num
            ORDER BY trans_date_trans_time, trans_num
        ) AS previous_trans_time,
        LAG(amt) OVER (
            PARTITION BY cc_num
            ORDER BY trans_date_trans_time, trans_num
        ) AS previous_amt
    FROM fact_transactions
)
SELECT
    cc_num,
    trans_num,
    trans_date_trans_time,
    amt,
    previous_trans_time,
    previous_amt,
    ROUND(
        EXTRACT(EPOCH FROM (
            trans_date_trans_time - previous_trans_time
        )) / 60, 2
    ) AS minutes_since_last_trans,
    amt - previous_amt AS amount_change,
    ROUND(
        100.0 * (amt - previous_amt)
        / NULLIF(previous_amt, 0), 2
    ) AS amount_change_pct,
    is_fraud
FROM transaction_history
ORDER BY cc_num, trans_date_trans_time, trans_num
LIMIT 30;
-- 6.8 Behavioral Transaction Analysis: Identify unusual transaction behavior using historical spending patterns and transaction frequency.
-- 6.8.1 How does each card's cumulative spending change over time?
SELECT
    cc_num,
    trans_num,
    trans_date_trans_time,
    amt,
    SUM(amt) OVER (
        PARTITION BY cc_num
        ORDER BY trans_date_trans_time, trans_num
        ROWS BETWEEN UNBOUNDED PRECEDING
             AND CURRENT ROW
    ) AS cumulative_amount,
    is_fraud
FROM fact_transactions
ORDER BY cc_num, trans_date_trans_time, trans_num
LIMIT 30;
-- 6.8.2 Is the current transaction amount unusually high compared to the cardholder's recent spending behavior?
WITH spending_baseline AS (
    SELECT
        cc_num,
        trans_num,
        trans_date_trans_time,
        amt,
        AVG(amt) OVER (
            PARTITION BY cc_num
            ORDER BY trans_date_trans_time, trans_num
            ROWS BETWEEN 10 PRECEDING
                 AND 1 PRECEDING
        ) AS historical_avg,
        is_fraud
    FROM fact_transactions
)
SELECT
    cc_num,
    trans_num,
    trans_date_trans_time,
    amt,
    ROUND(historical_avg, 2) AS historical_avg,
    ROUND(
        amt / NULLIF(historical_avg, 0), 2
    ) AS amount_ratio,
    is_fraud
FROM spending_baseline
ORDER BY cc_num, trans_date_trans_time, trans_num
LIMIT 30;
-- 6.8.3 How many transactions has a card made within a short period of time?
SELECT
    cc_num,
    trans_num,
    trans_date_trans_time,
    amt,
    COUNT(*) OVER (
        PARTITION BY cc_num
        ORDER BY trans_date_trans_time
        RANGE BETWEEN INTERVAL '1 hour' PRECEDING
              AND CURRENT ROW
    ) AS transaction_count_1h,
    COUNT(*) OVER (
        PARTITION BY cc_num
        ORDER BY trans_date_trans_time
        RANGE BETWEEN INTERVAL '24 hours' PRECEDING
              AND CURRENT ROW
    ) AS transaction_count_24h,
    SUM(amt) OVER (
        PARTITION BY cc_num
        ORDER BY trans_date_trans_time
        RANGE BETWEEN INTERVAL '24 hours' PRECEDING
              AND CURRENT ROW
    ) AS transaction_amount_24h,
    is_fraud
FROM fact_transactions
ORDER BY cc_num, trans_date_trans_time, trans_num
LIMIT 30;
-- 6.9 Database Optimization: Improve query efficiency and create reusable analytical database objects.
-- 6.9.1 How can analysts repeatedly access merchant fraud risk metrics without rewriting complex SQL queries?
CREATE VIEW merchant_fraud_summary AS
SELECT
    m.merchant_id,
    m.merchant_name,
    COUNT(*) AS total_transactions,
    SUM(t.amt) AS total_amount,
    COUNT(*) FILTER (
        WHERE t.is_fraud = 1
    ) AS fraud_count,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE t.is_fraud = 1
        ) / NULLIF(COUNT(*), 0), 4
    ) AS fraud_rate,
    COALESCE(
        SUM(t.amt) FILTER (
            WHERE t.is_fraud = 1
        ), 0
    ) AS fraud_amount
FROM fact_transactions AS t
INNER JOIN merchants AS m
    ON t.merchant_id = m.merchant_id
GROUP BY m.merchant_id, m.merchant_name;

SELECT *
FROM merchant_fraud_summary
ORDER BY fraud_amount DESC
LIMIT 10;

SELECT
    COUNT(*) AS total_merchants,
    SUM(total_transactions) AS total_transactions,
    SUM(fraud_count) AS total_fraud_count,
    SUM(fraud_amount) AS total_fraud_amount
FROM merchant_fraud_summary;


-- 6.9.2 How can we retrieve a specific card's transaction history more efficiently?
EXPLAIN ANALYZE
SELECT *
FROM fact_transactions
WHERE cc_num = '180011453250192'
ORDER BY trans_date_trans_time;

CREATE INDEX idx_transactions_card_time
ON fact_transactions (
    cc_num,
    trans_date_trans_time
);

EXPLAIN ANALYZE
SELECT *
FROM fact_transactions
WHERE cc_num = '180011453250192'
ORDER BY trans_date_trans_time;
