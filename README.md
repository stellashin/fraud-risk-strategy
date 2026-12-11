# Fraud Risk Strategy & Financial Loss Optimization

## Business Problem

Financial institutions face the challenge of preventing fraudulent transactions while maintaining operational efficiency and a positive customer experience. While aggressive fraud detection strategies may reduce financial losses, they can also increase investigation costs and generate excessive false positives, creating unnecessary inconvenience for legitimate customers.

The key business challenge is to determine an effective fraud detection strategy that balances fraud prevention, operational costs, and customer impact.

## Project Objective

This project aims to develop a data-driven fraud risk strategy that minimizes estimated fraud-related costs while maintaining effective fraud detection performance.

Using SQL-based transaction analysis, behavioral feature engineering, rule-based risk scoring, and threshold evaluation, the project seeks to:

- Identify high-risk transaction patterns and key fraud risk indicators.
- Prioritize suspicious transactions based on their risk levels.
- Evaluate the trade-off between fraud detection performance and operational costs.
- Determine a risk score threshold that minimizes estimated total costs while satisfying predefined operational constraints.
- Provide actionable recommendations to support fraud risk management and business decision-making.

## Dataset Overview

This project uses a synthetic credit card transaction dataset (`fraudTest.csv`) obtained from Kaggle, consisting of 555,719 transactions after data cleaning.

The dataset contains transaction-level information, customer demographics, merchant information, geographic locations, transaction timestamps, and fraud labels.

The dataset exhibits significant class imbalance, with only 2,145 fraudulent transactions representing approximately 0.386% of all transactions. This highlights the importance of evaluating fraud detection performance beyond traditional accuracy metrics.

## Data Cleaning & Validation

Data cleaning and validation were performed using PostgreSQL to ensure data quality, consistency, and reliability before conducting fraud risk analysis.

The data quality assessment included:

- Missing value identification
- Duplicate transaction detection and removal
- Data type validation
- Transaction amount validation
- Fraud label validation
- Date and timestamp validation
- Data reconciliation

A total of 10 duplicate records were identified and removed from the imported data, resulting in 555,719 unique transactions. Key fields, including transaction amounts and fraud labels, were also confirmed to contain no missing values.

These procedures established a reliable foundation for subsequent exploratory analysis, fraud risk assessment, and financial cost optimization.

## Relational Database Design

The original transaction dataset was restructured into a relational database using PostgreSQL to reduce data redundancy, minimize potential data inconsistencies, and improve data management efficiency.

The database consists of four interconnected tables:

| Table | Records | Description |
|---|---:|---|
| customers | 924 | Customer demographics and geographic information |
| cards | 924 | Credit card identifiers and customer relationships |
| merchants | 693 | Merchant information |
| fact_transactions | 555,719 | Transaction details and fraud labels |

Primary keys and foreign keys were implemented to maintain record uniqueness and referential integrity. An Entity Relationship Diagram (ERD) was developed to visualize table structures and relationships.

SQL JOIN operations were used to integrate transaction, customer, card, and merchant information, enabling multidimensional fraud risk analysis.

### Data Reconciliation

To validate the database restructuring, key business metrics were compared before and after integrating the relational tables.

| Validation Metric | Original Cleaned Data | Relational Database |
|---|---:|---:|
| Total Transactions | 555,719 | 555,719 |
| Unique Transactions | 555,719 | 555,719 |
| Total Transaction Amount | $38,562,903.11 | $38,562,903.11 |
| Fraudulent Transactions | 2,145 | 2,145 |

The matching results confirmed that key business metrics were preserved throughout the database restructuring process.

## Exploratory Data Analysis & Fraud Risk Findings

Exploratory Data Analysis (EDA) was conducted to understand overall transaction behavior, spending distributions, customer activity, and merchant characteristics. Fraud risk analysis was subsequently performed to identify high-risk transaction patterns and concentrations of financial exposure.

### Key Findings

