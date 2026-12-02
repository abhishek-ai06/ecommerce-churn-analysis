-- ============================================================================
-- E-Commerce Customer Churn Analysis: SQL queries
-- Dataset : E-Commerce Customer Churn (Kaggle, ankitverma2010)
-- Table   : customers_final  (imported from data/customers_tableau.csv)
--           5,071 unique customers (559 duplicate records removed).
--           Same table the Tableau dashboards use, so SQL and Tableau agree.
--
-- How to run: in DB Browser for SQLite, import the CSV as "customers_final",
-- open this file in the Execute SQL tab, highlight ONE query at a time and run it.
--
-- Notes on the data
--   * Tenure is blank for 231 customers whose tenure was never recorded
--     (flag column: Tenure_Missing = 1). Queries test the flag FIRST, and use
--     CAST(Tenure AS INTEGER), so they work whether DB Browser reads the blank
--     cells as NULL or as text.
--   * risk_tier, churn_prob and recommended_action come from the Python model
--     (out-of-fold, calibrated random forest). Q10-Q12 depend on those scores, which can
--     shift by a few customers between scikit-learn versions.
-- ============================================================================


-- Q1: Overall churn rate (the baseline)
SELECT
    COUNT(*)                                        AS total_customers,
    SUM(Churn)                                      AS churned_customers,
    ROUND(100.0 * SUM(Churn) / COUNT(*), 2)         AS churn_rate_pct
FROM customers_final;
-- Expected: 5071 customers | 841 churned | 16.58%


-- Q2: Churn by complaint status
SELECT
    ComplainLabel,
    COUNT(*)                                        AS total_customers,
    SUM(Churn)                                      AS churned_customers,
    ROUND(100.0 * SUM(Churn) / COUNT(*), 2)         AS churn_rate_pct
FROM customers_final
GROUP BY ComplainLabel;
-- Expected: Complained 1434 | 449 | 31.31%    No Complaint 3637 | 392 | 10.78%
-- Insight: customers who complain churn about 3x as often.


-- Q3: Churn by satisfaction score
SELECT
    SatisfactionScore,
    COUNT(*)                                        AS total_customers,
    SUM(Churn)                                      AS churned_customers,
    ROUND(100.0 * SUM(Churn) / COUNT(*), 2)         AS churn_rate_pct
FROM customers_final
GROUP BY SatisfactionScore
ORDER BY SatisfactionScore;
-- Expected: score 1 = 11.51% | 2 = 12.63% | 3 = 17.22% | 4 = 17.13% | 5 = 23.05%
-- Insight: churn RISES with satisfaction, the opposite of what you would expect.
-- The cause is unknown; the score should not be used as a churn alarm.


-- Q4: Churn by tenure group (unknown tenure shown separately)
SELECT
    CASE
        WHEN Tenure_Missing = 1                 THEN 'Unknown tenure'
        WHEN CAST(Tenure AS INTEGER) <= 1       THEN '0-1 months'
        WHEN CAST(Tenure AS INTEGER) <= 5       THEN '2-5 months'
        WHEN CAST(Tenure AS INTEGER) <= 11      THEN '6-11 months'
        ELSE '12+ months'
    END                                             AS tenure_group,
    COUNT(*)                                        AS total_customers,
    SUM(Churn)                                      AS churned_customers,
    ROUND(100.0 * SUM(Churn) / COUNT(*), 2)         AS churn_rate_pct
FROM customers_final
GROUP BY tenure_group
ORDER BY MIN(CASE WHEN Tenure_Missing = 1 THEN 999 ELSE CAST(Tenure AS INTEGER) END);
-- Expected: 0-1 months 1076 | 552 | 51.30%    2-5 months 702 | 58 | 8.26%
--           6-11 months 1192 | 67 | 5.62%     12+ months 1870 | 96 | 5.13%
--           Unknown tenure 231 | 68 | 29.44%
-- Insight: half of brand-new customers churn; customers with no recorded
-- tenure are also high risk, so they are kept as their own group.


-- Q5: Churn by days since last order (recency)
SELECT
    CASE
        WHEN DaySinceLastOrder <= 2  THEN '0-2 days'
        WHEN DaySinceLastOrder <= 5  THEN '3-5 days'
        WHEN DaySinceLastOrder <= 10 THEN '6-10 days'
        ELSE '11+ days'
    END                                             AS recency_bucket,
    COUNT(*)                                        AS total_customers,
    SUM(Churn)                                      AS churned_customers,
    ROUND(100.0 * SUM(Churn) / COUNT(*), 2)         AS churn_rate_pct
FROM customers_final
GROUP BY recency_bucket
ORDER BY MIN(DaySinceLastOrder);
-- Expected: 0-2 days 24.11% | 3-5 days 14.57% | 6-10 days 12.07% | 11+ days 6.05%
-- Insight: INVERTED pattern (recent orderers churn most). A leakage check in
-- Python (model with vs without this feature) found no evidence that it
-- inflates the model, so the pattern is real but still unexplained.
-- (307 missing values in this column were filled with the median, 3 days.)


