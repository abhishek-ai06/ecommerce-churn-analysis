# data/

The dataset is **not included** in this repository (license: CC BY-NC-SA 4.0).

## How to get it
1. Download **E-Commerce Customer Churn** from Kaggle: https://www.kaggle.com/datasets/ankitverma2010/ecommerce-customer-churn-analysis-and-prediction
2. Save the Excel file in this folder as `E_Commerce_Dataset.xlsx`.
3. Run `python/01_data_cleaning.py`, then `python/02_churn_analysis.ipynb`. They create:
   - `ecommerce_churn_clean.csv` (all records, cleaned)
   - `ecommerce_churn_unique.csv` (exact duplicates removed)
   - `tenure_missing_flags.csv` (which customers had no tenure recorded)
   - `customers_scored.csv` and `customers_tableau.csv` (churn probability, risk tier, playbook group)

## Attribution
Dataset by Ankit Verma (`ankitverma2010`) on Kaggle, licensed under CC BY-NC-SA 4.0 (https://creativecommons.org/licenses/by-nc-sa/4.0/). The files created by the scripts are modified versions of that dataset. If you share them, share them under the same license, with credit to the original author, and for non-commercial use only.