| Risk Indicator | Analytical Finding | Business Implication |
|---|---|---|
| Financial Exposure | Fraudulent transactions represent only 0.386% of all transactions but account for 2.94% of total transaction value. | Prioritize financial exposure alongside fraud frequency. |
| Transaction Amount | Transactions of $500 or more represent 1.09% of all transactions but account for 82.77% of total fraud exposure. | Consider additional authentication for high-value transactions. |
| Category Risk | Four transaction categories account for 93.41% of total fraud exposure. | Prioritize monitoring in high-risk transaction categories. |
| Temporal Risk | 84.24% of fraudulent transactions occur between 10 PM and 4 AM. | Strengthen transaction monitoring during high-risk hours. |
| Repeated Fraud | 197 cards with six or more fraudulent transactions account for 96.74% of total fraud exposure. | Strengthen early detection and intervention for compromised cards. |

### Business Insights

The analysis identified significant concentrations of fraud exposure across transaction amounts, merchant categories, transaction hours, and compromised cards.

These findings suggest that a targeted, risk-based fraud detection strategy could improve resource allocation and reduce potential financial losses without applying excessive security measures to all transactions.

The identified risk patterns provided a foundation for subsequent feature engineering, fraud detection rule development, and financial cost optimization.

## Feature Engineering

SQL-based feature engineering was performed to transform raw transaction data into meaningful fraud risk indicators. The engineered features were designed to capture unusual spending behavior, transaction frequency, temporal patterns, and historical fraud risk.

| Feature Group | Engineered Features | Analytical Purpose |
|---|---|---|
| Behavioral | Historical average spending, amount ratio, time since previous transaction | Identify deviations from historical spending behavior |
| Transaction Velocity | Transaction counts within 1-hour and 24-hour windows, 24-hour transaction amount | Identify potentially suspicious transaction activity |
| Temporal | Transaction hour, weekday, weekend flag, late-night flag | Identify high-risk transaction periods |
| Geographic | Distance between customer address and merchant location | Assess potential geographic risk |
| Historical Risk | Historical merchant and category fraud rates | Identify historically high-risk merchants and categories |

SQL window functions, including LAG, AVG, COUNT, and SUM, were used to calculate transaction-level behavioral features while preserving individual transaction records.

### Chronological Data Splitting

To reduce data leakage and support time-based strategy evaluation, the dataset was divided into three chronological periods.

| Dataset | Period | Transactions | Purpose |
|---|---|---:|---|
| Development | June–October 2020 | 343,546 | Establish historical fraud risk profiles |
| Validation | November 2020 | 72,635 | Evaluate detection rules and optimize risk score thresholds |
| Test | December 2020 | 139,538 | Evaluate the selected strategy on a subsequent time period |

The engineered features provided the foundation for rule-based fraud detection and risk scoring.

## Fraud Detection & Risk Scoring

A rule-based fraud detection framework was developed using transaction characteristics, behavioral features, and historical fraud risk indicators.

Six detection rules were established based on the identified fraud patterns.

| Risk Indicator | Detection Condition | Risk Weight |
|---|---|---:|
| High Transaction Amount | Transaction amount ≥ $500 | 35 |
| Unusual Spending | Amount ratio ≥ 3 with at least 5 historical transactions | 10 |
| High Transaction Velocity | At least 3 transactions within 1 hour | 10 |
| Late-Night Activity | Transaction between 10 PM and 4 AM | 25 |
| High-Risk Merchant | Historical merchant fraud rate ≥ 1% | 5 |
| High-Risk Category | Historical category fraud rate ≥ 1% | 15 |

### Weighted Risk Scoring

A weighted scoring system was developed to assess transaction risk across multiple dimensions. Each transaction received a risk score ranging from 0 to 100 based on the applicable detection rules.

Higher weights were assigned to high transaction amounts and late-night activity based on their observed fraud exposure concentrations.

### Risk Segmentation

| Risk Level | Risk Score | Recommended Action |
|---|---:|---|
| Low Risk | 0–29 | Standard monitoring |
| Medium Risk | 30–59 | Enhanced monitoring |
| High Risk | 60–100 | Prioritized investigation |

