# Data Source & Dataset Overview

## 1. Data Source

- **Dataset:** Credit Card Transactions Fraud Detection Dataset
- **Source:** Kaggle
- **Publisher:** Kartik Shenoy (kartik2112)
- **URL:** https://www.kaggle.com/datasets/kartik2112/fraud-detection
- **File Used:** fraudTest.csv
- **Data Type:** Synthetic credit card transactions
- **Time Period:** June–December 2020

## 2. Dataset Overview

| Metric | Value |
|---|---:|
| Original Dataset Records | 555,719 |
| Raw Imported Records | 555,729 |
| Duplicate Records Removed | 10 |
| Cleaned Transactions | 555,719 |
| Unique Cards | 924 |
| Unique Merchants | 693 |
| Transaction Categories | 14 |
| Unique States | 50 |
| Legitimate Transactions | 553,574 |
| Fraudulent Transactions | 2,145 |
| Fraud Rate | 0.386% |
| Total Transaction Amount | $38,562,903.11 |
| Total Fraud Amount | $1,133,324.68 |
| Fraud Amount Rate | 2.939% |

## 3. Data Processing

The dataset was imported into PostgreSQL using DBeaver. Ten duplicate records introduced during the data migration process were identified and removed.

The cleaned dataset was used for:

- Data quality validation
- Exploratory data analysis
- Fraud risk analysis
- Relational database design
- Feature engineering
- Rule-based fraud detection
- Fraud risk scoring
- Threshold optimization
- Financial loss optimization

## 4. Data Availability

The original CSV file is not included in this repository. The dataset can be downloaded from the Kaggle source linked above.

## 5. Data Limitations

- The dataset contains simulated transactions rather than actual banking customer data.
- The analysis covers a limited historical period.
- Fraud risk scores are based on manually defined rules and weights.
- Investigation costs, false positive costs, and fraud prevention rates are hypothetical assumptions.
- Estimated financial savings do not represent actual realized savings.
