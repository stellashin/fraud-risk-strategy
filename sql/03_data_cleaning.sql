-- ================================
-- STEP 3. Data Quality & Cleaning 
-- ================================
-- 3.1 Check missing values  
-- How many transactions have missing transansaction amounts? 
select count(*) as missing_transaction_amt_count
from transactions as t
where t.amt is null;
-- How many transactions have missing fraud labels? 
select count(*) as missing_fraud_labels_count 
from transactions as t 
where t.is_fraud is null; 
-- How many missing values are there in each of the key transaction columns? 
select 
	count(*) - count(t.amt) as missing_amt, 
	count(*) - count(t.is_fraud ) as missing_fraud_labels,
	count(*) - count(t.trans_num) as missing_transaction_num,
	count(*) - count(t.cc_num) as missing_cc_num,
	count(*) - count(t.merchant) as missing_merchant
	from transactions as t;
-- Are there any missing values across the entire transaction dataset? 
select string_agg(column_name, ',')
from information_schema.columns 
where table_name = 'transactions'
	and table_schema = 'public';
-- Generate a missing value calculation expression for each column in the transactions table 
select 'count(*) - count('
	|| quote_ident(column_name)
	|| ')' 
from information_schema.columns 
where table_name = 'transactions'
	and table_schema = 'public';
-- How can we automatically generate a SQL query to check missing values across all columns? 
select 'select '
	|| string_agg(
		'count(*) - count('
		|| quote_ident(column_name)
		|| ')',
		','
	)
	|| ' from public.transactions;'
from information_schema.columns 
where table_name = 'transactions'
	and table_schema = 'public'; 

-- 3.2 Check Duplicate Transactions 
-- Does every transaction have a unique transaction ID? *COUNT,DISTINCT* 
select 
	count(*) as total_transactions, 
	count(distinct trans_num) as unique_transactions, 
	count(*) -  count(distinct trans_num) as duplicate_count
from transactions as t; 
-- which transaction IDs appear more than once in the database? *GROUP BY,HAVING* 
select 
	t.trans_num, 
	count(*) as transaction_count
from transactions as t
group by t.trans_num -- per, by, for each 
having count(*) > 1 
order by transaction_count desc; 
-- are the duplicate transaction records identical, or do they contain conflicting information? 
select * 
from transactions as t 
where trans_num in (
	select trans_num
	from transactions as t 
	group by trans_num 
	having count(*) > 1)
order by trans_num desc; 
-- How many completely identical records exist in the dataset? 
select count(*) as unique_rows_count 
from (
	select distinct * 
	from transactions as t) as unique_rows; 
-- How can we remove duplicate transactions while preserving the original dataset? 
create table transactions_clean as
select distinct *
from transactions; 
-- Does the cleaned dataset contain the expected number of transactions? 
select count (*) 
from transactions_clean;
-- Are there any remaining duplicate transaction IDs in the cleaned dataset? 
select 
	count(*) as total_transactions,
	count(distinct trans_num) as unique_transactions,
	count(trans_num) - count(distinct trans_num) as duplicate_count, 
	count(*) - count(trans_num) as missing_ids	
from transactions_clean; 
-- How much was the total transaction amount overstated due to duplicate records? 
select 
	(select sum(amt::numeric) from transactions) as raw_total_amt,
	(select sum(amt::numeric) from transactions_clean) as clean_total_amt, 
	(select sum(amt::numeric) from transactions) - (select sum(amt::numeric) from transactions_clean) as overstated_amt;
-- Has the original dataset been preserved after the data cleaning process? 
select 
	(select count(*) from transactions) as raw_row_count,
	(select count(*) from transactions_clean) as clean_row_count, 
	(select count(*) from transactions) - (select count(*) from transactions_clean) as removed_duplicates;
-- 3.3 Validate Data Types  
-- (1)Are all columns stored using appropriate data types for fraud risk analysis? 
select 
	ordinal_position, 
	column_name, 
	data_type, 
	udt_name, --postgresql
	character_maximum_length, 
	numeric_precision, 
	numeric_scale, 
	is_nullable 
from information_schema.columns
where table_name = 'transactions_clean'
	and table_schema = 'public'
