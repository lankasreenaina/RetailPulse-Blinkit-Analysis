# Power BI Workspace (`dashboard/powerbi/`)

This folder contains the completed **RetailPulse** Power BI report (`RetailPulse.pbix`) and its supporting documentation.

## Contents

- `RetailPulse.pbix` — Two-page interactive Power BI Desktop report backed by the `RetailPulseDB` SQL Server star schema (`dim_item`, `dim_outlet`, `fact_retail_listings`, `_Measures`).
  - **Page 1 (`RetailPulse | Executive Sales Overview`):** Headline KPI cards (`Total Sales`, `Average Sales`, `Catalog Listings`, `Unique SKUs`, `Active Outlets`, `Average Rating`), global slicers (`item_type`, `outlet_type`, `outlet_location_type`, `item_fat_content_biz`), fat-content donut, city-tier column chart, and item-type bar chart.
  - **Page 2 (`RetailPulse | Outlet Performance & Data Quality`):** Data quality cards (`Zero Visibility Listings`, `Original Missing Weight`, `Unresolved Weight Listings`), outlet-size and establishment-year column charts, outlet summary matrix/table, and cohort/anomaly notes.
- `dax_measures.dax` — Synchronized DAX reference for the `_Measures` table in `RetailPulse.pbix` plus supplementary diagnostic measures.
- `POWERBI_BUILD_GUIDE.md` — Architecture and setup guide for connecting `RetailPulse.pbix` to SQL Server (`RetailPulseDB`) or switching to the portable CSV-backed Power Query alternative (`power_query_m.pq`).
- `power_query_m.pq` — Optional CSV-based Power Query (`M`) alternative using `pRepoRoot` for users running without a local SQL Server instance.

## Connection & Portability Note

- `RetailPulse.pbix` connects to the local `RetailPulseDB` SQL Server database (`dim_item`, `dim_outlet`, `fact_retail_listings`). If you open `RetailPulse.pbix` on a different machine, run `sql/01`–`sql/03` on your SQL Server instance and update **Transform data → Data source settings** to match your server name, or load `data/processed/retail_cleaned.csv` via `power_query_m.pq`.
- Original reference `.pbix`/`.pbit` files remain untouched outside this repository in the reference archive.
