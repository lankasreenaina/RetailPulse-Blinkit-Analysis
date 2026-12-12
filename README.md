# RetailPulse – Retail Business Intelligence & Analytics

**RetailPulse** is an end-to-end retail analytics and Business Intelligence portfolio project built with **SQL Server (T-SQL)**, **Python (Pandas, NumPy, Matplotlib, Seaborn, SciPy)**, and **Power BI**. It analyzes `8,523` SKU–outlet catalog listings across `10` stores and `16` product categories to evaluate revenue drivers, expose structural data anomalies, and deliver decision-ready retail recommendations.

---

## 1. Business Problem & Objectives

Retail operations teams need reliable visibility into how product assortment, dietary labeling, store format, and city tier affect revenue and customer ratings. Inconsistent raw exports and unvalidated BI transformations can easily distort headline KPIs or hide confounding factors.

**Core Objectives:**
1. Build a reproducible, portable analytics pipeline with immutable raw data (`data/raw/`) and non-destructive cleaning.
2. Reconcile headline KPIs (`Total Sales`, `Average Sales`, `Catalog Listings`, `Average Rating`) to `0.00` variance across SQL Server, Python, and Power BI.
3. Audit and treat structural data anomalies transparently before modeling.
4. Separate true operational drivers from statistical artifacts and confounding variables.

---

## 2. Dataset Description & Provenance

- **Source File (Local Only — Not Redistributed):** Place `BlinkIT Grocery Data.csv` (`8,523` rows × `12` columns) into `data/raw/BlinkIT Grocery Data.csv` locally from its legitimate public/tutorial source.
- **Grain:** `1 row = 1 unique (Item Identifier, Outlet Identifier)` SKU–outlet listing (`1,559` unique SKUs × `10` outlets). *Note: This represents catalog listing performance rather than individual customer order baskets.*
- **Provenance:** Adapted from a publicly available Blinkit/BigMart-style grocery analytics dataset (companion workbook credited `Swapnajeet A`), refactored independently under **RetailPulse**. Raw and derived CSV files are excluded from this repository to respect third-party dataset redistribution boundaries.
- **Full Schema & Anomaly Register:** See [`docs/DATA_DICTIONARY.md`](docs/DATA_DICTIONARY.md).

---

## 3. Technology Stack

- **Database & Querying:** Microsoft SQL Server `17.x` (T-SQL: DDL, `BULK INSERT`, Views, Star Schema, `CASE`, `COALESCE`, `NULLIF`, `PIVOT`, CTEs, `JOIN`s, `HAVING`, `RANK`, `DENSE_RANK`, `ROW_NUMBER`, `OVER()`)
- **Data Engineering, EDA & Statistics:** Python `3.11+`, `pandas`, `numpy`, `matplotlib`, `seaborn`, `scipy.stats`
- **Business Intelligence:** Power BI Desktop (SQL Server Star Schema `dim_item`, `dim_outlet`, `fact_retail_listings`, `_Measures` DAX table, 2-page report; plus CSV fallback in `power_query_m.pq`)

---

## 4. Project Architecture & Folder Structure

See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) for the full pipeline diagram.

```text
RetailPulse/
├── data/
│   ├── raw/                        # Place BlinkIT Grocery Data.csv here locally (git-ignored)
│   └── processed/                  # Generated locally by notebook as retail_cleaned.csv (git-ignored)
├── notebooks/
│   └── retail_analysis.ipynb               # Portable, executed end-to-end EDA & stats notebook
├── sql/
│   ├── 01_database_setup.sql               # DB, staging table, BULK INSERT & star-schema DDL
│   ├── 02_data_quality_checks.sql          # Grain, nulls, zero-visibility & anomaly checks
│   ├── 03_data_cleaning.sql                # Non-destructive view + dim/fact population
│   ├── 04_kpi_analysis.sql                 # Reconciled KPIs, PIVOT, OVER() share of total
│   └── 05_business_insights.sql            # Cohort confounding, CTEs, RANK/DENSE_RANK/ROW_NUMBER
├── dashboard/
│   └── powerbi/
│       ├── RetailPulse.pbix                # Two-page Power BI Desktop report (SQL Server star schema)
│       ├── POWERBI_BUILD_GUIDE.md          # Model architecture & reconnection instructions
│       ├── dax_measures.dax                # Synchronized DAX measures reference
│       ├── power_query_m.pq                # Optional CSV-backed Power Query M fallback
│       └── README.md
├── reports/
│   ├── python_kpi_summary.json             # Machine-readable KPI benchmarks
│   ├── VALIDATION_REPORT.md                # SQL vs. Python reconciliation & verification status
│   └── PRIVACY_AND_GITHUB_CHECKLIST.md     # Repository hygiene checklist
├── assets/
│   ├── charts/                             # 6 publication-ready EDA charts from Python
│   └── dashboard-previews/                 # Power BI Desktop dashboard page previews
├── docs/
│   ├── ARCHITECTURE.md
│   ├── BUSINESS_INSIGHTS.md
│   ├── BUSINESS_REQUIREMENTS.md
│   ├── CLEANING_METHODOLOGY.md
│   └── DATA_DICTIONARY.md
├── requirements.txt
├── .gitignore
└── LICENSE
```