order by ordinal_position; 
-- (2)Can transaction amounts be converted into an appropriate numeric data type without losing financial information?
select 
	amt as orginal_amt, 
	cast(amt as numeric(12,2)) as cast_amt, 
	amt::numeric(12,2) as converted_amt -- column_name::data_type 
from transactions_clean 
limit 10; 
-- (2.b) Would converting transaction amounts to two decimal places change any original values? 
select 
	count(*) as total_rows, 
	count(*) filter (where amt::numeric <> round(amt::numeric, 2)) as changed_rows,
	sum(amt::numeric) - sum(round(amt::numeric,2)) as amount_difference
	from transactions_clean;
-- (3)Can transaction timestamps and customer birth dates used for time-series and demographic analysis? 
select 
	count(*) as total_rows, 
	count(*) filter(where cardinality(trans_date_trans_time) = 1) as single_element_rows, 
	count(*) filter(where cardinality(trans_date_trans_time) is distinct from 1) as invalid_array_rows, 
	count(*) filter (where trans_date_trans_time[1] is null) as missing_elements
from transactions_clean; 
-- (3.b)test timestamp conversion
select 
	trans_date_trans_time as original_time, 
	trans_date_trans_time[1] as extracted_time, 
	trans_date_trans_time[1]::timestamp as converted_time 
from transactions_clean
limit 10; 
--(3.c) validate birth date 
select 
	dob as original_dob, 
	dob::date as converted_dob, 
	extract(year from dob::date) as birth_year
from transactions_clean
limit 10;
-- (4) Are transaction IDs, credit card numbers, and ZIP codes stored in appropriate formats? 
-- (4.a) validate identifier length 
SELECT
    MIN(LENGTH(cc_num::text)) AS min_cc_length,
    MAX(LENGTH(cc_num::text)) AS max_cc_length,
    MIN(LENGTH(trans_num::text)) AS min_trans_length,
    MAX(LENGTH(trans_num::text)) AS max_trans_length,
    MIN(LENGTH(zip::text)) AS min_zip_length,
    MAX(LENGTH(zip::text)) AS max_zip_length,
    MIN(LENGTH(state::text)) AS min_state_length,
    MAX(LENGTH(state::text)) AS max_state_length
FROM transactions_clean;
-- (4.b) Have any ZIP codes lost their leading zeros during data import? 
SELECT
    zip AS original_zip,
    LENGTH(zip::text) AS zip_length,
    LPAD(zip::text, 5, '0') AS formatted_zip
FROM transactions_clean
WHERE LENGTH(zip::text) < 5
LIMIT 10;
--(5) Do any identifiers contain invalid characters or unexpected formats? 
SELECT
    COUNT(*) FILTER (
        WHERE cc_num::text !~ '^[0-9]{13,19}$'
    ) AS invalid_cc_num,
    COUNT(*) FILTER (
        WHERE trans_num::text !~ '^[0-9a-fA-F]{32}$'
    ) AS invalid_trans_num,
    COUNT(*) FILTER (
        WHERE state::text !~ '^[A-Z]{2}$'
    ) AS invalid_state,
    COUNT(*) FILTER (
        WHERE zip::text !~ '^[0-9]{5}$'
    ) AS invalid_zip
from transactions_clean;
--(5.b) 
SELECT
    trans_num,
    cc_num,
    state,
    zip
FROM transactions_clean
WHERE cc_num::text !~ '^[0-9]{13,19}$'
    OR trans_num::text !~ '^[0-9a-fA-F]{32}$'
    OR state::text !~ '^[A-Z]{2}$'
    OR zip::text !~ '^[0-9]{5}$'