The framework supports risk-based transaction prioritization and more efficient allocation of investigation resources.

The risk weights were manually assigned based on exploratory findings and analytical judgment. Therefore, the resulting risk scores represent relative risk indicators rather than calibrated fraud probabilities.

## Threshold Selection & Performance Evaluation

Multiple risk score thresholds ranging from 5 to 100 were evaluated using the November validation dataset to assess the trade-off between fraud detection performance, investigation workload, and financial exposure.

### Performance Metrics

The fraud detection framework was evaluated using the following metrics:

- **Precision:** Proportion of flagged transactions that are actually fraudulent.
- **Recall:** Proportion of actual fraudulent transactions successfully detected.
- **False Positive Rate:** Proportion of legitimate transactions incorrectly flagged.
- **Alert Rate:** Proportion of total transactions flagged for investigation.
- **Fraud Amount Capture Rate:** Proportion of total fraud exposure successfully identified.

### Operational Constraints

Three hypothetical operational constraints were established to balance fraud detection effectiveness and operational efficiency.

| Metric | Requirement |
|---|---:|
| Alert Rate | ≤ 2% |
| False Positive Rate | ≤ 1% |
| Fraud Amount Capture Rate | ≥ 75% |

### Threshold Comparison

| Performance Metric | Threshold 30 | Threshold 55 | Threshold 60 |
|---|---:|---:|---:|
| Total Alerts | 7,209 | 832 | 454 |
| Precision | 2.94% | 17.31% | 29.52% |
| Recall | 72.11% | 48.98% | 45.58% |
| False Positive Rate | 9.67% | 0.95% | 0.44% |
| Alert Rate | 9.93% | 1.15% | 0.63% |
| Fraud Amount Capture Rate | 96.76% | 82.03% | 79.67% |

Thresholds of 55 and 60 satisfied all three operational constraints.

Although lower thresholds achieved higher recall, they also generated significantly more false positives and increased investigation workload.

Threshold 60 was ultimately selected based on financial cost optimization under the base-case assumptions. The selected threshold was subsequently evaluated using the December test dataset without further threshold adjustment.

## Financial Loss Optimization

A financial cost optimization framework was developed to translate fraud detection performance into estimated business value. The objective was to minimize total estimated costs while satisfying predefined operational constraints.

### Financial Cost Model

Total estimated cost consists of three components:

- **Residual Fraud Loss:** Total fraud exposure minus estimated prevented fraud losses.
- **Investigation Cost:** Total flagged transactions multiplied by the investigation cost per alert.
- **False Positive Cost:** Incorrectly flagged legitimate transactions multiplied by the additional cost per false positive.

### Base-Case Assumptions

| Cost Parameter | Assumption |
|---|---:|
| Investigation Cost per Alert | $5 |
| Additional False Positive Cost | $10 |
| Fraud Prevention Rate | 100% |

### Financial Threshold Optimization

| Financial Metric | Threshold 55 | Threshold 60 |
|---|---:|---:|
| Captured Fraud Amount | $125,652.12 | $122,041.63 |
| Residual Fraud Loss | $27,530.07 | $31,140.56 |
| Investigation Cost | $4,160.00 | $2,270.00 |
| False Positive Cost | $6,880.00 | $3,200.00 |
| Total Estimated Cost | $38,570.07 | $36,610.56 |
| Estimated Net Savings | $114,612.12 | $116,571.63 |

Threshold 60 minimized total estimated cost among the evaluated weighted-score thresholds under the base-case assumptions.

Although threshold 55 captured more fraudulent transaction value, threshold 60 achieved greater estimated financial savings by reducing investigation workload and false positive costs.

### Sensitivity Analysis

Sensitivity analysis was conducted to evaluate the impact of alternative cost and fraud prevention assumptions on threshold selection.

| Scenario | Investigation Cost | False Positive Cost | Prevention Rate | Selected Threshold |
|---|---:|---:|---:|---:|
| Low Cost | $2 | $3 | 100% | 55 |
| Base Case | $5 | $10 | 100% | 60 |
| High Cost | $10 | $20 | 100% | 60 |
| Conservative | $5 | $10 | 70% | 60 |

