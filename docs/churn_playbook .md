# Churn Playbook: E-Commerce Customer Retention

**Purpose:** turn the churn analysis into specific actions: who to contact, what to do, how to measure whether it worked.
**Audience:** a customer-success or retention manager who has not read the analysis.
**Status:** recommended starting point. None of the actions below has been tested yet; Section 5 explains how to test them.

---

## 1. The problem in numbers

- 5,071 unique customers; **841 churned (16.6%)**.
- Churned customers represent about **136,000 in cashback-linked value**. Cashback is only a proxy for customer value, because the dataset has no revenue column.
- Most of the loss is concentrated in a small, identifiable set of customers, which is what makes a targeted playbook possible.

## 2. What the data says (the evidence behind the rules)

| Finding | Evidence |
|---|---|
| **The first two months are the danger zone.** | Customers with 0-1 months of tenure: **1,076 customers (21% of the base), 51.3% churn**. From month 2 onward the rate drops sharply to about 6% for customers with known tenure. |
| **Missing tenure is itself a warning sign.** | 231 customers have no recorded tenure and churn at **29.4%**. They are treated as their own group. |
| **Complaints roughly triple churn.** | Complained: 31.3%. No complaint: 10.8%. After holding other factors constant, a complaint still raises churn odds about 6x. |
| **A model can find risk beyond tenure.** | Out-of-fold ROC-AUC 0.956. Customers in the High tier (over 40% predicted risk) churn at 75.4% and hold about 74% of all churners. Among customers who are not new, the model isolates a small group churning at about 87%. |
| **Satisfaction score is not a reliable alarm.** | Churn *rises* with satisfaction score (roughly 12% at score 1 to roughly 24% at score 5). Cause unknown. |
| **Coupons, order-amount increases and time in the app show no robust effect.** | Not significant after allowing for the number of tests run, and the median differences between churned and retained customers are tiny. Do not assume discounts work. |
| **Mobile Phone looks risky but mostly is not.** | 26.3% churn overall, but about 6.7% among customers with known tenure of 2+ months. The category is mainly a new-customer effect. |
| **Longer delivery distance is associated with churn.** | About 4% higher odds of churn per extra kilometre (warehouse to home), holding other factors constant. A hypothesis for operations to check. |

## 3. The playbook

Customers are assigned to **one** group, using the first rule that matches.

| # | Group | Rule | Customers | Churn rate | Suggested action | Suggested owner | When | Success metric |
|---|---|---|---|---|---|---|---|---|
| 1 | **New customers** | Tenure 0-1 months | 1,076 | 51.3% | **Onboarding program:** welcome message, first-order follow-up, check-ins at day 7 and day 30, easy route to support | Customer success / CRM | From sign-up, first 60 days | Churn rate within 60 days |
| 2 | **High risk (not new)** | Tenure not 0-1 (includes unknown tenure) and predicted risk above 40% | 119 | 87.4% | **Account-manager call:** resolve open issues, record the reason for dissatisfaction | Account management | Within 2 working days of flagging | Retention at 30 and 60 days; reasons logged |
| 3 | **Medium risk + complaint** | Predicted risk 10-40% and a complaint on file | 246 | 25.2% | **Complaint follow-up:** confirm the issue is resolved; goodwill gesture if warranted; close the loop | Support | Within 5 working days | Complaint resolution rate; churn |
| 4 | **Medium risk** | Predicted risk 10-40%, no complaint | 143 | 49.7% | **Retention check-in:** short survey plus a personalised offer (test offer vs no offer) | CRM / Marketing | Within 7 days | Churn at 60 days vs control group |
| 5 | **Low risk** | Predicted risk under 10% | 3,487 | 1.5% | **No action.** Keep standard marketing; re-score monthly | none | Monthly | Share of customers moving to a higher tier |

Groups 1-4 contain **1,584 customers and 93.8% of all churners (789 of 841)**.