LIMIT 20;
-- (6) Convert Data Types:How can we permanently convert columns into appropriate data types while preserving their values? 
ALTER TABLE transactions_clean
ALTER COLUMN amt TYPE NUMERIC(12,2)
USING amt::NUMERIC(12,2);
-- (6.b) Convert transaction timestamp 
ALTER TABLE transactions_clean
ALTER COLUMN trans_date_trans_time TYPE TIMESTAMP
USING trans_date_trans_time[1]::timestamp;
-- (6.c) convert birth date 
ALTER TABLE transactions_clean
ALTER COLUMN dob TYPE DATE
USING dob::date;
--(6.d)convert identifier columns 
ALTER TABLE transactions_clean
    ALTER COLUMN cc_num TYPE VARCHAR(19)
        USING cc_num::text,
    ALTER COLUMN trans_num TYPE VARCHAR(32)
        USING trans_num::text,
    ALTER COLUMN zip TYPE VARCHAR(5)
        USING LPAD(zip::text, 5, '0'),
    ALTER COLUMN state TYPE VARCHAR(2)
        USING state::text;
-- (6.e)convert other numeric columns 
ALTER TABLE transactions_clean
    ALTER COLUMN city_pop TYPE INTEGER
        USING city_pop::integer,
    ALTER COLUMN unix_time TYPE BIGINT
        USING unix_time::bigint,
    ALTER COLUMN is_fraud TYPE SMALLINT
        USING is_fraud::smallint,
    ALTER COLUMN lat TYPE DOUBLE PRECISION
        USING lat::double precision,
    ALTER COLUMN long TYPE DOUBLE PRECISION
        USING long::double precision,
    ALTER COLUMN merch_lat TYPE DOUBLE PRECISION
        USING merch_lat::double precision,
    ALTER COLUMN merch_long TYPE DOUBLE PRECISION
        USING merch_long::double precision;
-- (7) Were all required data type conversions completed successfully? 
SELECT
    column_name,
    data_type,
    character_maximum_length,
    numeric_precision,
    numeric_scale
FROM information_schema.columns
WHERE table_name = 'transactions_clean'
    AND table_schema = 'public'
ORDER BY ordinal_position;
-- (7.b) Did any records or important values disappear during data type conversion? 
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT trans_num) AS unique_transactions,
    COUNT(*) - COUNT(amt) AS missing_amt,
    COUNT(*) - COUNT(trans_num) AS missing_trans_num,
    COUNT(*) - COUNT(cc_num) AS missing_cc_num,
    COUNT(*) - COUNT(trans_date_trans_time)
        AS missing_timestamp,
    COUNT(*) - COUNT(dob) AS missing_dob,
    COUNT(*) - COUNT(is_fraud) AS missing_is_fraud
FROM transactions_clean;
-- (8)Did the data type conversion process preserve the original transaction information and financial values? 
SELECT
    (SELECT SUM(amt::numeric)
     FROM (
         SELECT DISTINCT *
         FROM transactions
     ) AS unique_raw) AS raw_unique_amount,
    (SELECT SUM(amt::numeric)
     FROM transactions_clean) AS clean_total_amount,
    (SELECT SUM(amt::numeric)
     FROM (
         SELECT DISTINCT *
         FROM transactions
     ) AS unique_raw)
    -
    (SELECT SUM(amt::numeric)
     FROM transactions_clean) AS amount_difference;
-- (8.b) reconcile fraud labels 
SELECT
    (SELECT COUNT(DISTINCT trans_num)
     FROM transactions
     WHERE is_fraud::integer = 1)
        AS raw_fraud_count,
    (SELECT COUNT(DISTINCT trans_num)
     FROM transactions_clean
     WHERE is_fraud = 1)
        AS clean_fraud_count,
    (SELECT COUNT(DISTINCT trans_num) FROM transactions WHERE is_fraud::integer = 1) - (SELECT COUNT(DISTINCT trans_num)
     FROM transactions_clean
     WHERE is_fraud = 1)
        AS fraud_count_difference;
-- (8.c) reconcile transaction IDs: are there any missing or unexepected transaction IDs after data cleaning? 
SELECT
    (
        SELECT COUNT(*)
        FROM (
            SELECT trans_num::text
            FROM transactions
            EXCEPT
            SELECT trans_num::text
            FROM transactions_clean
        ) AS missing_ids
    ) AS missing_transactions,
    (
        SELECT COUNT(*)
        FROM (
            SELECT trans_num::text
            FROM transactions_clean
            EXCEPT
            SELECT trans_num::text
            FROM transactions
        ) AS unexpected_ids
    ) AS unexpected_transactions;
