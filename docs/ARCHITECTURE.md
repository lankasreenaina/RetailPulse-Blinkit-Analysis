# System Architecture — RetailPulse

## 1. End-to-End Data Flow

```text
  data/raw/BlinkIT Grocery Data.csv  (8,523 x 12, immutable raw source)
         │
         ├──────────────────────────────► [Track A: SQL Server (sql/01..05)]
         │                                  ├── dbo.stg_blinkit_raw (1:1 staging)
         │                                  ├── dbo.vw_retail_clean (non-destructive view)
         │                                  ├── dbo.dim_item (1,559 SKUs)
         │                                  ├── dbo.dim_outlet (10 stores)
         │                                  └── dbo.fact_retail_listings (8,523 rows)
         │                                               │
         │                                               ▼
         │                                  [Track C: Power BI (dashboard/powerbi/RetailPulse.pbix)]
         │                                    ├── SQL Server Star Schema (dim_item, dim_outlet, fact_retail_listings)
         │                                    ├── _Measures (Executive KPIs + Data Quality Cards)
         │                                    └── 2-Page Report (Executive Overview & Data Quality)
         │
         └──────────────────────────────► [Track B: Python EDA (notebooks/retail_analysis.ipynb)]
                                            ├── Quality audit & cross-SKU imputation
                                            ├── SciPy correlation & cohort checks
                                            ├── data/processed/retail_cleaned.csv  (optional CSV Power BI fallback via power_query_m.pq)
                                            ├── assets/charts/*.png (6 charts)
                                            └── reports/python_kpi_summary.json
                                                       │
                                                       ▼
                                          [reports/VALIDATION_REPORT.md]
                                          (Cross-tool KPI & anomaly reconciliation)
```

---

## 2. Key Architectural Principles

1. **Immutability of Raw Data:** `data/raw/BlinkIT Grocery Data.csv` is never edited in place. All standardized and imputed fields live in downstream views (`dbo.vw_retail_clean`), star-schema tables, or `data/processed/retail_cleaned.csv`.
2. **Star Schema Integrity:** `dim_item` (`1,559` rows) and `dim_outlet` (`10` rows) enforce unique primary keys (`1:*` single-direction relationships to `fact_retail_listings`), preventing fan-out joins despite the `Outlet Size` multi-value anomaly in `OUT010`, `OUT017`, and `OUT045`.
3. **Portability:** Python resolves paths dynamically via `pathlib.Path`; SQL parameterizes the repo root via `$(RepoRoot)` in SQLCMD mode; Power BI connects to `RetailPulseDB` (with a parameterized `pRepoRoot` CSV fallback in `power_query_m.pq`).
4. **Numeric Precision Governance:** Monetary (`Sales`) and score (`Rating`) columns explicitly use `DECIMAL` / `Decimal Number` across SQL, Python, and Power BI to eliminate truncation and rounding drift.