Threshold 60 remained the preferred weighted-score threshold in three of the four scenarios, demonstrating relative stability under varying assumptions.

### Final Out-of-Time Evaluation

The selected threshold was evaluated using the December test dataset.

| Performance Metric | Test Result |
|---|---:|
| Total Transactions | 139,538 |
| Fraudulent Transactions | 258 |
| Investigation Alerts | 787 |
| Precision | 15.63% |
| Recall | 47.67% |
| Alert Rate | 0.56% |
| False Positive Rate | 0.48% |
| Fraud Amount Capture Rate | 78.71% |
| Baseline Fraud Exposure | $141,138.68 |
| Estimated Total Cost | $40,622.00 |
| Estimated Net Savings | $100,516.68 |
| Estimated Cost Reduction | 71.22% |

The selected strategy satisfied all three predefined operational constraints during the test period.

These results demonstrate the potential financial value of incorporating operational costs and financial exposure into fraud detection decisions rather than maximizing detection performance alone.

### Financial Model Limitations

All financial results are scenario-based estimates derived from synthetic transaction data and hypothetical cost assumptions. They do not represent realized banking savings.

Threshold 60 was optimal within the evaluated weighted-score framework. A standalone high-amount rule achieved a slightly lower estimated validation cost, indicating that alternative detection strategies warrant further comparison.

## Business Recommendations

Based on the identified fraud patterns and financial optimization results, the following strategies are recommended to improve fraud risk management, operational efficiency, and customer experience.

### 1. Strengthen High-Value Transaction Authentication

Transactions of $500 or more accounted for 82.77% of total fraud exposure despite representing only 1.09% of transaction volume.

Additional authentication should be considered for suspicious high-value transactions to reduce potential financial losses.

### 2. Enhance Late-Night Transaction Monitoring

Approximately 84.24% of fraudulent transactions occurred between 10 PM and 4 AM.

Enhanced monitoring during high-risk hours could improve fraud detection coverage.

### 3. Prioritize High-Risk Merchant Categories

Four merchant categories accounted for 93.41% of total fraud exposure.

Fraud monitoring resources should be prioritized toward categories with elevated historical fraud risk and financial exposure.

### 4. Strengthen Protection for Repeat Fraud Victims

A total of 197 cards with six or more fraudulent transactions accounted for 96.74% of total fraud exposure.

Enhanced account monitoring, customer verification, and timely protective interventions should be considered following confirmed fraud incidents.

### 5. Implement Risk-Based Investigation Prioritization

The proposed weighted-score framework supports transaction prioritization based on multiple risk indicators.

Under the base-case assumptions, a risk score threshold of 60 achieved an estimated 71.22% cost reduction during the test period while satisfying all predefined operational constraints.

High-risk transactions should receive prioritized investigation rather than automatic rejection to balance fraud prevention with customer experience.

### 6. Establish Continuous Performance Monitoring

Fraud detection performance should be regularly monitored using key indicators, including:

- Precision and recall
- False positive rate
- Alert rate
- Fraud amount capture rate
- Estimated financial savings

Risk thresholds and detection rules should be periodically reassessed to account for changes in fraud patterns, transaction behavior, and operational costs.

These recommendations aim to balance three core business objectives: minimizing financial losses, improving operational efficiency, and protecting legitimate customers.

# Fraud Risk Strategy & Financial Loss Optimization

**SQL | PostgreSQL | Fraud Risk Analytics | Financial Optimization | Tableau**

## 1. Project Overview

This project develops an end-to-end fraud risk analytics framework to identify fraudulent transaction patterns, assess transaction-level risk, and evaluate financially efficient fraud detection strategies.

Using PostgreSQL and Tableau, the project integrates relational database design, exploratory data analysis, behavioral feature engineering, rule-based risk scoring, threshold optimization, and financial scenario analysis.

**Project Status:** Completed

## 2. Business Problem & Objective

Financial institutions must detect fraudulent transactions while minimizing financial losses, investigation costs, and unnecessary disruption to legitimate customers.