-- 3.4 Validate Transaction Amounts 
-- (1) are transaction amounts within a reasonable range? 
select 
	count(*) as total_transactions,
	min(amt) as min_amount, 
	max(amt) as max_amount, 
	round(avg(amt), 2) as avg_amount, 
	sum(amt) as total_amount	
from transactions_clean; 
--(2) Are there any missing, negative, or zero transaction amounts? 
SELECT
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE amt IS NULL
    ) AS missing_amounts,
    COUNT(*) FILTER (
        WHERE amt < 0
    ) AS negative_amounts,
    COUNT(*) FILTER (
        WHERE amt = 0
    ) AS zero_amounts,
    COUNT(*) FILTER (
        WHERE amt > 0
    ) AS positive_amounts
FROM transactions_clean;
--(3) what are the characteristiccs of transactions with invalid or unexpected amounts? 
SELECT
    trans_num,
    trans_date_trans_time,
    merchant,
    category,
    amt,
    is_fraud
FROM transactions_clean
WHERE amt IS NULL
    OR amt <= 0
ORDER BY amt ASC
LIMIT 20;
-- (4) are there any unusually high transaction amounts that require further investigation? 
SELECT
    trans_num,
    trans_date_trans_time,
    merchant,
    category,
    amt,
    is_fraud
FROM transactions_clean
WHERE amt >= 1000
ORDER BY amt DESC
LIMIT 20;
-- (5) can we automatically determine whether transaction amounts satisfy our data quality rules? (data quality monitoring)
SELECT
    CASE
        WHEN COUNT(*) FILTER (
            WHERE amt IS NULL
        ) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS missing_check,
    CASE
        WHEN COUNT(*) FILTER (
            WHERE amt < 0
        ) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS negative_check,
    CASE
        WHEN COUNT(*) FILTER (
            WHERE amt = 0
        ) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS zero_check,
    CASE
        WHEN COUNT(*) > 0
            AND COUNT(*) FILTER (
                WHERE amt IS NULL OR amt <= 0
            ) = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END AS overall_status
FROM transactions_clean;
-- 3.5 Validate Fraud Labels
--(1) what unique fraud labels exist in the dataset? 
SELECT DISTINCT is_fraud
FROM transactions_clean
ORDER BY is_fraud ASC;
--(2) how many transactions are associated with each fraud label? 
SELECT
    is_fraud,
    COUNT(*) AS transaction_count,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM transactions_clean),
        4
    ) AS transaction_pct
FROM transactions_clean
GROUP BY is_fraud
ORDER BY is_fraud ASC;
-- (3) are there any missing or invalid fraud labels? 
SELECT
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE is_fraud IN (0, 1)
    ) AS valid_labels,
    COUNT(*) FILTER (
        WHERE is_fraud IS NULL
    ) AS missing_labels,
    COUNT(*) FILTER (
        WHERE is_fraud NOT IN (0, 1)
    ) AS invalid_labels
FROM transactions_clean;
--(4) which transactions contain missing or invlaid fraud labels? 
SELECT
    trans_num,
    trans_date_trans_time,
    merchant,
    amt,
    is_fraud
FROM transactions_clean
WHERE is_fraud IS NULL
    OR is_fraud NOT IN (0, 1)
LIMIT 20;
-- does the fraud label column satisfy all data quality requirements? 
SELECT
    CASE
        WHEN COUNT(*) FILTER (
            WHERE is_fraud IS NULL
        ) = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END AS missing_label_check,
    CASE
        WHEN COUNT(*) FILTER (
            WHERE is_fraud NOT IN (0, 1)
        ) = 0
        THEN 'PASS'
        ELSE 'FAIL'
    END AS invalid_label_check,
    CASE
        WHEN COUNT(DISTINCT is_fraud)
            FILTER (WHERE is_fraud IN (0, 1)) = 2
        THEN 'PASS'
        ELSE 'FAIL'
    END AS class_presence_check,
    CASE
        WHEN COUNT(*) FILTER (
            WHERE is_fraud IS NULL
                OR is_fraud NOT IN (0, 1)
        ) = 0
        AND COUNT(DISTINCT is_fraud)
            FILTER (WHERE is_fraud IN (0, 1)) = 2
        THEN 'PASS'
        ELSE 'FAIL'
    END AS overall_status
