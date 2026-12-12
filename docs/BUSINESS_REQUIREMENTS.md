# Business Requirements — RetailPulse

## 1. Business Context & Problem Statement

Quick-commerce and grocery retail operators manage thousands of SKU–store combinations across diverse city tiers, store formats, and store footprints. Without unified visibility into **which product categories, dietary/fat segments, store formats, and geographic tiers drive revenue versus catalog volume**, leadership risks misallocating shelf space (`Item Visibility`), under-investing in high-performing store formats, and misinterpreting topline growth (such as confusing new store openings with organic store productivity).

**RetailPulse** establishes a clean, reproducible, end-to-end Business Intelligence pipeline across **SQL Server**, **Python**, and **Power BI** to evaluate catalog performance, audit data quality, reconcile KPIs across tools, and generate decision-ready recommendations.

---

## 2. Core Objectives

1. **Establish a Single Source of Truth:** Ensure `Total Sales`, `Average Sales`, `SKU–Outlet Record Count`, and `Average Rating` reconcile identically across SQL Server, Python, and Power BI.
2. **Audit & Preserve Data Integrity:** Identify structural data anomalies (missing weights, zero visibility, inconsistent labels, multi-valued outlet sizes) and document explicit analytical treatments before modeling.
3. **Evaluate Product & Portfolio Mix:** Measure sales concentration and rating consistency across `16` `Item Type` categories and `Item Fat Content` segments.
4. **Evaluate Outlet & Geographic Performance:** Compare performance across `Outlet Location Type` (`Tier 1–3`), `Outlet Type` (`Grocery Store`, `Supermarket Type1–3`), `Outlet Size`, and `Outlet Establishment Year`.
5. **Test Operational Drivers:** Quantify relationships between `Item Visibility`, `Item Weight`, `Rating`, and `Sales`—explicitly separating correlation from causation.

---

## 3. KPI Requirements

| KPI Name | Exact Definition | Target Grain & Precision |
|---|---|---|
| **Total Sales** | `SUM(Sales)` across active scope | Currency (`$#,##0.00` or `$#.##M`) |
| **Average Sales** | `AVG(Sales)` per SKU–outlet listing | Currency (`$#,##0.00` — **avoid integer truncation**) |
| **Catalog Listings (SKU–Outlet Records)** | `COUNT(*)` of `(Item Identifier, Outlet Identifier)` rows | Integer (`#,##0`) — *explicitly distinguished from unique SKUs (`1,559`) and customer orders* |
| **Unique SKUs** | `COUNT(DISTINCT Item Identifier)` | Integer (`#,##0`) |
| **Average Rating** | `AVG(Rating)` using decimal precision | Decimal (`0.00` or `0.0` — **must preserve decimals**) |
| **Sales Contribution (%)** | `Category Sales / Grand Total Sales × 100` | Percentage (`0.00%`) |

---

## 4. Analytical & Visualization Requirements

### 4.1 Granular Breakdowns (SQL + Python + BI)
1. **Sales & KPIs by Fat Content:** Total Sales, Average Sales, Record Count, `%` Share, and Average Rating for `Low Fat` vs. `Regular` (plus non-consumable `NC*` sensitivity check).
2. **Sales & KPIs by Item Type:** Full 16-category ranking (`Top 5` and `Bottom 5`) with sales share and average revenue per SKU listing.
3. **Fat Content × Outlet Location Tier:** Cross-tabulated / `PIVOT` comparison across `Tier 1`, `Tier 2`, and `Tier 3`.
4. **Outlet Establishment Cohort Analysis:** Sales, listing count, and per-outlet productivity by `Outlet Establishment Year` (explicitly controlling for multiple outlets opening in `2018`).
5. **Sales by Outlet Size:** Contribution share across `Small`, `Medium`, and `High`, accompanied by the `OUT010`/`OUT017`/`OUT045` structural caveat.
6. **Sales by Outlet Location Type:** Geographic distribution across `Tier 1`, `Tier 2`, and `Tier 3`.
7. **Comprehensive Outlet Type Matrix:** `Total Sales`, `SKU–Outlet Listings`, `Average Sales`, `Average Rating`, and `Average Item Visibility` by `Outlet Type`.
8. **Statistical Driver Analysis (New Enhancement):** Correlation and distribution checks for `Sales` vs. `Item Visibility`, `Item Weight`, and `Rating`.

### 4.2 Interactive Dashboard Requirements (`RetailPulse.pbix`)
- **Page 1 (`RetailPulse | Executive Sales Overview`):** Display 6 executive KPI cards (`Total Sales`, `Average Sales`, `Catalog Listings`, `Unique SKUs`, `Active Outlets`, `Average Rating`), global slicers (`item_type`, `outlet_type`, `outlet_location_type`, `item_fat_content_biz`), and breakdowns by fat content, location tier, and item type.
- **Page 2 (`RetailPulse | Outlet Performance & Data Quality`):** Surface data-quality audit cards (`Zero Visibility Listings`, `Original Missing Weight`, `Unresolved Weight Listings`), outlet-size (`canonical_outlet_size`) and establishment-year cohort charts, and a store-level performance table.

---

## 5. Out-of-Scope / Known Data Limitations
- **No Time-Series Dates:** Dataset contains `Outlet Establishment Year` only—no transaction dates, seasonality, or year-over-year sales trends.
- **No Cost, Margin, or Quantity Columns:** Profitability, basket size, and unit volume cannot be computed from `Sales` alone.
- **No Customer Identifiers:** Repeat purchase, churn, and customer LTV are out of scope.
