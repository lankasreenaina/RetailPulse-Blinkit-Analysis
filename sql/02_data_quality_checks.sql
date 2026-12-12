/*
===============================================================================
Script:      02_data_quality_checks.sql
Project:     RetailPulse - Retail Business Intelligence & Analytics
Environment: Microsoft SQL Server (T-SQL)
Purpose:     Profile dbo.stg_blinkit_raw before cleaning or modeling.
             Every check is read-only and maps to a specific data risk.
===============================================================================
*/

USE RetailPulseDB;
GO

/* Q1. Grain & Duplicate Check: Is (item_identifier, outlet_identifier) unique? */
SELECT
    COUNT(*)                                                                  AS total_rows,
    COUNT(DISTINCT item_identifier)                                           AS unique_items,
    COUNT(DISTINCT outlet_identifier)                                         AS unique_outlets,
    COUNT(DISTINCT CONCAT(item_identifier, '|', outlet_identifier))           AS unique_item_outlet_pairs
FROM dbo.stg_blinkit_raw;

SELECT
    item_identifier,
    outlet_identifier,
    COUNT(*) AS duplicate_count
FROM dbo.stg_blinkit_raw
GROUP BY item_identifier, outlet_identifier
HAVING COUNT(*) > 1;
GO

/* Q2. Missing Value Profile: Which columns have NULLs and in which outlets? */
SELECT
    SUM(CASE WHEN item_fat_content IS NULL THEN 1 ELSE 0 END) AS null_fat_content,
    SUM(CASE WHEN item_identifier IS NULL THEN 1 ELSE 0 END)  AS null_item_id,
    SUM(CASE WHEN item_type IS NULL THEN 1 ELSE 0 END)        AS null_item_type,
    SUM(CASE WHEN outlet_identifier IS NULL THEN 1 ELSE 0 END)AS null_outlet_id,
    SUM(CASE WHEN item_visibility IS NULL THEN 1 ELSE 0 END)  AS null_visibility,
    SUM(CASE WHEN item_weight IS NULL THEN 1 ELSE 0 END)      AS null_weight,
    SUM(CASE WHEN sales IS NULL THEN 1 ELSE 0 END)            AS null_sales,
    SUM(CASE WHEN rating IS NULL THEN 1 ELSE 0 END)           AS null_rating
FROM dbo.stg_blinkit_raw;

-- Structural missingness check: NULL item_weight concentrated in OUT019 & OUT027
SELECT
    outlet_identifier,
    outlet_type,
    COUNT(*)                                             AS total_listings,
    SUM(CASE WHEN item_weight IS NULL THEN 1 ELSE 0 END) AS missing_weight_rows,
    CAST(100.0 * SUM(CASE WHEN item_weight IS NULL THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5, 2)) AS missing_pct
FROM dbo.stg_blinkit_raw
GROUP BY outlet_identifier, outlet_type
HAVING SUM(CASE WHEN item_weight IS NULL THEN 1 ELSE 0 END) > 0
ORDER BY missing_weight_rows DESC;
GO

/* Q3. Categorical Standardization Audit: Check inconsistent Item Fat Content labels */
SELECT
    item_fat_content,
    LEFT(item_identifier, 2) AS item_prefix,
    COUNT(*)                 AS row_count
FROM dbo.stg_blinkit_raw
GROUP BY item_fat_content, LEFT(item_identifier, 2)
ORDER BY item_prefix, row_count DESC;
GO

/* Q4. Structural Anomaly Check: Do any outlets have multiple Outlet Sizes? */

SELECT
    outlet_identifier,
    outlet_establishment_year,
    outlet_location_type,
    outlet_type,
    COUNT(DISTINCT outlet_size) AS distinct_outlet_sizes,
    STRING_AGG(outlet_size_summary, ', ')
        WITHIN GROUP (ORDER BY outlet_size_summary) AS observed_sizes
FROM (
    SELECT
        outlet_identifier,
        outlet_establishment_year,
        outlet_location_type,
        outlet_type,
        outlet_size,
        CONCAT(outlet_size, ' (', COUNT(*), ')') AS outlet_size_summary
    FROM dbo.stg_blinkit_raw
    GROUP BY
        outlet_identifier,
        outlet_establishment_year,
        outlet_location_type,
        outlet_type,
        outlet_size
) AS sub
GROUP BY
    outlet_identifier,
    outlet_establishment_year,
    outlet_location_type,
    outlet_type
HAVING COUNT(DISTINCT outlet_size) > 1
ORDER BY outlet_identifier;
GO

/* Q5. Numerical Range & Implausible Zero Checks */
SELECT
    MIN(item_visibility)                                          AS min_visibility,
    MAX(item_visibility)                                          AS max_visibility,
    SUM(CASE WHEN item_visibility = 0 THEN 1 ELSE 0 END)          AS zero_visibility_rows,
    MIN(sales)                                                    AS min_sales,
    MAX(sales)                                                    AS max_sales,
    SUM(CASE WHEN sales <= 0 THEN 1 ELSE 0 END)                   AS non_positive_sales_rows,
    MIN(rating)                                                   AS min_rating,
    MAX(rating)                                                   AS max_rating,
    MIN(outlet_establishment_year)                                AS min_est_year,
    MAX(outlet_establishment_year)                                AS max_est_year
FROM dbo.stg_blinkit_raw;
GO

/* Q6. Cross-SKU Weight Imputation Feasibility:
   Can every missing item_weight in OUT019/OUT027 be recovered from another outlet? */
WITH sku_weights AS (
    SELECT
        item_identifier,
        MAX(item_weight) AS known_weight
    FROM dbo.stg_blinkit_raw
    GROUP BY item_identifier
)
SELECT
    COUNT(*)                                                                  AS total_missing_weight_rows,
    SUM(CASE WHEN sw.known_weight IS NOT NULL THEN 1 ELSE 0 END)              AS recoverable_via_sku,
    SUM(CASE WHEN sw.known_weight IS NULL THEN 1 ELSE 0 END)                  AS unrecoverable_skus
FROM dbo.stg_blinkit_raw AS s
LEFT JOIN sku_weights AS sw
    ON s.item_identifier = sw.item_identifier
WHERE s.item_weight IS NULL;
GO

/*Q7 additional done to verify: whether the same SKU has conflicting non-NULL weights across different outlets.*/

SELECT
    item_identifier,
    COUNT(DISTINCT item_weight) AS distinct_known_weights,
    MIN(item_weight) AS minimum_weight,
    MAX(item_weight) AS maximum_weight
FROM dbo.stg_blinkit_raw
WHERE item_weight IS NOT NULL
GROUP BY item_identifier
HAVING COUNT(DISTINCT item_weight) > 1
ORDER BY item_identifier;