FROM transactions_clean;
-- 3.6 Check Date Range 
--(1) what time period does the transaction dataset cover? 
SELECT
    MIN(trans_date_trans_time)
        AS earliest_transaction,
    MAX(trans_date_trans_time)
        AS latest_transaction,
    MAX(trans_date_trans_time)::date
        - MIN(trans_date_trans_time)::date
        + 1 AS date_range_days,
    COUNT(DISTINCT trans_date_trans_time::date)
        AS active_transaction_days
FROM transactions_clean;
--(2) are there any missing or future_dated transactions? 
SELECT
    COUNT(*) AS total_transactions,
    COUNT(*) FILTER (
        WHERE trans_date_trans_time IS NULL
    ) AS missing_dates,
    COUNT(*) FILTER (
        WHERE trans_date_trans_time
            > CURRENT_TIMESTAMP::timestamp
    ) AS future_transactions
FROM transactions_clean;
-- (3)are customer birth dates reasonable relative to their transaction dates? 
SELECT
    COUNT(*) FILTER (
        WHERE dob IS NULL
    ) AS missing_dob,
    COUNT(*) FILTER (
        WHERE dob > trans_date_trans_time::date
    ) AS invalid_dob,
    MIN(EXTRACT(YEAR FROM
        AGE(trans_date_trans_time::date, dob)
    )) AS min_customer_age,
    MAX(EXTRACT(YEAR FROM
        AGE(trans_date_trans_time::date, dob)
    )) AS max_customer_age,
    COUNT(*) FILTER (
        WHERE AGE(trans_date_trans_time::date, dob)
            > INTERVAL '120 years'
    ) AS unusually_old_count
FROM transactions_clean;
--(4) are the two transaction time columns consistent with each other? 
SELECT
    trans_num,
    trans_date_trans_time AS original_timestamp,
    unix_time,
    TO_TIMESTAMP(unix_time) AT TIME ZONE 'UTC'
        AS converted_timestamp,
    EXTRACT(EPOCH FROM (
        trans_date_trans_time -
        (TO_TIMESTAMP(unix_time) AT TIME ZONE 'UTC')
    )) AS time_difference_seconds
FROM transactions_clean
LIMIT 10;
--(5) which transactions contain invalid transaction dates or customer birth dates? 
SELECT
    trans_num,
    cc_num,
    trans_date_trans_time,
    dob,
    EXTRACT(YEAR FROM
        AGE(trans_date_trans_time::date, dob)
    ) AS customer_age
FROM transactions_clean
WHERE trans_date_trans_time IS NULL
    OR trans_date_trans_time
        > CURRENT_TIMESTAMP::timestamp
    OR dob IS NULL
    OR dob > trans_date_trans_time::date
    OR AGE(trans_date_trans_time::date, dob)
        > INTERVAL '120 years'
LIMIT 20;
-- 3.7 Clean Unnecessary Columns
--(1) which columns are necessary for fraud risk analysis, and which columns are redundant?
SELECT
    "Column1",
    trans_num,
    trans_date_trans_time,
    unix_time
FROM transactions_clean
LIMIT 10; 
-- (2) how can we remove redundatnt columns without affecting the original dataset? 
ALTER TABLE public.transactions_clean
DROP COLUMN "Column1";
-- (3) is the cleaned dataset structurally correct and ready for fraud risk analysis? 
SELECT
    table_name,
    COUNT(*) AS column_count
FROM information_schema.columns
WHERE table_schema = 'public'
    AND table_name IN (
        'transactions',
        'transactions_clean'
    )
GROUP BY table_name
ORDER BY table_name;
--(3.b)
SELECT
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT trans_num)
        AS unique_transactions,
    COUNT(trans_num) - COUNT(DISTINCT trans_num)
        AS duplicate_transactions,
    COUNT(*) - COUNT(trans_num)
        AS missing_transaction_ids,
    SUM(amt) AS total_amount
FROM transactions_clean;