Maximizing fraud detection alone may generate excessive false positives and operational costs. Therefore, fraud risk management requires balancing detection effectiveness with financial and operational efficiency.

### Project Objectives

- Identify transaction characteristics associated with elevated fraud risk.
- Quantify fraud exposure across transaction amounts, merchant categories, customer accounts, and time periods.
- Develop a rule-based transaction risk scoring framework.
- Evaluate detection thresholds under operational constraints.
- Minimize estimated financial costs through threshold optimization.
- Communicate actionable recommendations through interactive dashboards.

## 3. Executive Summary

The analysis identified significant concentrations of fraud exposure across high-value transactions, late-night activity, specific merchant categories, and repeatedly affected cards.

A weighted risk scoring framework was developed using six transaction-level risk indicators. Threshold selection incorporated both detection performance and estimated financial costs.

### Key Results

| Metric | Result |
|---|---:|
| Total Transactions Analyzed | 555,719 |
| Total Transaction Volume | $38.56M |
| Fraudulent Transactions | 2,145 |
| Overall Fraud Rate | 0.386% |
| Total Fraud Exposure | $1.13M |
| Selected Risk Score Threshold | 60 |
| Test Fraud Amount Capture Rate | 78.71% |
| Test Alert Rate | 0.56% |
| Test False Positive Rate | 0.48% |
| Estimated Test Net Savings | $100,516.68 |
| Estimated Test Cost Reduction | 71.22% |

Financial results represent scenario-based estimates rather than realized banking savings.

## 4. Dataset & Data Cleaning

### Dataset

The project uses a synthetic credit card transaction dataset obtained from Kaggle (`fraudTest.csv`), covering transactions from June through December 2020.

| Dataset Characteristic | Value |
|---|---:|
| Original Records | 555,729 |
| Duplicate Records Removed | 10 |
| Cleaned Transactions | 555,719 |
| Unique Cards | 924 |
| Unique Merchants | 693 |
| Merchant Categories | 14 |
| States | 50 |

The dataset contains transaction amounts, timestamps, customer characteristics, merchant information, geographic attributes, and binary fraud labels.

### Data Quality Management

Data preparation and validation included:

- Missing value assessment
- Duplicate transaction identification and removal
- Data type and identifier validation
- Transaction amount and fraud label validation
- Temporal consistency assessment
- Reconciliation of transaction counts and financial totals

The cleaned dataset was subsequently used to construct a relational database for fraud risk analysis.

## 5. Tools & Technical Skills

| Tool | Application |
|---|---|
| PostgreSQL | Data management, transformation, and risk analysis |
| DBeaver | Database development and SQL execution |
| Tableau | Interactive dashboards and business reporting |
| GitHub | Project documentation and version control |

### SQL Techniques

- Aggregation and conditional aggregation
- INNER JOIN and LEFT JOIN
- Common Table Expressions (CTEs)
- Subqueries
- CASE expressions
- Window functions
- Rolling transaction metrics
- Database views
- Primary and foreign key constraints
- Indexing and query execution analysis
- Data reconciliation and integrity validation

## 6. Relational Database Design

The original transaction dataset was transformed into a relational database consisting of four interconnected tables.

| Table | Description | Primary Key |
|---|---|---|
| customers | Customer demographic and geographic information | customer_id |
| cards | Credit card and customer relationships | cc_num |
| merchants | Merchant reference information | merchant_id |
| fact_transactions | Transaction-level financial and fraud information | trans_num |

Primary and foreign key constraints were established to maintain referential integrity and support reliable analytical joins.

The relational database was validated by reconciling transaction counts, unique identifiers, transaction amounts, fraud labels, and customer and merchant relationships against the cleaned source dataset.

The final transaction table retained all 555,719 unique transactions.

[View Database Design](database_design/)

## 7. Exploratory Data Analysis & Fraud Risk Findings

Exploratory analysis was conducted to identify transaction behavior, fraud concentrations, and potential risk indicators.

### Overall Fraud Exposure