**Note:** group 4 (no complaint) churns at *twice* the rate of group 3 (with complaint). Complaints are not the only route to churn for customers who are not new, so do not limit retention effort to customers who complain.

### If capacity is limited, work in this order

1. **Group 2:** 87% churn, smallest group, highest return per call.
2. **Group 1:** 51% churn, largest group; build it as an automated program and not as manual work.
3. **Group 4:** about 50% churn.
4. **Group 3:** about 25% churn.

## 4. Expected impact: a scenario, not a forecast

No retention action has been tested, so the **success rate is an assumption**, not a result. The table shows what different assumptions would mean for groups 1-4 (789 would-be churners; average cashback-linked value of about 162 per churned customer).

| If the playbook retains this share of would-be churners | Customers retained | Cashback-linked value kept |
|---|---|---|
| 10% | about 79 | about 12,800 |
| 20% | about 158 | about 25,500 |
| 30% | about 237 | about 38,300 |

**What these numbers do not include:** the cost of each action, the real revenue per customer, or any lasting effect after 60 days. Compare the value kept against the cost of running the actions before committing to a rollout.

**A simple way to read group 1:** for every 1,000 new customers, about 513 churn within this dataset's observation window. Even a modest improvement matters at that rate.

## 5. How to test it before a full rollout

Run a randomised test, so we learn what works instead of assuming:

1. For each group, **randomly split** eligible customers into **treatment** (gets the action) and **control** (business as usual).
2. **Measure** churn over a fixed window (for example 60 days) for both.
3. **Compare** the rates. Only call the action effective if the difference is larger than chance.

| Group | Customers available now | Customers needed per arm to detect a 10-point drop | Practical conclusion |
|---|---|---|---|
| 1 New customers | 1,076 | about 390 | Testable now |
| 3 Medium risk + complaint | 246 | about 250 | Needs several months of new customers |
| 2 High risk (not new) | 119 | too few | Pool with group 4, or run over time |
| 4 Medium risk | 143 | too few | Pool with group 2, or run over time |

Detecting a smaller effect needs far more customers (for example, about 1,565 per arm to detect a 5-point drop in group 1).

## 6. Guardrails: what not to do

- **Do not use the satisfaction score as a churn alarm.** The data shows the opposite of what you would expect, and the reason is unknown.
- **Do not assume discounts or coupons reduce churn.** The data shows no robust link. Test offers before spending on them.
- **Do not treat Mobile Phone as a problem category on this evidence.** Its high churn is mostly a new-customer effect.
- **Avoid targeting directly on personal characteristics** such as gender or marital status. They appear in the model as weak signals, but using them to decide who gets help or offers needs a fairness and legal review.
- **Do not read these numbers as causes.** They show association. Acting on them is a reasonable bet, not proof.

## 7. Data and model notes

- Source: public Kaggle E-Commerce Customer Churn dataset (5,630 records; 5,071 unique after removing 559 exact duplicates).
- 264 records had no tenure recorded; 231 remain after removing duplicates. Missing tenure and several other missing fields are associated with churn, so these customers are kept in their own group.
- Risk scores are out-of-fold predictions from a calibrated random forest. The 10% and 40% tier boundaries are a judgement call and can be moved to match team capacity. Exact counts can shift by a few customers between scikit-learn versions.
- The dataset is a single snapshot with no dates, so it cannot show trends over time, and it already records who churned. The "Customers to contact now" list in the Tableau workbook is therefore a prototype: it shows flagged customers who have not yet churned. In production, score current customers before they leave.
- The model scores very high on this dataset. Treat the exact figures as specific to this data; do not expect the same accuracy on a different business.

## 8. Next steps

1. Review the group definitions and tier boundaries with the retention team.
2. Estimate the cost per action so the scenario table can include return on investment.
3. Launch the group 1 test first, because it has enough customers to produce a clear answer.
4. Ask operations to review delivery distance, and ask support to find out why customers with high satisfaction scores still leave.
5. Re-score customers monthly and track how many move between tiers.
