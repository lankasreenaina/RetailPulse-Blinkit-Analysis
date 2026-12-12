# Data Cleaning & Anomaly Treatment Methodology — RetailPulse

Every transformation applied in `sql/03_data_cleaning.sql` and `notebooks/retail_analysis.ipynb` follows a **non-destructive, flag-and-preserve** pattern: raw columns are retained unchanged alongside cleaned or imputed columns.

---

## 1. Anomaly Register & Chosen Treatments

| # | Anomaly Observed | Scope | Root Cause / Hypothesis | Chosen Treatment | Rationale |
|---:|---|---|---|---|---|
| 1 | **Inconsistent `Item Fat Content`** | `545` rows (`LF`: `316`, `low fat`: `112`, `reg`: `117`) | Manual/unstandardized text entry | Map `'LF'`, `'low fat'` → `'Low Fat'`; `'reg'` → `'Regular'` in `item_fat_content_std` | Unifies categories for exact KPI reconciliation without overwriting raw text. |
| 2 | **Non-Consumables Tagged `Low Fat`** | `1,599` rows (`18.84%` of sales; `NC*` SKUs) | Upstream catalog rule defaulted non-food SKUs to `Low Fat` | Derive `item_super_category` from `Item Identifier` prefix (`FD`, `DR`, `NC`) and create `item_fat_content_biz` with `'Non-Edible'` | Prevents health/dietary reporting from overstating low-fat food demand by `18.8%`. |
| 3 | **Missing `Item Weight`** | `1,463` rows (`17.17%`) | **Structural missingness:** `100%` of nulls occur in `OUT019` (`528/528`) and `OUT027` (`935/935`) | Cross-SKU mean lookup (`item_weight_imputed`) + `is_weight_imputed` flag | Deterministically recovers `1,459` of `1,463` rows (`99.7%`); leaves `4` exclusive SKUs as `NULL` rather than fabricating unrelated weights. |
| 4 | **Zero `Item Visibility`** | `526` rows (`6.17%`) | Missing shelf-share telemetry encoded as `0.0` (these rows generate `$72.6K` in sales) | Flag via `is_zero_visibility = 1` and mask `0.0` to `NULL`/`NaN` in `item_visibility_clean` | Prevents zero artifacts from dragging down average visibility or skewing correlation tests. |
| 5 | **Multi-Valued `Outlet Size`** | `3` outlets (`OUT010`, `OUT017`, `OUT045`) | Synthetic backfill assigned `Small`, `Medium`, and `High` across rows of the same store | Store-level `canonical_outlet_size = 'Mixed (Anomaly)'` + `has_mixed_outlet_size = 1` in `dim_outlet`; retain `raw_outlet_size` on fact rows | Prevents many-to-many join fan-out in the star schema while keeping raw `Outlet Size` totals reconcilable. |
| 6 | **Numeric Precision Drift** | `Sales`, `Rating` | Legacy SQL truncated `AVG(Sales)` to `INT` (`140`); legacy Power BI cast `Rating` to `Int64` (`3.9`) | Store `Sales` as `DECIMAL(10,4)` / float and `Rating` as `DECIMAL(3,1)` / `Decimal Number` | Eliminates silent rounding/truncation across SQL, Python, and Power BI. |

---

## 2. Verification of No Unintended Row Loss
- Input row count (`data/raw/BlinkIT Grocery Data.csv`): **`8,523`**
- Output row count (`data/processed/retail_cleaned.csv` & `dbo.fact_retail_listings`): **`8,523`** (`0` rows dropped, `0` duplicates introduced).