Fraudulent transactions represented only 0.386% of total transaction volume by count but accounted for 2.94% of total transaction value.

The average fraudulent transaction amount was $528.36, compared with $67.61 for legitimate transactions.

### High-Value Transaction Risk

Transactions of $500 or more represented approximately 1.09% of all transactions but accounted for 82.77% of total fraud exposure.

This indicates a significant concentration of financial risk among high-value transactions.

### Temporal Fraud Risk

Approximately 84.24% of fraudulent transactions occurred between 10 PM and 4 AM, indicating elevated fraud risk during late-night hours.

### Merchant Category Risk

Four merchant categories accounted for 93.41% of total fraud exposure:

| Merchant Category | Share of Fraud Exposure |
|---|---:|
| Online Shopping | 44.39% |
| Online Miscellaneous | 18.95% |
| In-Person Shopping | 16.67% |
| In-Person Grocery | 13.40% |

### Repeat Fraud Exposure

A total of 197 cards with six or more fraudulent transactions accounted for 96.74% of total fraud exposure.

This concentration highlights the potential value of timely protective interventions following confirmed fraud incidents.

## 8. Feature Engineering

Transaction-level risk features were developed using advanced SQL techniques, including window functions, rolling calculations, conditional expressions, and historical aggregations.

| Feature Category | Features |
|---|---|
| Spending Behavior | Historical average transaction amount, amount ratio, historical transaction count |
| Transaction Velocity | Transaction counts within one hour and 24 hours |
| Recent Financial Activity | Rolling 24-hour transaction amount |
| Temporal Behavior | Transaction hour, weekday, weekend and late-night indicators |
| Geographic Information | Distance between merchant location and registered customer location |
| Historical Risk | Historical merchant and category fraud rates |

Behavioral features were designed to incorporate prior transaction activity rather than future transaction information.

Historical merchant and category fraud rates were calculated using the development period before November 2020.

### Chronological Data Split

| Dataset | Period | Purpose |
|---|---|---|
| Development | June–October 2020 | Historical risk feature development |
| Validation | November 2020 | Threshold selection and financial optimization |
| Test | December 2020 | Subsequent-period strategy evaluation |

The chronological split was used to reduce future-information leakage during threshold selection and evaluation.

## 9. Fraud Detection & Risk Scoring

A rule-based fraud detection framework was developed using six risk indicators.

| Risk Indicator | Detection Condition | Weight |
|---|---|---:|
| High Transaction Amount | Amount ≥ $500 | 35 |
| Unusual Spending | Amount ratio ≥ 3 with at least 5 historical transactions | 10 |
| High Transaction Velocity | At least 3 transactions within 1 hour | 10 |
| Late-Night Activity | Transaction hour ≥ 22 or < 4 | 25 |
| High-Risk Merchant | Historical merchant fraud rate ≥ 1% | 5 |
| High-Risk Category | Historical category fraud rate ≥ 1% | 15 |

### Weighted Risk Scoring

Each transaction received a risk score between 0 and 100 based on the applicable detection rules.

The scoring framework combines transaction characteristics, spending behavior, transaction frequency, and historical fraud risk.

### Risk Segmentation

| Risk Level | Risk Score | Proposed Action |
|---|---:|---|
| Low Risk | 0–29 | Standard monitoring |
| Medium Risk | 30–59 | Enhanced monitoring |
| High Risk | 60–100 | Prioritized investigation |

Risk weights were manually assigned based on exploratory findings and analytical judgment. The resulting scores represent relative risk indicators rather than calibrated fraud probabilities.

## 10. Threshold Selection & Performance Evaluation

Risk score thresholds ranging from 5 to 100 were evaluated using the November validation dataset.

### Performance Metrics

- **Precision:** Proportion of flagged transactions that are actually fraudulent.
- **Recall:** Proportion of actual fraudulent transactions successfully detected.
- **False Positive Rate:** Proportion of legitimate transactions incorrectly flagged.
- **Alert Rate:** Proportion of total transactions flagged for investigation.
- **Fraud Amount Capture Rate:** Proportion of total fraud exposure successfully identified.

