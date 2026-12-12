/*
===============================================================================
Script:      04_kpi_analysis.sql
Project:     RetailPulse - Retail Business Intelligence & Analytics
Environment: Microsoft SQL Server (T-SQL)
Purpose:     Answer core KPI and dimensional breakdown questions using clean
             star-schema tables and reconciled precision.
===============================================================================
*/

USE RetailPulseDB;
GO

/* ----------------------------------------------------------------------------
   Business Question 1:
   What are the headline RetailPulse catalog KPIs (Total Sales, Average Sales
   per listing, Catalog Listings, Unique SKUs, and Average Rating)?
   Fix vs. Original SQL: Avoids CAST(AVG(Sales) AS INT) truncation (140 -> 140.99)
   and distinguishes catalog listings from unique SKUs / customer orders.
---------------------------------------------------------------------------- */
SELECT
    CAST(SUM(sales) AS DECIMAL(12, 2))               AS total_sales,
    CAST(SUM(sales) / 1000000.0 AS DECIMAL(10, 2))   AS total_sales_millions,
    CAST(AVG(sales) AS DECIMAL(10, 2))               AS average_sales,
    COUNT(*)                                         AS catalog_listings,
    COUNT(DISTINCT item_identifier)                  AS unique_skus,
    COUNT(DISTINCT outlet_identifier)                AS active_outlets,
    CAST(AVG(rating) AS DECIMAL(4, 2))               AS average_rating
FROM dbo.fact_retail_listings;
GO

/* ----------------------------------------------------------------------------
   Business Question 2:
   How do Sales, Catalog Listings, and Ratings split across Item Fat Content?
   (Includes both standard Low Fat/Regular reconciliation and Non-Edible view)
---------------------------------------------------------------------------- */
-- 2A. Standard reconciled Fat Content (matches legacy Power BI / Python split)
SELECT
    i.item_fat_content_std                                                      AS fat_content,
    CAST(SUM(f.sales) AS DECIMAL(12, 2))                                        AS total_sales,
    CAST(100.0 * SUM(f.sales) / SUM(SUM(f.sales)) OVER () AS DECIMAL(5, 2))     AS sales_pct,
    CAST(AVG(f.sales) AS DECIMAL(10, 2))                                        AS average_sales,
    COUNT(*)                                                                    AS catalog_listings,
    CAST(AVG(f.rating) AS DECIMAL(4, 2))                                        AS average_rating
FROM dbo.fact_retail_listings AS f
INNER JOIN dbo.dim_item AS i
    ON f.item_identifier = i.item_identifier
GROUP BY i.item_fat_content_std
ORDER BY total_sales DESC;

-- 2B. Business-adjusted Fat Content (separates Non-Consumable NC* items)
SELECT
    i.item_fat_content_biz                                                      AS fat_content_business,
    CAST(SUM(f.sales) AS DECIMAL(12, 2))                                        AS total_sales,
    CAST(100.0 * SUM(f.sales) / SUM(SUM(f.sales)) OVER () AS DECIMAL(5, 2))     AS sales_pct,
    CAST(AVG(f.sales) AS DECIMAL(10, 2))                                        AS average_sales,
    COUNT(*)                                                                    AS catalog_listings,
    CAST(AVG(f.rating) AS DECIMAL(4, 2))                                        AS average_rating
FROM dbo.fact_retail_listings AS f
INNER JOIN dbo.dim_item AS i
    ON f.item_identifier = i.item_identifier
GROUP BY i.item_fat_content_biz
ORDER BY total_sales DESC;
GO

/* ----------------------------------------------------------------------------
   Business Question 3:
   Which Item Types drive the highest and lowest sales, and do high-revenue
   categories achieve high revenue via higher average price/sales or volume?
---------------------------------------------------------------------------- */
SELECT
    i.item_type,
    i.item_super_category,
    CAST(SUM(f.sales) AS DECIMAL(12, 2))                                        AS total_sales,
    CAST(100.0 * SUM(f.sales) / SUM(SUM(f.sales)) OVER () AS DECIMAL(5, 2))     AS sales_pct,
    CAST(AVG(f.sales) AS DECIMAL(10, 2))                                        AS average_sales,
    COUNT(*)                                                                    AS catalog_listings,
    CAST(AVG(f.rating) AS DECIMAL(4, 2))                                        AS average_rating
FROM dbo.fact_retail_listings AS f
INNER JOIN dbo.dim_item AS i
    ON f.item_identifier = i.item_identifier
GROUP BY i.item_type, i.item_super_category
ORDER BY total_sales DESC;

-- Top 5 and Bottom 5 Item Types
SELECT TOP (5)
    i.item_type,
    CAST(SUM(f.sales) AS DECIMAL(12, 2)) AS total_sales,
    CAST(AVG(f.sales) AS DECIMAL(10, 2)) AS average_sales,
    COUNT(*)                             AS catalog_listings
