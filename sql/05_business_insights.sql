/*
===============================================================================
Script:      05_business_insights.sql
Project:     RetailPulse - Retail Business Intelligence & Analytics
Environment: Microsoft SQL Server (T-SQL)
Purpose:     Deep-dive analytical queries using CTEs, JOINs, subqueries,
             HAVING, and window ranking functions (RANK, DENSE_RANK, ROW_NUMBER).
===============================================================================
*/

USE RetailPulseDB;
GO

/* ----------------------------------------------------------------------------
   Business Question 1 (Cohort Confounding Check):
   Why did 2018 show a ~$204.5K sales spike in the original Outlet Establishment
   chart? Is 2018 genuinely more productive per store, or did multiple stores open?
---------------------------------------------------------------------------- */
SELECT
    o.outlet_establishment_year,
    COUNT(DISTINCT o.outlet_identifier)                                         AS outlets_opened,
    CAST(SUM(f.sales) AS DECIMAL(12, 2))                                        AS cohort_total_sales,
    CAST(SUM(f.sales) / COUNT(DISTINCT o.outlet_identifier) AS DECIMAL(12, 2))  AS avg_sales_per_outlet,
    COUNT(*)                                                                    AS catalog_listings,
    CAST(AVG(f.sales) AS DECIMAL(10, 2))                                        AS avg_sales_per_listing,
    CAST(AVG(f.rating) AS DECIMAL(4, 2))                                        AS average_rating
FROM dbo.fact_retail_listings AS f
INNER JOIN dbo.dim_outlet AS o ON f.outlet_identifier = o.outlet_identifier
GROUP BY o.outlet_establishment_year
ORDER BY o.outlet_establishment_year ASC;
GO

/* ----------------------------------------------------------------------------
   Business Question 2 (Store-Level Leaderboard):
   How does each individual outlet rank by Total Sales, Average Sales per
   listing, and Shelf Visibility? (Demonstrates RANK, DENSE_RANK, ROW_NUMBER)
---------------------------------------------------------------------------- */
WITH outlet_metrics AS (
    SELECT
        o.outlet_identifier,
        o.outlet_type,
        o.outlet_location_type,
        o.canonical_outlet_size,
        o.outlet_establishment_year,
        COUNT(*)                             AS catalog_listings,
        CAST(SUM(f.sales) AS DECIMAL(12, 2)) AS total_sales,
        CAST(AVG(f.sales) AS DECIMAL(10, 2)) AS average_sales,
        CAST(AVG(f.rating) AS DECIMAL(4, 2)) AS average_rating,
        CAST(AVG(f.item_visibility_raw) AS DECIMAL(6, 4)) AS avg_visibility
    FROM dbo.fact_retail_listings AS f
    INNER JOIN dbo.dim_outlet AS o ON f.outlet_identifier = o.outlet_identifier
    GROUP BY
        o.outlet_identifier, o.outlet_type, o.outlet_location_type,
        o.canonical_outlet_size, o.outlet_establishment_year
)
SELECT
    ROW_NUMBER() OVER (ORDER BY total_sales DESC)   AS row_num_sales,
    RANK()       OVER (ORDER BY total_sales DESC)   AS rank_sales,
    DENSE_RANK() OVER (ORDER BY average_sales DESC) AS dense_rank_avg_sales,
    outlet_identifier,
    outlet_type,
    outlet_location_type,
    canonical_outlet_size,
    outlet_establishment_year,
    catalog_listings,
    total_sales,
    average_sales,
    average_rating,
    avg_visibility
FROM outlet_metrics
ORDER BY total_sales DESC;
GO

/* ----------------------------------------------------------------------------
   Business Question 3 (Top Categories per City Tier):
   What are the Top 3 Item Types in each Outlet Location Type (Tier 1, 2, 3)?
---------------------------------------------------------------------------- */
WITH tier_category_sales AS (
    SELECT
        o.outlet_location_type,
        i.item_type,
        CAST(SUM(f.sales) AS DECIMAL(12, 2)) AS total_sales,
        COUNT(*)                             AS catalog_listings
    FROM dbo.fact_retail_listings AS f
    INNER JOIN dbo.dim_item AS i   ON f.item_identifier = i.item_identifier
    INNER JOIN dbo.dim_outlet AS o ON f.outlet_identifier = o.outlet_identifier
    GROUP BY o.outlet_location_type, i.item_type
),
ranked_categories AS (
    SELECT
        outlet_location_type,
        item_type,
        total_sales,
        catalog_listings,
        DENSE_RANK() OVER (
            PARTITION BY outlet_location_type
            ORDER BY total_sales DESC
        ) AS tier_rank
    FROM tier_category_sales
)
SELECT
    outlet_location_type,
    tier_rank,
    item_type,
    total_sales,
    catalog_listings
FROM ranked_categories
WHERE tier_rank <= 3
ORDER BY outlet_location_type, tier_rank;
GO

/* ----------------------------------------------------------------------------
   Business Question 4 (Subquery + HAVING Filter):
   Which Item Types generate more than $75,000 in total sales AND achieve
   above-overall-average sales per listing?
---------------------------------------------------------------------------- */
SELECT
    i.item_type,
    COUNT(*)                             AS catalog_listings,
    CAST(SUM(f.sales) AS DECIMAL(12, 2)) AS total_sales,
    CAST(AVG(f.sales) AS DECIMAL(10, 2)) AS average_sales,
    CAST(AVG(f.rating) AS DECIMAL(4, 2)) AS average_rating
FROM dbo.fact_retail_listings AS f
INNER JOIN dbo.dim_item AS i ON f.item_identifier = i.item_identifier
GROUP BY i.item_type
HAVING SUM(f.sales) > 75000
   AND AVG(f.sales) > (SELECT AVG(sales) FROM dbo.fact_retail_listings)
ORDER BY total_sales DESC;
GO

/* ----------------------------------------------------------------------------
   Business Question 5 (Zero-Visibility Sensitivity Check):
   Do the 526 listings with Item Visibility = 0 behave differently in Sales
   or Rating compared to listings with positive visibility?
---------------------------------------------------------------------------- */
SELECT
    CASE WHEN is_zero_visibility = 1 THEN 'Zero Visibility (0.0)'
         ELSE 'Positive Visibility (>0)' END AS visibility_group,
    COUNT(*)                                 AS catalog_listings,
    CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5, 2)) AS listing_pct,
    CAST(SUM(sales) AS DECIMAL(12, 2))       AS total_sales,
    CAST(AVG(sales) AS DECIMAL(10, 2))       AS average_sales,
    CAST(AVG(rating) AS DECIMAL(4, 2))       AS average_rating
FROM dbo.fact_retail_listings
GROUP BY is_zero_visibility;
GO