### Operational Constraints

| Metric | Requirement |
|---|---:|
| Alert Rate | ≤ 2% |
| False Positive Rate | ≤ 1% |
| Fraud Amount Capture Rate | ≥ 75% |

These hypothetical constraints were established to balance fraud detection effectiveness with operational efficiency.

### Validation Threshold Comparison

| Performance Metric | Threshold 30 | Threshold 55 | Threshold 60 |
|---|---:|---:|---:|
| Total Alerts | 7,209 | 832 | 454 |
| Precision | 2.94% | 17.31% | 29.52% |
| Recall | 72.11% | 48.98% | 45.58% |
| False Positive Rate | 9.67% | 0.95% | 0.44% |
| Alert Rate | 9.93% | 1.15% | 0.63% |
| Fraud Amount Capture Rate | 96.76% | 82.03% | 79.67% |

Thresholds 55 and 60 satisfied all three operational constraints.

Although lower thresholds achieved higher recall, they generated significantly more false positives and increased investigation workload.

The final threshold was selected through financial cost optimization.

## 11. Financial Loss Optimization

A financial cost model was developed to translate fraud detection performance into estimated business value.

### Financial Cost Model

Total Estimated Cost = Residual Fraud Loss + Investigation Cost + Additional False Positive Cost

Where:

- Residual Fraud Loss = Total Fraud Exposure − Estimated Prevented Fraud Loss
- Investigation Cost = Total Alerts × Investigation Cost per Alert
- False Positive Cost = False Positives × Additional Cost per False Positive
- Estimated Net Savings = Baseline Fraud Exposure − Total Estimated Cost

### Base-Case Assumptions

| Parameter | Assumption |
|---|---:|
| Investigation Cost per Alert | $5 |
| Additional False Positive Cost | $10 |
| Fraud Prevention Rate | 100% |

### Financial Threshold Comparison

| Financial Metric | Threshold 55 | Threshold 60 |
|---|---:|---:|
| Captured Fraud Amount | $125,652.12 | $122,041.63 |
| Residual Fraud Loss | $27,530.07 | $31,140.56 |
| Investigation Cost | $4,160.00 | $2,270.00 |
| False Positive Cost | $6,880.00 | $3,200.00 |
| Total Estimated Cost | $38,570.07 | $36,610.56 |
| Estimated Net Savings | $114,612.12 | $116,571.63 |

Threshold 60 minimized estimated total cost among the evaluated weighted-score thresholds under the base-case assumptions.

Despite capturing less fraud exposure than threshold 55, threshold 60 achieved greater estimated financial savings through lower operational costs.

### Sensitivity Analysis

Alternative cost and prevention assumptions were evaluated to assess the stability of threshold selection.

| Scenario | Investigation Cost | FP Cost | Prevention Rate | Selected Threshold |
|---|---:|---:|---:|---:|
| Low Cost | $2 | $3 | 100% | 55 |
| Base Case | $5 | $10 | 100% | 60 |
| High Cost | $10 | $20 | 100% | 60 |
| Conservative | $5 | $10 | 70% | 60 |

Threshold 60 remained the preferred weighted-score threshold in three of the four evaluated scenarios.

### Final Out-of-Time Evaluation

The selected threshold was evaluated using the December test dataset without further threshold adjustment.

| Performance Metric | Validation | Test |
|---|---:|---:|
| Total Transactions | 72,635 | 139,538 |
| Fraudulent Transactions | 294 | 258 |
| Investigation Alerts | 454 | 787 |
| Precision | 29.52% | 15.63% |
| Recall | 45.58% | 47.67% |
| Alert Rate | 0.63% | 0.56% |
| False Positive Rate | 0.44% | 0.48% |
| Fraud Amount Capture Rate | 79.67% | 78.71% |
| Baseline Fraud Exposure | $153,182.19 | $141,138.68 |
| Estimated Total Cost | $36,610.56 | $40,622.00 |
| Estimated Net Savings | $116,571.63 | $100,516.68 |
| Estimated Cost Reduction | 76.10% | 71.22% |

