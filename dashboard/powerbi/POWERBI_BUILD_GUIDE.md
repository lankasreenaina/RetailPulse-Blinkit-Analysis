# Power BI Desktop Build & Architecture Guide — RetailPulse

`RetailPulse.pbix` is a two-page Power BI Desktop report built on the `RetailPulseDB` SQL Server star schema (`dim_item`, `dim_outlet`, `fact_retail_listings`) and a dedicated `_Measures` table.

---

## 1. Improvements Over the Legacy Dashboard

| Area | Legacy Implementation | RetailPulse Implementation |
|---|---|---|
| **Data Source & Model** | Single flat Excel table (`Relationships: []`) with hard-coded local path | Star schema (`dim_item`, `dim_outlet`, `fact_retail_listings`) backed by SQL Server `RetailPulseDB` (with CSV Power Query fallback in `power_query_m.pq`) |
| **`Rating` Data Type** | Cast to `Int64.Type` in Power Query → distorted `Average Rating` from `3.97` (`4.0`) to **`3.9`** | Stored as `DECIMAL(3,1)` / Decimal Number → displays **`3.97` (`4.0`)** accurately |
| **Metric Naming** | Ambiguous `No.of Items` | Explicit `Catalog Listings`, `Unique SKUs`, and `Active Outlets` |
| **Fat Content** | Non-consumable `NC*` items bundled into `Low Fat` | Business-adjusted `item_fat_content_biz` slicer/chart separating `Non-Edible` (`18.84%`) |
| **Data Quality & Cohort Transparency** | Hidden missing weights (`1,463`), zero-visibility rows (`526`), and uncontextualized `2018` spike | Dedicated **Page 2** displaying data-quality KPIs, `canonical_outlet_size`, and the `2018` two-store cohort callout |

---

## 2. Data Model & Relationships

- **Source Tables (`RetailPulseDB`):**
  - `dim_item` (`1,559` rows) — PK `item_identifier`
  - `dim_outlet` (`10` rows) — PK `outlet_identifier`
  - `fact_retail_listings` (`8,523` rows) — FK `item_identifier`, `outlet_identifier`
  - `_Measures` — Calculation table holding explicit DAX measures
- **Relationships (`1:*`, Single Direction):**
  - `dim_item[item_identifier]` (`1`) ──► `fact_retail_listings[item_identifier]` (`*`)
  - `dim_outlet[outlet_identifier]` (`1`) ──► `fact_retail_listings[outlet_identifier]` (`*`)

---

## 3. Report Canvas Layout (`RetailPulse.pbix`, `1920×1080`)

### Page 1 — `RetailPulse | Executive Sales Overview`
- **KPI Cards (`6`):** `Total Sales` (`$1.20M` / `$1,201,681.49`), `Average Sales` (`$140.99`), `Catalog Listings` (`8,523`), `Unique SKUs` (`1,559`), `Active Outlets` (`10`), `Average Rating` (`3.97` / `4.0`).
- **Slicers (`4`):** `dim_item[item_type]`, `dim_outlet[outlet_type]`, `dim_outlet[outlet_location_type]`, `dim_item[item_fat_content_biz]`.
- **Visuals (`3`):**
  - Donut Chart: `dim_item[item_fat_content_biz]` × `Total Sales`
  - Clustered Column Chart: `dim_outlet[outlet_location_type]` × `Total Sales`
  - Clustered Bar Chart: `dim_item[item_type]` × `Total Sales`

### Page 2 — `RetailPulse | Outlet Performance & Data Quality`
- **Data Quality Cards (`3`):** `Zero Visibility Listings` (`526`), `Original Missing Weight` (`1,463`), `Unresolved Weight Listings` (`4`).
- **Visuals (`3`) + Executive Callout:**
  - Clustered Column Chart: `dim_outlet[canonical_outlet_size]` × `Total Sales`
  - Clustered Column Chart: `dim_outlet[outlet_establishment_year]` × `Total Sales`
  - Table: `dim_outlet[outlet_identifier]`, `outlet_type`, `outlet_location_type`, `outlet_establishment_year`, `Total Sales`, `Catalog Listings`, `Average Rating`, `Zero Visibility Listings`
  - Executive Note: *"2018 sales peaked with two new outlet openings; outlet-size data also has classification anomalies."*

---

## 4. Reconnecting on Another Machine

1. **SQL Server Path (matches `RetailPulse.pbix` directly):**
   - Execute `sql/01_database_setup.sql` through `sql/03_data_cleaning.sql` on your SQL Server instance to populate `RetailPulseDB`.
   - Open `RetailPulse.pbix` in Power BI Desktop → **Transform data → Data source settings** → point the SQL Server source to your server/instance and click **Refresh**.
2. **CSV Fallback (no SQL Server required):**
   - Use [`power_query_m.pq`](power_query_m.pq) with the `pRepoRoot` parameter pointing to your local `RetailPulse` directory to load `data/processed/retail_cleaned.csv`.
3. **Portfolio Screenshot Export (Optional):**
   - Export Page 1 and Page 2 screenshots to `assets/` (e.g., `assets/dashboard_page1.png`, `assets/dashboard_page2.png`) and link them in the root `README.md`.
