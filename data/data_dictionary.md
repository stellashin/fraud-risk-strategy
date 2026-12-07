# Data Dictionary

## 1. Database Overview

- **Database:** fraud_project
- **DBMS:** PostgreSQL
- **Schema:** public
- **Database Client:** DBeaver

## 2. Relational Tables

### 2.1 customers

Stores customer demographic and geographic information.

| Column | Data Type | Key | Description |
|---|---|---|---|
| customer_id | BIGINT | PK | Unique customer identifier |
| first | TEXT | | First name |
| last | TEXT | | Last name |
| gender | VARCHAR(10) | | Customer gender |
| dob | DATE | | Date of birth |
| job | TEXT | | Customer occupation |
| street | TEXT | | Street address |
| city | TEXT | | Customer city |
| state | VARCHAR(2) | | Customer state |
| zip | VARCHAR(5) | | ZIP code |
| lat | DOUBLE PRECISION | | Customer latitude |
| long | DOUBLE PRECISION | | Customer longitude |
| city_pop | INTEGER | | City population |

### 2.2 cards

Stores card identifiers and their associated customers.

| Column | Data Type | Key | Description |
|---|---|---|---|
| cc_num | VARCHAR(19) | PK | Credit card identifier |
| customer_id | BIGINT | FK | Associated customer identifier |

### 2.3 merchants

Stores unique merchant information.

| Column | Data Type | Key | Description |
|---|---|---|---|
| merchant_id | BIGINT | PK | Unique merchant identifier |
| merchant_name | TEXT | | Merchant name |

### 2.4 fact_transactions

Stores individual credit card transactions and fraud labels.

| Column | Data Type | Key | Description |
|---|---|---|---|
| trans_num | VARCHAR(32) | PK | Unique transaction identifier |
| cc_num | VARCHAR(19) | FK | Associated card identifier |
| merchant_id | BIGINT | FK | Associated merchant identifier |
| trans_date_trans_time | TIMESTAMP | | Transaction date and time |
| unix_time | BIGINT | | Source Unix timestamp |
| category | TEXT | | Transaction category |
| amt | NUMERIC(12,2) | | Transaction amount in USD |
| merch_lat | DOUBLE PRECISION | | Merchant latitude |
| merch_long | DOUBLE PRECISION | | Merchant longitude |
| is_fraud | SMALLINT | | Fraud label: 0 = legitimate, 1 = fraud |

## 3. Engineered Risk Features

| Feature | Description |
|---|---|
| minutes_since_last_trans | Minutes since the previous card transaction |
| historical_avg | Average amount of up to 10 previous transactions |
| historical_count | Number of previous transactions used |
| amount_ratio | Current amount divided by historical average |
| transaction_count_1h | Transaction count within one hour |
| transaction_count_24h | Transaction count within 24 hours |
| transaction_amount_24h | Total transaction amount within 24 hours |
| transaction_hour | Hour of transaction |
| day_of_week | ISO day of the week |
| is_weekend | Weekend transaction indicator |
| is_late_night | Transaction between 10 PM and 4 AM |
| distance_km | Distance between registered customer and merchant locations |
| merchant_fraud_rate | Historical merchant fraud rate (%) |
| category_fraud_rate | Historical category fraud rate (%) |
| merchant_history_count | Historical merchant transaction count |
| category_history_count | Historical category transaction count |
| data_split | Validation or Test period |
| risk_score | Weighted fraud risk score from 0 to 100 |
| risk_level | Low, Medium, or High risk classification |

## 4. Fraud Detection Rules

| Rule | Condition | Weight |
|---|---|---:|
| rule_high_amount | Amount >= $500 | 35 |
| rule_unusual_spending | Amount ratio >= 3 and historical count >= 5 | 10 |
| rule_high_velocity | At least 3 transactions within one hour | 10 |
| rule_late_night | Late-night transaction | 25 |
| rule_risky_merchant | Historical merchant fraud rate >= 1% | 5 |
| rule_risky_category | Historical category fraud rate >= 1% | 15 |

## 5. Database Relationships

| Parent Table | Child Table | Relationship |
|---|---|---|
| customers | cards | One-to-Many |
| cards | fact_transactions | One-to-Many |
| merchants | fact_transactions | One-to-Many |

**PK:** Primary Key  
**FK:** Foreign Key
