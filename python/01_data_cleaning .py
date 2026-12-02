"""
01_data_cleaning.py
-------------------
Cleans the raw E-Commerce Customer Churn dataset and writes the files used by the
notebook, the SQL queries and the Tableau dashboards.

Source: https://www.kaggle.com/datasets/ankitverma2010/ecommerce-customer-churn-analysis-and-prediction

Run from the python/ folder:   python 01_data_cleaning.py
Requires: pandas, openpyxl

Input  (data/):  E_Commerce_Dataset.xlsx      download from Kaggle (sheet "E Comm")
Output (data/):  ecommerce_churn_clean.csv    all 5,630 records, cleaned
                 ecommerce_churn_unique.csv   5,071 unique customers (exact duplicates removed)
                 tenure_missing_flags.csv     CustomerID + Tenure_Missing (1 = tenure was never recorded)
"""

import os
import pandas as pd

DATA = "../data"
RAW_PATH = f"{DATA}/E_Commerce_Dataset.xlsx"

if not os.path.exists(RAW_PATH):
    raise SystemExit(f"Dataset not found: {RAW_PATH}\n"
                     "Download it from Kaggle (link and license in the README) and save it there.")

# 1. Load the data sheet (the workbook also has a 'Data Dict' sheet)
df = pd.read_excel(RAW_PATH, sheet_name="E Comm")
print(f"Raw shape: {df.shape}")

# 2. Standardise inconsistent category labels (same category, two names)
df["PreferredLoginDevice"] = df["PreferredLoginDevice"].replace({"Phone": "Mobile Phone"})
df["PreferredPaymentMode"] = df["PreferredPaymentMode"].replace({"CC": "Credit Card", "COD": "Cash on Delivery"})
df["PreferedOrderCat"] = df["PreferedOrderCat"].replace({"Mobile": "Mobile Phone"})
df = df.rename(columns={"OrderAmountHikeFromlastYear": "OrderAmountHikeFromLastYear"})   # fix a source typo

# 3. Missing values: is "missing" itself informative? (checked BEFORE filling anything)
missing_cols = ["Tenure", "WarehouseToHome", "HourSpendOnApp", "OrderAmountHikeFromLastYear",
                "CouponUsed", "OrderCount", "DaySinceLastOrder"]
rows = []
for col in missing_cols:
    m = df[col].isna()
    rows.append({"column": col, "n_missing": int(m.sum()),
                 "churn_%_if_missing": round(df.loc[m, "Churn"].mean() * 100, 1),
                 "churn_%_if_present": round(df.loc[~m, "Churn"].mean() * 100, 1)})
print("\nChurn rate when a value is missing vs present (all raw records):")
print(pd.DataFrame(rows).to_string(index=False))

# Flag customers whose tenure was never recorded. A median fill puts all of them at month 9,
# which creates a false spike, so analyses show them as their own group.
flags = df[["CustomerID"]].assign(Tenure_Missing=df["Tenure"].isna().astype(int))
flags.to_csv(f"{DATA}/tenure_missing_flags.csv", index=False)

# 4. Fill missing values with the column median.
#    Deliberately NOT grouped by Churn, so the target does not leak into the features.
print("\nMedian imputation:")
for col in missing_cols:
    median_val = df[col].median()
    n_missing = int(df[col].isna().sum())
    df[col] = df[col].fillna(median_val)
    print(f"  {col}: {n_missing} missing -> filled with median {median_val}")

# 5. Cap implausible WarehouseToHome distances instead of dropping the rows
n_capped = int((df["WarehouseToHome"] > 50).sum())
df["WarehouseToHome"] = df["WarehouseToHome"].clip(upper=50)
print(f"\nCapped {n_capped} WarehouseToHome values above 50")

# 6. Readable labels for SQL / Tableau
df["ChurnLabel"] = df["Churn"].map({0: "Retained", 1: "Churned"})
df["ComplainLabel"] = df["Complain"].map({0: "No Complaint", 1: "Complained"})

# 7. Duplicate records: identical in every column EXCEPT CustomerID.
#    (A check that includes CustomerID finds nothing, because the IDs are unique.)
#    They must be removed before modelling, or identical customers land in both train and test sets.
feature_cols = [c for c in df.columns if c != "CustomerID"]
n_dupes = int(df.duplicated(subset=feature_cols).sum())
df_unique = df.drop_duplicates(subset=feature_cols)
print(f"\nDuplicate records (identical except CustomerID): {n_dupes}")
print(f"Unique customers: {len(df_unique)}  |  churn rate: {df_unique['Churn'].mean():.4f}")

# 8. Final checks and save
assert df.drop(columns=["CustomerID"]).isnull().sum().sum() == 0, "Nulls remain after cleaning"
df.to_csv(f"{DATA}/ecommerce_churn_clean.csv", index=False)
df_unique.to_csv(f"{DATA}/ecommerce_churn_unique.csv", index=False)
print(f"\nSaved: {DATA}/ecommerce_churn_clean.csv ({len(df)} rows), "
      f"{DATA}/ecommerce_churn_unique.csv ({len(df_unique)} rows), {DATA}/tenure_missing_flags.csv")