-- Q6: Simple recency x frequency segmentation (descriptive)
SELECT
    CASE WHEN DaySinceLastOrder <= 5 THEN 'Recent' ELSE 'Lapsed' END       AS recency_segment,
    CASE WHEN OrderCount >= 3 THEN 'Frequent' ELSE 'Infrequent' END        AS frequency_segment,
    COUNT(*)                                        AS total_customers,
    SUM(Churn)                                      AS churned_customers,
    ROUND(100.0 * SUM(Churn) / COUNT(*), 2)         AS churn_rate_pct
FROM customers_final
GROUP BY recency_segment, frequency_segment
ORDER BY recency_segment, frequency_segment;
-- Expected: Lapsed+Frequent 14.15% | Lapsed+Infrequent 7.45%
--           Recent+Frequent 18.01% | Recent+Infrequent 19.65%
-- Insight: DESCRIPTIVE only. Order count shows no consistent relationship with
-- churn in the Python statistical tests, so this table should not be read as
-- "frequency drives churn".


-- Q7: Value at risk (cashback used as a proxy for customer value)
SELECT
    ChurnLabel,
    COUNT(*)                                        AS total_customers,
    ROUND(AVG(CashbackAmount), 2)                   AS avg_cashback,
    ROUND(SUM(CashbackAmount), 2)                   AS total_cashback
FROM customers_final
GROUP BY ChurnLabel;
-- Expected: Churned 841 | avg 161.78 | total 136,054.37
--           Retained 4230 | avg 180.77 | total 764,646.57
-- Insight: about 136K of cashback-linked value left with churned customers.
-- Churned customers had about 10% lower average value than retained ones.


-- Q8: The tenure cliff, month by month (known tenure only)
SELECT
    CAST(Tenure AS INTEGER)                         AS tenure_month,
    COUNT(*)                                        AS total_customers,
    SUM(Churn)                                      AS churned_customers,
    ROUND(100.0 * SUM(Churn) / COUNT(*), 1)         AS churn_rate_pct
FROM customers_final
WHERE Tenure_Missing = 0
  AND CAST(Tenure AS INTEGER) <= 8
GROUP BY CAST(Tenure AS INTEGER)
ORDER BY tenure_month;
-- Expected: month 0 = 53.2% | 1 = 49.9% | 2 = 7.9% | 3 = 8.5% | 4 = 8.6%
--           5 = 7.9% | 6 = 3.6% | 7 = 6.7% | 8 = 5.6%
-- Insight: a sharp cliff between month 1 and month 2, not a gradual decline.


-- Q9: Order category, all customers vs established customers with known tenure
SELECT
    PreferedOrderCat,
    COUNT(*)                                        AS total_customers,
    ROUND(100.0 * AVG(Churn), 1)                    AS churn_all_customers,
    ROUND(100.0 * AVG(CASE WHEN Tenure_Missing = 0
                            AND CAST(Tenure AS INTEGER) >= 2
                           THEN Churn END), 1)      AS churn_established_known_tenure
FROM customers_final
GROUP BY PreferedOrderCat
ORDER BY churn_all_customers DESC;
-- Expected: Mobile Phone 26.3 -> 6.7 | Fashion 16.3 -> 9.1 | Laptop & Accessory 10.5 -> 3.9
--           Others 7.9 -> 7.9 | Grocery 4.4 -> 4.4
-- Insight: Mobile Phone looks like the problem (26.3%) but falls to 6.7% among
-- established customers with known tenure. Its churn is mostly a new-customer
-- effect. (AVG ignores the NULLs that CASE produces, which is how the filter works.)


-- Q10: Model risk tiers: how well do they separate churners?
SELECT
    risk_tier,
    COUNT(*)                                        AS total_customers,
    SUM(Churn)                                      AS churned_customers,
    ROUND(100.0 * SUM(Churn) / COUNT(*), 1)         AS churn_rate_pct,
    ROUND(100.0 * SUM(Churn) / SUM(SUM(Churn)) OVER (), 1) AS share_of_all_churners_pct
FROM customers_final
GROUP BY risk_tier
ORDER BY CASE risk_tier WHEN 'High' THEN 1 WHEN 'Medium' THEN 2 ELSE 3 END;
-- Expected (from the Python scoring run): High 826 | 623 | 75.4% | 74.1%
--           Medium 691 | 166 | 24.0% | 19.7%    Low 3554 | 52 | 1.5% | 6.2%
-- Insight: the High tier is 16% of customers but holds about 74% of churners.


-- Q11: Playbook groups: size, churn and customers still active
SELECT
    recommended_action,
    COUNT(*)                                        AS total_customers,
    SUM(Churn)                                      AS churned_customers,
    ROUND(100.0 * SUM(Churn) / COUNT(*), 1)         AS churn_rate_pct,
    SUM(CASE WHEN Churn = 0 THEN 1 ELSE 0 END)      AS still_active
FROM customers_final
GROUP BY recommended_action
ORDER BY recommended_action;
-- Expected: 1. New customer          1076 | 552 | 51.3% | 524
--           2. High risk (not new)    119 | 104 | 87.4% |  15
--           3. Medium + complaint     246 |  62 | 25.2% | 184
--           4. Medium risk            143 |  71 | 49.7% |  72
--           5. Low risk              3487 |  52 |  1.5% | 3435


-- Q12: Size of the "customers to contact now" list in the Tableau dashboard
SELECT COUNT(*) AS active_customers_to_contact
FROM customers_final
WHERE Churn = 0
  AND recommended_action NOT LIKE '5.%';
-- Expected: 795  (matches the Action List dashboard)
