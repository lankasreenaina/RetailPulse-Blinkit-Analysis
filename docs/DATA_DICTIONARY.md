# Data Dictionary — RetailPulse

## 1. Dataset Overview & Provenance

- **Raw Source File:** `data/raw/BlinkIT Grocery Data.csv` (immutable; `8,523` rows × `12` columns)
- **Provenance & Attribution:** Originally adapted from a public retail grocery / BigMart-style SKU–outlet dataset distributed for Blinkit analytics tutorials (companion Excel workbook metadata credited `Swapnajeet A`). The original project structure and reference implementation were provided with explicit permission from the previous project creator for independent learning, refactoring, and portfolio redevelopment under **RetailPulse**.
- **Table Grain (Unit of Observation):** One row = **1 unique `(Item Identifier, Outlet Identifier)` pair** (`8,523` unique pairs across `1,559` unique SKUs and `10` unique outlets).  
  > **Important Analytical Note:** Because each `(Item Identifier, Outlet Identifier)` combination appears at most once, `COUNT(*)` represents the count of **active SKU–outlet catalog records**, *not* individual customer orders or unit quantities sold.

---

## 2. Column Definitions

| # | Column Name | SQL Snake-Case Target | Data Type | Nullable | Allowed / Observed Values | Description |
|---:|---|---|---|---|---|---|
| 1 | `Item Fat Content` | `item_fat_content` | String (`VARCHAR`) | No (`0` nulls) | Raw: `Low Fat`, `Regular`, `LF`, `low fat`, `reg` | Fat content classification of the item. Contains casing/abbreviation inconsistencies (`LF`, `low fat`, `reg`) and appears on non-consumables (`NC*`). |
| 2 | `Item Identifier` | `item_identifier` | String (`VARCHAR`) | No (`0` nulls) | `1,559` unique codes (`FD*`, `NC*`, `DR*`) | Unique SKU identifier. Prefix encodes super-category: `FD` = Food (`6,125` rows), `NC` = Non-Consumable (`1,599` rows), `DR` = Drinks (`799` rows). |
| 3 | `Item Type` | `item_type` | String (`VARCHAR`) | No (`0` nulls) | `16` categories (e.g., `Fruits and Vegetables`, `Snack Foods`, `Household`, `Dairy`, `Seafood`) | Product category name. |
| 4 | `Outlet Establishment Year` | `outlet_establishment_year` | Integer (`INT`) | No (`0` nulls) | `2011, 2012, 2014, 2015, 2016, 2017, 2018, 2020, 2022` | Year the outlet opened (`9` distinct years; `2018` had `2` openings, and `2013`, `2019`, `2021` had none). |
| 5 | `Outlet Identifier` | `outlet_identifier` | String (`VARCHAR`) | No (`0` nulls) | `10` outlets (`OUT010`, `OUT013`, `OUT017`, `OUT018`, `OUT019`, `OUT027`, `OUT035`, `OUT045`, `OUT046`, `OUT049`) | Unique store/outlet ID. |
| 6 | `Outlet Location Type` | `outlet_location_type` | String (`VARCHAR`) | No (`0` nulls) | `Tier 1`, `Tier 2`, `Tier 3` | Urban tier classification of the outlet's city/market. |
| 7 | `Outlet Size` | `outlet_size` | String (`VARCHAR`) | No (`0` nulls) | `Small`, `Medium`, `High` | Physical footprint/size tier of the outlet. **See Anomaly #4 below.** |
| 8 | `Outlet Type` | `outlet_type` | String (`VARCHAR`) | No (`0` nulls) | `Grocery Store`, `Supermarket Type1`, `Supermarket Type2`, `Supermarket Type3` | Store format classification. |
| 9 | `Item Visibility` | `item_visibility` | Float (`DECIMAL`) | No (`0` nulls) | `0.000000` – `0.328391` | Share of total store display/shelf area allocated to the item in that outlet. **See Anomaly #2 below.** |
| 10 | `Item Weight` | `item_weight` | Float (`DECIMAL`) | Yes (`1,463` nulls) | `4.555` – `21.350` | Product weight (numeric; unit not explicitly specified in source metadata). **See Anomaly #1 below.** |
| 11 | `Sales` | `sales` | Float (`DECIMAL`) | No (`0` nulls) | `31.2900` – `266.8884` | Total recorded sales value (currency formatted as `$` in reference visuals) for that SKU at that outlet. |
| 12 | `Rating` | `rating` | Float (`DECIMAL`) | No (`0` nulls) | `1.0` – `5.0` (`39` distinct decimal values) | Customer rating score for the SKU–outlet record (exact mean `3.965857`). **Must remain decimal (`FLOAT`/`DECIMAL`), not integer.** |

---

## 3. Documented Data Anomalies & Implemented Treatments

Per RetailPulse analytical standards, anomalies were documented prior to modeling and resolved non-destructively (full details in [`CLEANING_METHODOLOGY.md`](CLEANING_METHODOLOGY.md)):

1. **Structural Missingness in `Item Weight` (`1,463` rows / `17.17%`):**
   - `100%` of nulls occur in exactly two outlets: `OUT019` (`528/528` null) and `OUT027` (`935/935` null); the remaining `8` outlets have `0` nulls.
   - *Implemented treatment:* Cross-SKU mean lookup (`item_weight_imputed` + `is_weight_imputed` flag) recovers `1,459` of `1,463` rows (`99.7%`); the `4` exclusive SKUs remain `NULL` rather than fabricating weights.
2. **Zero Values in `Item Visibility` (`526` rows / `6.17%`):**
   - `Item Visibility = 0.0` is physically implausible for stocked items generating `Sales > 0`.
   - *Implemented treatment:* Preserved raw values while adding `is_zero_visibility` flag and masking `0.0` to `NULL`/`NaN` in `item_visibility_clean`.
3. **Inconsistent & Semantically Odd `Item Fat Content`:**
   - Raw values contain `LF` (`316`), `low fat` (`112`), and `reg` (`117`) alongside `Low Fat` (`5,089`) and `Regular` (`2,889`). Additionally, `1,599` non-consumable (`NC*`) items (`Health and Hygiene`, `Household`, `Others`) are labeled `Low Fat`/`LF`/`low fat`.
   - *Implemented treatment:* Standardized labels in `item_fat_content_std` (`Low Fat` / `Regular`) and added `item_super_category` plus `item_fat_content_biz` (`Low Fat`, `Regular`, `Non-Edible`).
4. **Multi-Valued `Outlet Size` Within Single Outlets (`OUT010`, `OUT017`, `OUT045`):**
   - While `7` outlets have a single consistent `Outlet Size`, `OUT010` (`233 High / 265 Medium / 57 Small`), `OUT017` (`314 High / 244 Medium / 368 Small`), and `OUT045` (`274 High / 329 Medium / 326 Small`) contain all three sizes across rows of the same `Outlet Identifier`.
   - *Implemented treatment:* `dim_outlet` assigns `canonical_outlet_size = 'Mixed (Anomaly)'` and `has_mixed_outlet_size = 1` for these 3 stores to prevent fan-out joins, while `fact_retail_listings` retains `raw_outlet_size`.
5. **`Rating` Precision Sensitivity:**
   - Legacy Power BI cast `Rating` to `Int64.Type`, shifting the mean from `3.9659` (`4.0`) to `3.9209` (`3.9`). Both SQL (`DECIMAL(3,1)`) and Power BI (`Decimal Number`) preserve full decimal precision.