The selected strategy satisfied all three operational constraints during both validation and test periods.

The results demonstrate the potential financial value of incorporating fraud exposure and operational costs into detection decisions rather than maximizing recall alone.

## 12. Tableau Dashboard

An interactive Tableau dashboard was developed to communicate analytical findings, fraud risk concentrations, and financial optimization results.

The dashboard consists of three analytical views:

### Executive Overview

- Transaction volume and fraud KPIs
- Total financial exposure
- Monthly fraud exposure trends
- Fraud exposure by merchant category

### Fraud Risk Profile

- Merchant category risk
- Geographic fraud distribution
- Hourly fraud patterns
- Transaction amount risk segmentation

### Fraud Detection Strategy & Financial Optimization

- Detection performance metrics
- Operational efficiency indicators
- Baseline versus estimated strategy costs
- Estimated financial savings

[View Dashboard Documentation](dashboard/)

## 13. Business Recommendations

### Strengthen High-Value Transaction Authentication

Apply additional authentication to suspicious high-value transactions to reduce potential financial losses.

### Enhance Late-Night Transaction Monitoring

Increase monitoring during periods associated with elevated fraud risk.

### Prioritize High-Risk Merchant Categories

Allocate monitoring resources toward merchant categories with elevated historical fraud rates and financial exposure.

### Strengthen Protection for Repeat Fraud Victims

Consider enhanced account monitoring, customer verification, and timely protective interventions following confirmed fraud incidents.

### Implement Risk-Based Investigation Prioritization

Prioritize high-risk transactions for investigation rather than automatically rejecting them, balancing fraud prevention with legitimate customer experience.

### Establish Continuous Performance Monitoring

Regularly monitor precision, recall, false positive rates, alert rates, financial exposure capture, and estimated savings.

Periodically reassess detection rules and thresholds as fraud patterns, transaction behavior, and operational costs change.

## 14. Limitations & Future Improvements

### Project Limitations

- The synthetic dataset may not accurately represent real-world banking transaction behavior.
- Risk weights were manually assigned rather than statistically optimized.
- Financial results depend on hypothetical investigation costs, false positive costs, and fraud prevention assumptions.
- Fraud detection does not guarantee successful prevention of financial losses.
- Subsequent-period performance was evaluated using only one month of test data.
- The December test period was previously included in exploratory analysis, limiting its independence.
- Historical fraud labels were assumed to be available when constructing historical risk features.
- Threshold 60 was optimal within the evaluated weighted-score framework, not across all possible detection strategies. A standalone high-amount rule achieved a slightly lower estimated validation cost.

### Future Improvements

- Incorporate anonymized real-world banking transaction data.
- Develop logistic regression and machine learning models for transaction-level fraud probability estimation.
- Compare alternative detection strategies under consistent financial and operational constraints.
- Incorporate actual banking operational costs and realistic fraud prevention rates.
- Evaluate performance across longer and multiple independent time periods.
- Develop real-time transaction risk monitoring and automated performance reporting.

## 15. Repository Structure

| Directory | Description |
|---|---|
| [sql/](sql/) | SQL scripts for data preparation, database development, fraud analysis, risk scoring, and financial optimization |
| [database_design/](database_design/) | Relational database design and ERD documentation |
| [data/](data/) | Dataset documentation and data dictionary |
| [dashboard/](dashboard/) | Tableau dashboard documentation and visualization resources |

## 16. Conclusion

This project demonstrates an end-to-end approach to fraud risk analytics by integrating database management, transaction-level risk analysis, behavioral feature engineering, rule-based detection, and financial decision optimization.

The selected weighted-score strategy identified 78.71% of fraud exposure during the test period while maintaining a 0.56% alert rate and a 0.48% false positive rate.

Under the base-case assumptions, the strategy generated estimated net savings of $100,516.68, equivalent to a 71.22% reduction relative to baseline fraud exposure.

The project highlights the importance of balancing fraud detection effectiveness, financial losses, operational efficiency, and customer experience when developing data-driven fraud risk strategies.
