/*
===============================================================================
Script:      03_data_cleaning.sql
Project:     RetailPulse - Retail Business Intelligence & Analytics
Environment: Microsoft SQL Server (T-SQL)
Purpose:     Transform dbo.stg_blinkit_raw into a clean analytical view and
             populate the normalized star schema (dim_item, dim_outlet,
             fact_retail_listings) WITHOUT modifying raw staging data.
===============================================================================
*/

USE RetailPulseDB;
GO

/* ----------------------------------------------------------------------------
   1. Non-Destructive Cleaning View (dbo.vw_retail_clean)
   - Standardizes Item Fat Content ('LF', 'low fat' -> 'Low Fat'; 'reg' -> 'Regular')
   - Adds business-accurate super-category & Non-Edible fat classification
   - Flags zero visibility and computes cross-SKU imputed weight via CTE
---------------------------------------------------------------------------- */
IF OBJECT_ID('dbo.vw_retail_clean', 'V') IS NOT NULL
    DROP VIEW dbo.vw_retail_clean;
GO

CREATE VIEW dbo.vw_retail_clean AS
WITH sku_ref AS (
    SELECT
        item_identifier,
        AVG(item_weight) AS ref_item_weight
    FROM dbo.stg_blinkit_raw
    GROUP BY item_identifier
)
SELECT
    s.item_identifier,
    CASE LEFT(s.item_identifier, 2)
        WHEN 'FD' THEN 'Food'
        WHEN 'DR' THEN 'Drinks'
        WHEN 'NC' THEN 'Non-Consumable'
        ELSE 'Other'
    END AS item_super_category,
    s.item_type,
    CASE
        WHEN s.item_fat_content IN ('LF', 'low fat') THEN 'Low Fat'
        WHEN s.item_fat_content = 'reg'              THEN 'Regular'
        ELSE s.item_fat_content
    END AS item_fat_content_std,
    CASE
        WHEN LEFT(s.item_identifier, 2) = 'NC'       THEN 'Non-Edible'
        WHEN s.item_fat_content IN ('LF', 'low fat') THEN 'Low Fat'
        WHEN s.item_fat_content = 'reg'              THEN 'Regular'
        ELSE s.item_fat_content
    END AS item_fat_content_biz,
    s.outlet_identifier,
    s.outlet_establishment_year,
    s.outlet_location_type,
    s.outlet_size                                                       AS raw_outlet_size,
    s.outlet_type,
    s.item_visibility                                                   AS item_visibility_raw,
    NULLIF(s.item_visibility, 0)                                        AS item_visibility_clean,
    CASE WHEN s.item_visibility = 0 THEN 1 ELSE 0 END                   AS is_zero_visibility,
    s.item_weight                                                       AS item_weight_raw,
    COALESCE(s.item_weight, r.ref_item_weight)                          AS item_weight_imputed,
    CASE WHEN s.item_weight IS NULL AND r.ref_item_weight IS NOT NULL
         THEN 1 ELSE 0 END                                              AS is_weight_imputed,
    s.sales,
    s.rating
FROM dbo.stg_blinkit_raw AS s
LEFT JOIN sku_ref AS r
    ON s.item_identifier = r.item_identifier;
GO

/* ----------------------------------------------------------------------------
   2. Populate Star Schema (Idempotent Reload)
   Delete fact rows first to respect foreign keys.
---------------------------------------------------------------------------- */
DELETE FROM dbo.fact_retail_listings;
DELETE FROM dbo.dim_item;
DELETE FROM dbo.dim_outlet;
GO

/* 2a. Populate dim_item (1,559 unique SKUs) */
INSERT INTO dbo.dim_item (
    item_identifier,
    item_super_category,
    item_type,
    item_fat_content_std,
    item_fat_content_biz,
    reference_item_weight
)
SELECT
    item_identifier,
    MAX(item_super_category)  AS item_super_category,
    MAX(item_type)            AS item_type,
    MAX(item_fat_content_std) AS item_fat_content_std,
    MAX(item_fat_content_biz) AS item_fat_content_biz,
    AVG(item_weight_imputed)  AS reference_item_weight
FROM dbo.vw_retail_clean
GROUP BY item_identifier;
GO

/* 2b. Populate dim_outlet (10 unique outlets)
   Note: Outlets with >1 distinct raw_outlet_size (OUT010, OUT017, OUT045)
   are labeled 'Mixed (Anomaly)' in canonical_outlet_size and flagged with
   has_mixed_outlet_size = 1 so no outlet size is silently fabricated. */
INSERT INTO dbo.dim_outlet (
    outlet_identifier,
    outlet_establishment_year,
    outlet_location_type,
    outlet_type,
    canonical_outlet_size,
    has_mixed_outlet_size
)
SELECT
    outlet_identifier,
    MAX(outlet_establishment_year) AS outlet_establishment_year,
    MAX(outlet_location_type)      AS outlet_location_type,
    MAX(outlet_type)               AS outlet_type,
    CASE
        WHEN COUNT(DISTINCT raw_outlet_size) = 1 THEN MAX(raw_outlet_size)
        ELSE 'Mixed (Anomaly)'
    END AS canonical_outlet_size,
    CASE
        WHEN COUNT(DISTINCT raw_outlet_size) > 1 THEN 1
        ELSE 0
    END AS has_mixed_outlet_size
FROM dbo.vw_retail_clean
GROUP BY outlet_identifier;
GO

/* 2c. Populate fact_retail_listings (8,523 SKU-outlet rows) */
INSERT INTO dbo.fact_retail_listings (
    item_identifier,
    outlet_identifier,
    raw_outlet_size,
    item_visibility_raw,
    item_visibility_clean,
    is_zero_visibility,
    item_weight_raw,
    item_weight_imputed,
    is_weight_imputed,
    sales,
    rating
)
SELECT
    item_identifier,
    outlet_identifier,
    raw_outlet_size,
    item_visibility_raw,
    item_visibility_clean,
    is_zero_visibility,
    item_weight_raw,
    item_weight_imputed,
    is_weight_imputed,
    sales,
    rating
FROM dbo.vw_retail_clean;
GO

/* 3. Verify Star Schema Row Counts & Referential Completeness */
SELECT
    (SELECT COUNT(*) FROM dbo.dim_item)             AS dim_item_rows,
    (SELECT COUNT(*) FROM dbo.dim_outlet)           AS dim_outlet_rows,
    (SELECT COUNT(*) FROM dbo.fact_retail_listings) AS fact_rows;
GO