---

## 5. Data Cleaning Methodology

All transformations are non-destructive (full details in [`docs/CLEANING_METHODOLOGY.md`](docs/CLEANING_METHODOLOGY.md)):
- **Standardized `Item Fat Content`:** Unified `'LF'`, `'low fat'` → `'Low Fat'` and `'reg'` → `'Regular'`, and added `item_fat_content_biz` to separate `1,599` non-consumable (`NC*`) rows as `'Non-Edible'`.
- **Cross-SKU Weight Imputation:** Recovered `1,459` of `1,463` missing `Item Weight` rows (`OUT019`, `OUT027`) via SKU-level mean lookup while preserving raw weights and leaving `4` exclusive SKUs unfabricated.
- **Zero-Visibility Flagging:** Flagged `526` rows (`6.17%`) with `Item Visibility = 0.0` and masked `0.0` to `NULL`/`NaN` in `item_visibility_clean`.
- **Star-Schema Key Protection:** Flagged `OUT010`, `OUT017`, and `OUT045` (`has_mixed_outlet_size = 1`) in `dim_outlet` so multi-valued `Outlet Size` entries cannot cause fan-out joins.

---

## 6. SQL & Python Highlights

- **SQL (`sql/01`–`05`):** Deployed in `RetailPulseDB`, separating `dbo.stg_blinkit_raw` from `dbo.vw_retail_clean` and normalized star-schema tables (`dim_item`, `dim_outlet`, `fact_retail_listings`). Fixes legacy `CAST(AVG(Sales) AS INT)` truncation (`140` → `140.99`) and adds cohort normalization, `PIVOT`, `HAVING`, `DENSE_RANK() OVER (PARTITION BY ...)`, and cross-outlet weight consistency checks (`Q7`).
- **Python (`notebooks/retail_analysis.ipynb`):** Fixes a legacy print bug (which output `$1,201,681` as Average Sales instead of `$140.99`), runs Pearson & Spearman hypothesis tests, generates 6 diagnostic charts in `assets/charts/`, and exports `data/processed/retail_cleaned.csv`.

---

## 7. Power BI Dashboard Overview

[`dashboard/powerbi/RetailPulse.pbix`](dashboard/powerbi/RetailPulse.pbix) implements a clean two-page star-schema report backed by `RetailPulseDB` (with [`POWERBI_BUILD_GUIDE.md`](dashboard/powerbi/POWERBI_BUILD_GUIDE.md), [`dax_measures.dax`](dashboard/powerbi/dax_measures.dax), and CSV fallback [`power_query_m.pq`](dashboard/powerbi/power_query_m.pq)):
- **Page 1 (`RetailPulse | Executive Sales Overview`):** 6 KPI cards (`Total Sales`, `Average Sales`, `Catalog Listings`, `Unique SKUs`, `Active Outlets`, `Average Rating` preserved as decimal `3.97`), 4 slicers (`item_type`, `outlet_type`, `outlet_location_type`, `item_fat_content_biz`), fat-content donut, location column chart, and item-type bar chart.
- **Page 2 (`RetailPulse | Outlet Performance & Data Quality`):** 3 data-quality cards (`Zero Visibility Listings`, `Original Missing Weight`, `Unresolved Weight Listings`), `canonical_outlet_size` and `outlet_establishment_year` column charts, outlet summary table, and the `2018` cohort/anomaly note.

## Power BI Dashboard Preview

### Executive Sales Overview
![Executive Sales Overview](assets/dashboard-previews/executive-sales-overview.png)

### Outlet Performance & Data Quality
![Outlet Performance & Data Quality](assets/dashboard-previews/outlet-performance-data-quality.png)

