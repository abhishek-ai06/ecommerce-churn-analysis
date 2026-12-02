# Why Are We Losing Customers? E-Commerce Churn Analysis

**SQL + Python + Tableau | root-cause analysis, churn prediction, dashboards and a retention playbook**

An end-to-end analysis of 5,071 e-commerce customers: where churn is concentrated, why it happens, who is most at risk, and what to do about it.

**Live dashboards (Tableau Public):**
[Executive Summary](https://public.tableau.com/views/E-CommerceChurnDeepDive/ExecutiveSummary) |
[Diagnostic (interactive)](https://public.tableau.com/views/E-CommerceChurnDeepDive/2_Diagnostic)

![Executive Summary dashboard](images/01_executive_summary.png)

## Results at a glance

- **16.6% of customers churn** (841 of 5,071), with about **136K of cashback-linked value** lost.
- **Half of new customers leave within two months** (51.3% for tenure 0-1), versus about 6% for customers with 2+ months of known tenure. The drop is a cliff between month 1 and month 2, not a gradual decline.
- **Complaints roughly triple churn** (31.3% vs 10.8%); about 6x after holding other factors constant.
- A random forest scores customers with an **out-of-fold ROC-AUC of about 0.96**. The **High-risk tier is 16% of customers but holds 74% of churners**.
- The analysis also found and fixed two **data-quality problems** (duplicate records and informative missing values) that would otherwise have distorted the results. See [Data quality](#data-quality-what-was-found-and-fixed).

## Business problem

An online retailer is losing about one customer in six and does not know why. Leadership wants to know:
1. **Who** is churning?
2. **Why**: a product, service or pricing problem?
3. **What to do**, and what is at stake?

## Dataset

- **Source:** [E-Commerce Customer Churn (Kaggle, ankitverma2010)](https://www.kaggle.com/datasets/ankitverma2010/ecommerce-customer-churn-analysis-and-prediction): 5,630 records, 20 columns.
- **License:** CC BY-NC-SA 4.0 (attribution, non-commercial, share-alike). This project is for learning and portfolio purposes. The dataset files are **not included** in this repository; see [Data license and attribution](#data-license-and-attribution).
- **After cleaning:** 5,071 unique customers. Target: `Churn` (1 = left). Overall churn: **16.58%**.
- **Feature groups:** engagement (tenure, order count, days since last order, app hours), service (complaints, satisfaction, delivery distance), incentives (coupons, cashback, order-amount hike), profile and channel (marital status, city tier, device, payment mode, order category).

## Tools and approach

| Stage | Tool | What was done |
|---|---|---|
| Cleaning | Python (pandas) | Standardised labels, removed duplicate records, handled missing values, documented every decision |
| Business questions | SQL (SQLite) | 12 queries: segment churn, tenure cliff, value at risk, risk tiers (CASE, CTE-style grouping, window functions, conditional aggregation) |
| Statistics | Python (scipy) | Chi-square with Cramer's V, Mann-Whitney U, effect sizes, multiple-testing caution |
| Root cause | Python (statsmodels) | Logistic regression odds ratios |
| Prediction | Python (scikit-learn) | Logistic regression vs random forest, leakage check, calibrated out-of-fold scoring |
| Explanation | Python | Permutation importance, partial dependence plots |
| Reporting | Tableau Public | 3 dashboards: executive summary, interactive diagnostic, action list |
| Action | Markdown | [Churn playbook](docs/churn_playbook.md) with rules, scenario impact and an A/B test plan |

## Key findings

All figures are for the 5,071 unique customers (SQL, Python and Tableau agree).

| # | Finding | Evidence |
|---|---|---|
| 1 | **The first two months are the danger zone.** | Churn by tenure month: 53.2% (month 0), 49.9% (month 1), then 7.9% (month 2). Groups: 0-1 months 51.3%, 2-5 months 8.3%, 6-11 months 5.6%, 12+ months 5.1%. |
| 2 | **Complaints roughly triple churn.** | 31.3% vs 10.8%. Logistic regression odds ratio 5.95 holding other factors constant. |
| 3 | **Missing tenure is a warning sign.** | 231 customers have no recorded tenure and churn at 29.4%. |
| 4 | **Satisfaction score is not a reliable alarm.** | Churn *rises* with the score: 11.5% at score 1 to 23.1% at score 5. The cause is unknown. |
| 5 | **Mobile Phone looks risky but is mostly a new-customer effect.** | 26.3% overall, but 6.7% among established customers with known tenure. |
| 6 | **Recency is inverted.** | Customers who ordered most recently churn more (24.1% for 0-2 days vs 6.1% for 11+ days). A leakage check found no evidence it inflates the model; the pattern remains unexplained. |
| 7 | **No robust effect from coupons, order-amount increases or time in the app.** | Not significant after allowing for the number of tests run. Do not assume discounts reduce churn. |
| 8 | **Value at risk.** | 841 churned customers carried about 136K of cashback-linked value (a proxy; the dataset has no revenue column). |

**Statistical ranking (effect size, not p-value):** Complain (Cramer's V 0.248), order category (0.212), marital status (0.184), satisfaction (0.106), payment mode (0.101), city tier (0.098), login device (0.050), gender (0.028). Tenure is by far the strongest numeric driver (median 1 month for churners vs 10 for retained).

## Prediction model

| Model (hold-out set, de-duplicated) | ROC-AUC | Recall | Precision |
|---|---|---|---|
| Logistic regression | 0.883 | 0.827 | 0.448 |
| Random forest | **0.978** | 0.869 | 0.764 |
| Random forest without `DaySinceLastOrder` (leakage check) | 0.974 | 0.845 | 0.724 |

- **Out-of-fold scoring:** every customer is scored by a model that never saw them (5-fold cross-validation, calibrated probabilities). Out-of-fold ROC-AUC about **0.96**; average predicted risk 16.7% vs actual 16.6%.
- **What the model relies on** (permutation importance, AUC drop): Tenure 0.167, Complain 0.049, NumberOfAddress 0.023, SatisfactionScore 0.017, CashbackAmount 0.016.

| Risk tier | Customers | Churn rate | Share of all churners |
|---|---|---|---|
| High (over 40%) | 826 | 75.4% | 74.1% |
| Medium (10-40%) | 691 | 24.0% | 19.7% |
| Low (under 10%) | 3,554 | 1.5% | 6.2% |

**Customer clustering was tested and rejected:** silhouette scores were 0.17 at best (about 0.09 for 4-7 clusters), so the data has no natural customer groups and "personas" would have been arbitrary.

## Dashboards

| Dashboard | What it shows |
|---|---|
| **1. Executive Summary** | Headline numbers, tenure cliff, tenure groups, playbook groups and risk tiers |
| **2. Diagnostic** | Interactive: pick a factor and a customer stage and see churn change. Setting the stage to "Established" shows how much of Mobile Phone's churn is really new-customer churn |
| **3. Action List** | 795 active customers flagged as at risk, sorted by predicted churn probability, with a recommended action for each |

![Diagnostic dashboard](images/02_diagnostic.png)

![Action list dashboard](images/03_action_list.png)

## From findings to action: the churn playbook

Each customer gets one action (first matching rule wins). Full details, owners, scenario impact and an A/B test plan are in [`docs/churn_playbook.md`](docs/churn_playbook.md).

| # | Group | Customers | Churn rate | Suggested action |
|---|---|---|---|---|
| 1 | New customers (tenure 0-1) | 1,076 | 51.3% | Onboarding program for the first 60 days |
| 2 | High risk (not new) | 119 | 87.4% | Account-manager call within 2 working days |
| 3 | Medium risk + complaint | 246 | 25.2% | Complaint follow-up and resolution |
| 4 | Medium risk, no complaint | 143 | 49.7% | Retention check-in; test an offer against none |
| 5 | Low risk | 3,487 | 1.5% | No action; re-score monthly |

Groups 1-4 contain 93.8% of all churners. The expected impact is shown only as a **scenario** (10%, 20% or 30% of would-be churners retained), because none of the actions has been tested yet.

## Data quality: what was found and fixed

1. **Duplicate records.** 559 records were exact copies of another record under a different CustomerID. A duplicate check that includes CustomerID finds nothing, because the IDs are unique. They were found while investigating unusually high model scores, because identical customers appeared in both the training and test sets. All modelling uses the 5,071 unique customers; key figures moved by less than one percentage point.
2. **Informative missing values.** 264 records had no tenure. Filling them with the median (9 months) created a false spike at month 9. Missingness is itself linked to churn (tenure missing: 30.7% churn vs 16.2% when present; delivery distance missing: 33.5% vs 16.1%). These customers are flagged and shown as their own group instead of being hidden at month 9.
3. **Median imputation without using the target**, so the churn label never leaks into the features. Implausible delivery distances (2 values above 50) were capped, not deleted.
4. **Inconsistent labels** merged (for example `Phone` and `Mobile Phone`, `CC` and `Credit Card`, `COD` and `Cash on Delivery`).

## Repository structure

```
ecommerce-churn-analysis/
  README.md
  requirements.txt
  data/
    README.md                      how to get the data (the dataset itself is not included; see license)
  sql/
    queries.sql                    12 documented queries with expected results
  python/
    01_data_cleaning.py            raw Kaggle file to clean CSVs
    02_churn_analysis.ipynb        full analysis, model, scoring and export
  docs/
    churn_playbook.md              retention playbook and test plan
  images/                          dashboard screenshots
```

## How to reproduce

**Environment:** Python 3.11. The numbers in this README were produced with scikit-learn 1.2.2, numpy 1.26.4, pandas 2.3.3, scipy 1.17.1 and matplotlib 3.8.0.

```bash
pip install -r requirements.txt
```

1. **Get the data and build the clean files.** Download the dataset from Kaggle (see the license below), save it as `data/E_Commerce_Dataset.xlsx`, then run `python 01_data_cleaning.py` from the `python/` folder. This creates the cleaned CSVs in `data/`.
2. **Run the analysis.** Open `python/02_churn_analysis.ipynb` in Jupyter and choose **Kernel > Restart Kernel and Run All Cells** (about 3 minutes). It creates `customers_scored.csv` and `customers_tableau.csv` in `data/`.
3. **Run the SQL.** Import `data/customers_tableau.csv` into SQLite (for example with DB Browser for SQLite) as a table called `customers_final`, then run the queries in `sql/queries.sql` one at a time and compare with the `-- Expected` lines.
4. **Dashboards.** Use the links above, or connect Tableau to `data/customers_tableau.csv`.

**A note on exact numbers:** random forest results can differ by a few customers on other library versions. Run the notebook top to bottom, not cell by cell, or the scores can differ from those in this README.

## Limitations

- **Single snapshot with no dates.** It cannot show trends over time, and the dataset already records who churned. The "customers to contact now" list is therefore a prototype: it shows customers flagged as at risk who have not churned. In production you would score current customers before they leave.
- **Associations, not causes.** The findings show what goes with churn. They do not prove that fixing one factor would reduce churn.
- **Unexplained patterns.** The satisfaction and recency results are unexplained and are reported as such.
- **High model scores.** A ROC-AUC this high is unusual for real customer data, and the clean steps in tenure suggest the data may have been generated by rules. Treat the figures as specific to this dataset.
- **Cashback is a proxy for value**, not revenue.
- **Retention actions are untested.** The playbook recommends an A/B test before any rollout.

## Data license and attribution

The data comes from the Kaggle dataset [Ecommerce Customer Churn Analysis and Prediction](https://www.kaggle.com/datasets/ankitverma2010/ecommerce-customer-churn-analysis-and-prediction) by Ankit Verma (`ankitverma2010`), licensed under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/).

- **Changes made:** label standardisation, removal of 559 duplicate records, missing-value handling, and added columns (tenure flags, churn probability, risk tier, customer stage, recommended action).
- **Non-commercial:** this project is for learning and portfolio purposes only.
- **Share-alike:** the dataset files are not included in this repository. Any modified copy of the data you create and share should carry the same CC BY-NC-SA 4.0 license, with credit to the original author.
- The Tableau dashboards carry the same attribution.

## Author

**Abhishek M** | [GitHub](https://github.com/abhishek-ai06) | LinkedIn: https://www.linkedin.com/in/abhishekm66/
