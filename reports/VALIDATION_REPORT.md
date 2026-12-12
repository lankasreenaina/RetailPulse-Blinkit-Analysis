# Cross-Tool Data Validation Report — RetailPulse

**Validation Date:** 2026-12-12  
**Source Dataset:** `data/raw/BlinkIT Grocery Data.csv` (`8,523` rows × `12` columns)  
**Processed Dataset:** `data/processed/retail_cleaned.csv` (`8,523` rows × `22` columns)  
**SQL Database:** `RetailPulseDB` (Microsoft SQL Server `17.00.1165` on `localhost`)

---

## 1. Execution & Verification Scope

| Component | Verification Status | Method & Notes |
|---|---|---|
| **SQL Server & `RetailPulseDB`** (`sql/01`–`05`) | **Implemented & Verified Live** | `MSSQLSERVER` (`17.00.1165`) is running with `RetailPulseDB` online. Read-only checks confirmed `dbo.stg_blinkit_raw` (`8,523`), `dbo.vw_retail_clean` (`8,523`), `dbo.dim_item` (`1,559`), `dbo.dim_outlet` (`10`), and `dbo.fact_retail_listings` (`8,523`), matching Python control totals (`1201681.4928`, `140.9928`, `3.9659`). Dimensional/window logic was also cross-checked against Python/SQLite (`0.0000` diff). |
| **Python Notebook** (`notebooks/retail_analysis.ipynb`) | **Executed & Passed** | All 17 code cells executed sequentially (`0` errors, `0` warnings) from `notebooks/`; exported `retail_cleaned.csv`, `python_kpi_summary.json`, and 6 PNG charts in `assets/charts/`. |
| **Power BI Dashboard** (`dashboard/powerbi/RetailPulse.pbix`) | **Built & Structure-Verified** | `RetailPulse.pbix` (`541,888` bytes, PBIR format) implements the 4-table star schema (`dim_item`, `dim_outlet`, `fact_retail_listings`, `_Measures`) across 2 pages (`Executive Sales Overview` and `Outlet Performance & Data Quality`). Because `DataModel` inside `.pbix` is compressed binary, interactive slicer visual state and exported PNG screenshots require Power BI Desktop review. |

---

## 2. Headline KPI Reconciliation

| KPI | Raw CSV / Python | SQL Server (`RetailPulseDB`) | Diff | Legacy Reference Bugs Resolved |
|---|---:|---:|---:|---|
| **Total Sales** | `$1,201,681.4928` (`$1.20M`) | `$1,201,681.4928` (`$1.20M`) | `0.0000` | Matches |
| **Average Sales** | `$140.9928` (`$140.99`) | `$140.9928` (`$140.99`) | `0.0000` | Legacy Python printed **`$1,201,681`** (`Total_Sales`); legacy SQL truncated to **`140`** (`CAST AS INT`) |
| **Catalog Listings** | `8,523` | `8,523` | `0` | Clarified as SKU–outlet catalog rows rather than "Number of Orders" |
| **Unique SKUs** | `1,559` | `1,559` | `0` | Verified via `dim_item` & `COUNT(DISTINCT item_identifier)` |
| **Active Outlets** | `10` | `10` | `0` | Verified via `dim_outlet` |
| **Average Rating** | `3.9659` (`3.97` / `4.0`) | `3.9659` (`3.97` / `4.0`) | `0.0000` | Legacy Power BI cast `Rating` to `Int64.Type`, displaying **`3.9`** instead of `4.0` |

---

## 3. Dimensional & Share-of-Total Reconciliation (Python vs. SQL Logic)

| Validation Check | Scope | Max Sales Diff (`$`) | Max `%` Share Diff | Count Match |
|---|---|---:|---:|---|
| **Fat Content (Standard)** | `Low Fat` (`$776,319.69` / `64.60%`), `Regular` (`$425,361.80` / `35.40%`) | `0.0000` | `0.00%` | Exact (`5,517` + `3,006` = `8,523`) |
| **Fat Content (Business-Adjusted)** | `Low Fat` (`$549,865.43` / `45.76%`), `Regular` (`$425,361.80` / `35.40%`), `Non-Edible` (`$226,454.26` / `18.84%`) | `0.0000` | `0.00%` | Exact (`3,918` + `3,006` + `1,599` = `8,523`) |
| **Item Type** | All `16` categories (`Fruits and Vegetables` `$178,124.08` down to `Seafood` `$9,077.87`) | `0.0000` | `0.00%` | Exact across all `16` categories |
| **Outlet Location Type** | `Tier 3` (`$472,133.03` / `39.29%`), `Tier 2` (`$393,150.65` / `32.72%`), `Tier 1` (`$336,397.81` / `27.99%`) | `0.0000` | `0.00%` | Exact (`3,350` + `2,785` + `2,388` = `8,523`) |
| **Outlet Type** | `Supermarket Type1` (`$787,549.89` / `65.54%`), `Grocery Store` (`$151,939.15` / `12.64%`), `Type2` (`$131,477.78` / `10.94%`), `Type3` (`$130,714.67` / `10.88%`) | `0.0000` | `0.00%` | Exact (`5,577` + `1,083` + `928` + `935` = `8,523`) |
| **Outlet Size (Raw Slice)** | `Medium` (`$507,895.74` / `42.27%`), `Small` (`$444,794.17` / `37.01%`), `High` (`$248,991.59` / `20.72%`) | `0.0000` | `0.00%` | Exact (`3,631` + `3,139` + `1,753` = `8,523`) |
| **Individual Outlets** | All `10` stores (`OUT035` `$133,103.91` down to `OUT019` `$73,807.58`) | `0.0000` | `< 1e-14` | Exact (`8,523` total) |

---

## 4. Data Quality & Anomaly Parity

| Check | Python | SQL Logic | Status |
|---|---:|---:|---|
| Exact row duplicates | `0` | `0` | **Reconciled** |
| Composite key `(item_identifier, outlet_identifier)` duplicates | `0` | `0` | **Reconciled** |
| Raw `item_weight` nulls (`OUT019`: `528`, `OUT027`: `935`) | `1,463` | `1,463` | **Reconciled** |
| Cross-SKU recoverable `item_weight` rows | `1,459` | `1,459` | **Reconciled** |
| Unrecoverable `item_weight` rows (exclusive to `OUT019`/`OUT027`) | `4` | `4` | **Reconciled** |
| Zero `item_visibility` rows (`6.17%`) | `526` | `526` | **Reconciled** |
| Mixed `outlet_size` anomaly outlets (`OUT010`, `OUT017`, `OUT045`) | `3` | `3` | **Reconciled** |

---

## 5. Optional Visual Sign-Off
- Export PNG screenshots of `RetailPulse.pbix` Page 1 and Page 2 from Power BI Desktop into `assets/` and link them in `README.md` before publishing.