FROM dbo.fact_retail_listings AS f
INNER JOIN dbo.dim_item AS i ON f.item_identifier = i.item_identifier
GROUP BY i.item_type
ORDER BY total_sales DESC;

SELECT TOP (5)
    i.item_type,
    CAST(SUM(f.sales) AS DECIMAL(12, 2)) AS total_sales,
    CAST(AVG(f.sales) AS DECIMAL(10, 2)) AS average_sales,
    COUNT(*)                             AS catalog_listings
FROM dbo.fact_retail_listings AS f
INNER JOIN dbo.dim_item AS i ON f.item_identifier = i.item_identifier
GROUP BY i.item_type
ORDER BY total_sales ASC;
GO

/* ----------------------------------------------------------------------------
   Business Question 4:
   How does Fat Content sales vary across Outlet Location Tiers (PIVOT view)?
---------------------------------------------------------------------------- */
SELECT
    outlet_location_type,
    ISNULL([Low Fat], 0.00) AS low_fat_sales,
    ISNULL([Regular], 0.00) AS regular_sales,
    ISNULL([Low Fat], 0.00) + ISNULL([Regular], 0.00) AS tier_total_sales
FROM (
    SELECT
        o.outlet_location_type,
        i.item_fat_content_std,
        CAST(SUM(f.sales) AS DECIMAL(12, 2)) AS total_sales
    FROM dbo.fact_retail_listings AS f
    INNER JOIN dbo.dim_item AS i   ON f.item_identifier = i.item_identifier
    INNER JOIN dbo.dim_outlet AS o ON f.outlet_identifier = o.outlet_identifier
    GROUP BY o.outlet_location_type, i.item_fat_content_std
) AS src
PIVOT (
    SUM(total_sales)
    FOR item_fat_content_std IN ([Low Fat], [Regular])
) AS pvt
ORDER BY outlet_location_type;
GO

/* ----------------------------------------------------------------------------
   Business Question 5:
   How do Outlet Location Type, Outlet Size (row-level), and Outlet Type perform?
---------------------------------------------------------------------------- */
-- 5A. Outlet Location Type
SELECT
    o.outlet_location_type,
    COUNT(DISTINCT o.outlet_identifier)                                         AS outlet_count,
    CAST(SUM(f.sales) AS DECIMAL(12, 2))                                        AS total_sales,
    CAST(100.0 * SUM(f.sales) / SUM(SUM(f.sales)) OVER () AS DECIMAL(5, 2))     AS sales_pct,
    CAST(AVG(f.sales) AS DECIMAL(10, 2))                                        AS average_sales,
    COUNT(*)                                                                    AS catalog_listings,
    CAST(AVG(f.rating) AS DECIMAL(4, 2))                                        AS average_rating
FROM dbo.fact_retail_listings AS f
INNER JOIN dbo.dim_outlet AS o ON f.outlet_identifier = o.outlet_identifier
GROUP BY o.outlet_location_type
ORDER BY total_sales DESC;

-- 5B. Raw Outlet Size (preserves row-level slice totals; see 05_business_insights for anomaly view)
SELECT
    f.raw_outlet_size                                                           AS outlet_size,
    CAST(SUM(f.sales) AS DECIMAL(12, 2))                                        AS total_sales,
    CAST(100.0 * SUM(f.sales) / SUM(SUM(f.sales)) OVER () AS DECIMAL(5, 2))     AS sales_pct,
    CAST(AVG(f.sales) AS DECIMAL(10, 2))                                        AS average_sales,
    COUNT(*)                                                                    AS catalog_listings
FROM dbo.fact_retail_listings AS f
GROUP BY f.raw_outlet_size
ORDER BY total_sales DESC;

-- 5C. Outlet Type Performance Matrix
SELECT
    o.outlet_type,
    COUNT(DISTINCT o.outlet_identifier)                                         AS outlet_count,
    CAST(SUM(f.sales) AS DECIMAL(12, 2))                                        AS total_sales,
    CAST(100.0 * SUM(f.sales) / SUM(SUM(f.sales)) OVER () AS DECIMAL(5, 2))     AS sales_pct,
    CAST(AVG(f.sales) AS DECIMAL(10, 2))                                        AS average_sales,
    COUNT(*)                                                                    AS catalog_listings,
    CAST(AVG(f.rating) AS DECIMAL(4, 2))                                        AS average_rating,
    CAST(AVG(f.item_visibility_raw) AS DECIMAL(6, 4))                           AS avg_visibility_raw
FROM dbo.fact_retail_listings AS f
INNER JOIN dbo.dim_outlet AS o ON f.outlet_identifier = o.outlet_identifier
GROUP BY o.outlet_type
ORDER BY total_sales DESC;
GO
