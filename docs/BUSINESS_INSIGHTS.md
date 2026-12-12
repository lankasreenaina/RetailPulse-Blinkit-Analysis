# Business Insights & Strategic Recommendations — RetailPulse

Every finding below is validated directly from `data/raw/BlinkIT Grocery Data.csv` (`8,523` SKU–outlet listings, `$1,201,681.49` total sales) and distinguishes **observed correlation** from **causation**.

---

## Insight 1: Revenue Concentration Is Driven by Catalog Breadth, While Average Ticket Is Remarkably Flat Across Categories
- **What the data indicates:** The top 5 categories—`Fruits and Vegetables` (`$178.1K`, `14.82%`), `Snack Foods` (`$175.4K`, `14.60%`), `Household` (`$136.0K`, `11.32%`), `Frozen Foods` (`$118.6K`, `9.87%`), and `Dairy` (`$101.3K`, `8.43%`)—generate **59.03%** (`$709.4K`) of total revenue (`$1,201.7K`). Meanwhile, the bottom 3 (`Starchy Foods`, `Breakfast`, `Seafood`) generate just **3.87%** (`$46.6K`), yet their **average sales per listing** (`$147.84`, `$141.79`, `$141.84`) match or exceed the overall mean (`$140.99`). Conversely, `Baking Goods` has strong listing breadth (`648` listings) but the lowest average sales per listing (`$126.38`).
- **Why it matters:** Low total revenue in categories like `Seafood` (`64` listings) or `Starchy Foods` (`148` listings) reflects **limited assortment depth**, not weak per-SKU revenue. Meanwhile, `Household` (`$149.42/listing`, rating `4.00`) and `Dairy` (`$148.50/listing`, rating `3.97`) combine high revenue per listing with strong ratings.
- **Decision influenced:** Category assortment expansion vs. SKU rationalization.
- **Recommended action:** Pilot targeted SKU expansion in high-yielding, under-assorted categories (`Starchy Foods`, `Seafood` in `Tier 1`/`Tier 2` Supermarkets) and audit pricing/pack-size mix in `Baking Goods` (`$126.38/listing`) to lift per-listing yield.
- **Additional data needed:** Unit volume, gross margin `%`, spoilage/shrinkage rates (critical for `Fruits and Vegetables`, `Dairy`, and `Seafood`).

---

## Insight 2: Nearly 29% of Legacy "Low Fat" Sales Are Actually Non-Consumable Products
- **What the data indicates:** Under raw labeling, `Low Fat` accounts for `$776.3K` (`64.60%`) vs. `Regular` at `$425.4K` (`35.40%`). However, `1,599` listings (`18.84%` of total revenue = `$226.5K`) carry `NC*` (`Non-Consumable`) identifiers (`Household`, `Health and Hygiene`, `Others`). Separating `Non-Edible` yields: `Low Fat` = **45.76%** (`$549.9K`), `Regular` = **35.40%** (`$425.4K`), and `Non-Edible` = **18.84%** (`$226.5K`).
- **Why it matters:** Merchandising or health-positioned campaigns built on the unadjusted `64.6%` figure would overestimate demand for low-fat food/beverages by `18.8` percentage points.
- **Decision influenced:** Health-segment marketing, catalog taxonomy governance, and cross-sell bundling.
- **Recommended action:** Adopt the 3-way classification (`Low Fat`, `Regular`, `Non-Edible`) in catalog reporting and fix upstream SKU onboarding validation so `NC*` items cannot receive dietary fat tags.
- **Additional data needed:** Brand/sub-category tags and basket co-occurrence data (to test whether `Household` items anchor higher-margin baskets).

---

## Insight 3: Store Format (Supermarket vs. Grocery Store) Drives Scale, Not Establishment Year (`2018` Cohort Confounding)
- **What the data indicates:**
  - All `8` **Supermarket** outlets (`Supermarket Type1/2/3`) perform almost identically at the store level: **`926–935` listings** and **`$129.1K–$133.1K`** per store (`~10.8%–11.1%` of total revenue each). `Supermarket Type1` (`6` stores) contributes `65.54%` (`$787.5K`) purely because it has `6` of the `10` stores.
  - The `2` **Grocery Stores** (`OUT010` in `Tier 3`, `OUT019` in `Tier 1`) carry roughly **42% fewer listings** (`555` and `528` rows) and generate `$78.1K` and `$73.8K`, yet maintain virtually identical per-listing sales (`$140.78` and `$139.79`) and higher ratings (`3.98` and `4.00`).
  - Crucially, the apparent `2018` revenue peak (`$204.5K`) in the raw cohort chart is a **confounding artifact**: `2018` is the only year in which **2 stores** opened (`OUT027` + `OUT019`). Normalized per store, `2018` averages **`$102.3K`**, trailing every Supermarket cohort (`$129.1K–$133.1K`).
- **Why it matters:** Without normalizing by store count and format, leadership could misallocate capital assuming `2018` store designs or locations outperformed other cohorts.
- **Decision influenced:** Store expansion strategy, dark-store format sizing, and capital allocation.
- **Recommended action:** Evaluate store rollout ROI on a **per-store and per-listing** basis segmented by `Outlet Type`. Prioritize Supermarket-scale SKU assortment (`~930` SKUs) in `Tier 3` and `Tier 2` growth hubs (`Tier 3` leads total sales at `$472.1K` / `39.29%` across `4` outlets).
- **Additional data needed:** Store square footage, operating rent/labor costs, delivery radius, and time-series monthly sales to measure true ramp-up curves.

---

## Insight 4: Visibility, Rating, and Weight Do Not Drive Per-Listing Sales in This Catalog
- **What the data indicates:**
  - `Sales` vs. `Rating`: Pearson `r = 0.0113` (`p = 0.2957`), Spearman `rho = -0.0004` (`p = 0.9671`) → **no correlation**.
  - `Sales` vs. `Item Visibility`: Pearson `r = -0.0013` (`p = 0.9034`) raw; `r = -0.0057` (`p = 0.6103`) excluding `526` zero-visibility rows → **no linear relationship**. Notice also that `Grocery Stores` average `0.1049` visibility per listing simply because total store visibility (~`56–57`) is divided across ~`540` SKUs instead of ~`930` (`~0.060` in Supermarkets)—a **denominator/mechanical effect**, not evidence that higher visibility lowers store sales.
  - `Sales` vs. `Item Weight (imputed)`: `r = 0.0260` (`p = 0.0165`) → statistically detectable only due to `n = 8,519`, explaining `< 0.1%` (`r² = 0.07%`) of variance.
  - Ratings are tightly clustered around `4.0` across every tier (`3.96–3.98`) and format (`3.95–3.99`).
- **Why it matters:** Reallocating physical shelf visibility or assuming higher-rated SKUs automatically outsell lower-rated ones is **not supported** by this dataset. Furthermore, `526` zero-visibility listings average `$138.12` in sales (`$72.6K` total), confirming `0.0` is an upstream data-capture gap rather than unstocked inventory.
- **Decision influenced:** Merchandising analytics, app/shelf placement testing, and data governance.
- **Recommended action:** Do **not** infer causal visibility elasticity from observational catalog snapshots; run controlled A/B placement tests in-app/in-store, and enforce POS/catalog validation to eliminate `Item Visibility = 0.0`, missing `Item Weight` (`OUT019`/`OUT027`), and inconsistent `Outlet Size` tags (`OUT010`/`OUT017`/`OUT045`).
- **Additional data needed:** Unit price (`MRP`), promotional/discount flags, customer impressions/clicks, and A/B test logs.