---

## 8. Key Verified Findings & Recommendations

| KPI | Verified Value |
|---|---:|
| **Total Sales** | **`$1,201,681.49`** (`$1.20M`) |
| **Average Sales per Listing** | **`$140.99`** |
| **Catalog Listings (`Unique SKUs`)** | **`8,523`** (`1,559` SKUs across `10` stores) |
| **Average Rating** | **`3.97`** (`4.0` at 1 d.p.) |

1. **Assortment Breadth Drives Category Revenue:** Top 5 categories (`Fruits and Vegetables`, `Snack Foods`, `Household`, `Frozen Foods`, `Dairy`) contribute **59.03%** of sales (`$709.4K`). Niche categories like `Starchy Foods` (`$147.84/listing`) and `Seafood` (`$141.84/listing`) match or beat the `$140.99` catalog average—indicating under-assortment rather than weak unit economics.
2. **Non-Consumables Distort Legacy "Low Fat" Reporting:** Separating `NC*` (`Non-Edible`) SKUs reveals `Low Fat` is **45.76%** (`$549.9K`), `Regular` is **35.40%** (`$425.4K`), and `Non-Edible` is **18.84%** (`$226.5K`).
3. **`2018` Cohort Spike Is a Two-Store Confounder:** `2018` totals `$204.5K` only because **2 outlets** opened (`OUT027` + `OUT019`), averaging **`$102.3K/store`**—lower than every single Supermarket cohort (`$129.1K–$133.1K/store`). `Tier 3` leads total sales (`$472.1K` / `39.29%`) via `4` outlets.
4. **No Linear Driver Effect From Rating or Visibility:** `Sales` shows no meaningful correlation with `Rating` (`r = 0.011, p = 0.30`) or `Item Visibility` (`r = -0.001, p = 0.90`).

**Recommendations:** Expand SKU depth selectively in high-yield under-represented categories (`Starchy Foods`, `Seafood`), enforce `Non-Edible` catalog taxonomy rules, evaluate new store rollouts on per-store/format economics rather than cohort totals, and run controlled A/B placement tests rather than inferring causality from observational shelf visibility. Full details in [`docs/BUSINESS_INSIGHTS.md`](docs/BUSINESS_INSIGHTS.md).

---

## 9. How to Run Locally

1. **Obtain & Place the Dataset Locally:**
   Download `BlinkIT Grocery Data.csv` from its legitimate source and place it at `data/raw/BlinkIT Grocery Data.csv` (both `data/raw/*.csv` and `data/processed/*.csv` are git-ignored and not redistributed in this repository).
2. **Python Environment:**
   ```bash
   pip install -r requirements.txt
   ```
   Open and execute [`notebooks/retail_analysis.ipynb`](notebooks/retail_analysis.ipynb) top-to-bottom from `notebooks/` (or the repo root). This generates `data/processed/retail_cleaned.csv`, `reports/python_kpi_summary.json`, and the 6 charts in `assets/charts/`.
3. **SQL Server (SSMS / Azure Data Studio):**
   Update `:setvar RepoRoot` on line 22 of [`sql/01_database_setup.sql`](sql/01_database_setup.sql) to your local `RetailPulse` path, enable **SQLCMD Mode**, and run `sql/01_database_setup.sql` through `sql/05_business_insights.sql` in order.
4. **Power BI Desktop:**
   Open [`dashboard/powerbi/RetailPulse.pbix`](dashboard/powerbi/RetailPulse.pbix), update **Transform data → Data source settings** to your SQL Server instance (`RetailPulseDB`), and refresh (or follow [`POWERBI_BUILD_GUIDE.md`](dashboard/powerbi/POWERBI_BUILD_GUIDE.md) for the CSV fallback).
5. **Validation Summary:**
   Review [`reports/VALIDATION_REPORT.md`](reports/VALIDATION_REPORT.md) (`0.0000` variance across SQL Server, Python, and verified logic checks).

---

## 10. Limitations & Future Improvements

- **Limitations:** Cross-sectional snapshot with no transaction dates (no seasonality/YoY growth), no unit price/quantity or gross margin (no profit/basket analysis), and `OUT010`/`OUT017`/`OUT045` carry mixed `Outlet Size` tags in source data.
- **Future Improvements:** Incorporate longitudinal order-level timestamps & gross margin %, automate `pytest` + `sqlcmd` CI validation, and add interactive Power BI Service web embeds.
