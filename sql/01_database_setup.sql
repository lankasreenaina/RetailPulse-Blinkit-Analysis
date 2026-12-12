/*
===============================================================================
Script:      01_database_setup.sql
Project:     RetailPulse - Retail Business Intelligence & Analytics
Environment: Microsoft SQL Server (T-SQL, SQL Server 2017+)
Purpose:     1. Idempotently create RetailPulseDB.
             2. Create raw staging table dbo.stg_blinkit_raw (1:1 CSV mirror).
             3. Load data/raw/BlinkIT Grocery Data.csv via BULK INSERT without
                modifying the source file.
             4. Verify post-load record count and control totals.
             5. Define clean star-schema target tables (populated in script 03).

Execution Note (SQLCMD Mode in SSMS / Azure Data Studio / sqlcmd):
  Update :setvar RepoRoot to your local RetailPulse folder path before running,
  or replace $(RepoRoot) in BULK INSERT with your local absolute path.
  SQL Server BULK INSERT runs server-side and does not accept relative '../' paths.
===============================================================================
*/

-- SQLCMD variable (enable Query -> SQLCMD Mode in SSMS)
-- Replace the placeholder below with your local RetailPulse folder path before executing.
:setvar RepoRoot "C:\path\to\RetailPulse"

IF DB_ID('RetailPulseDB') IS NULL
BEGIN
    CREATE DATABASE RetailPulseDB;
END;
GO

USE RetailPulseDB;
GO

/* ----------------------------------------------------------------------------
   1. Raw Staging Table (1:1 mirror of BlinkIT Grocery Data.csv)
   Design Notes:
   - Column order matches the CSV exactly for direct BULK INSERT mapping.
   - DECIMAL is used instead of INT/FLOAT for Sales and Rating to prevent
     silent integer truncation (e.g., AVG(Sales) = 140 vs 140.99) or rating
     precision loss (3.9 vs 3.97).
   - item_weight allows NULL because 1,463 rows (OUT019, OUT027) are blank.
---------------------------------------------------------------------------- */
IF OBJECT_ID('dbo.stg_blinkit_raw', 'U') IS NOT NULL
    DROP TABLE dbo.stg_blinkit_raw;
GO

CREATE TABLE dbo.stg_blinkit_raw (
    item_fat_content          VARCHAR(20)     NOT NULL,
    item_identifier           VARCHAR(10)     NOT NULL,
    item_type                 VARCHAR(50)     NOT NULL,
    outlet_establishment_year INT             NOT NULL,
    outlet_identifier         VARCHAR(10)     NOT NULL,
    outlet_location_type      VARCHAR(20)     NOT NULL,
    outlet_size               VARCHAR(20)     NOT NULL,
    outlet_type               VARCHAR(30)     NOT NULL,
    item_visibility           DECIMAL(12, 9)  NOT NULL,
    item_weight               DECIMAL(8, 3)   NULL,
    sales                     DECIMAL(10, 4)  NOT NULL,
    rating                    DECIMAL(3, 1)   NOT NULL
);
GO

/* ----------------------------------------------------------------------------
   2. Bulk Load Raw CSV (Non-destructive ingestion)
   Verified File Properties:
   - Line ending: Unix LF (0x0a), NOT Windows CRLF (\r\n).
   - Header row on line 1 -> FIRSTROW = 2.
   - KEEPNULLS ensures blank item_weight values (,,) stay NULL instead of 0.
---------------------------------------------------------------------------- */
TRUNCATE TABLE dbo.stg_blinkit_raw;

BULK INSERT dbo.stg_blinkit_raw
FROM '$(RepoRoot)\data\raw\BlinkIT Grocery Data.csv'
WITH (
    FORMAT          = 'CSV',
    FIRSTROW        = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR   = '0x0a',
    KEEPNULLS,
    TABLOCK
);
GO

/* ----------------------------------------------------------------------------
   3. Post-Load Control Checks
   Expected benchmarks verified against source CSV:
   - total_rows         = 8,523
   - null_item_weights  = 1,463
   - control_sum_sales  = 1,201,681.4928
---------------------------------------------------------------------------- */
SELECT
    COUNT(*)                                                    AS total_rows,
    SUM(CASE WHEN item_weight IS NULL THEN 1 ELSE 0 END)        AS null_item_weights,
    CAST(SUM(sales) AS DECIMAL(14, 4))                          AS control_sum_sales,
    CAST(AVG(sales) AS DECIMAL(10, 4))                          AS control_avg_sales,
    CAST(AVG(rating) AS DECIMAL(6, 4))                          AS control_avg_rating
FROM dbo.stg_blinkit_raw;

SELECT TOP (10) *
FROM dbo.stg_blinkit_raw;
GO

/* ----------------------------------------------------------------------------
   4. Clean Star-Schema Target Tables (Populated in 03_data_cleaning.sql)
   Architecture Decision:
   - Grain of fact table: 1 row per unique (item_identifier, outlet_identifier).
   - dim_outlet handles the multi-valued Outlet Size anomaly (OUT010, OUT017,
     OUT045 have Mixed sizes in raw data) via has_mixed_outlet_size flag while
     preserving raw_outlet_size on the fact table for exact reconciliation.
---------------------------------------------------------------------------- */
IF OBJECT_ID('dbo.fact_retail_listings', 'U') IS NOT NULL
    DROP TABLE dbo.fact_retail_listings;
IF OBJECT_ID('dbo.dim_item', 'U') IS NOT NULL
    DROP TABLE dbo.dim_item;
IF OBJECT_ID('dbo.dim_outlet', 'U') IS NOT NULL
    DROP TABLE dbo.dim_outlet;
GO

CREATE TABLE dbo.dim_item (
    item_identifier       VARCHAR(10)   NOT NULL PRIMARY KEY,
    item_super_category   VARCHAR(20)   NOT NULL,  -- Food, Drinks, Non-Consumable
    item_type             VARCHAR(50)   NOT NULL,
    item_fat_content_std  VARCHAR(20)   NOT NULL,  -- Low Fat / Regular (reconciled)
    item_fat_content_biz  VARCHAR(20)   NOT NULL,  -- Low Fat / Regular / Non-Edible
    reference_item_weight DECIMAL(8, 3) NULL
);

CREATE TABLE dbo.dim_outlet (
    outlet_identifier         VARCHAR(10) NOT NULL PRIMARY KEY,
    outlet_establishment_year INT         NOT NULL,
    outlet_location_type      VARCHAR(20) NOT NULL,
    outlet_type               VARCHAR(30) NOT NULL,
    canonical_outlet_size     VARCHAR(20) NOT NULL, -- Size or 'Mixed (Anomaly)'
    has_mixed_outlet_size     BIT         NOT NULL
);

CREATE TABLE dbo.fact_retail_listings (
    listing_id            INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    item_identifier       VARCHAR(10)       NOT NULL,
    outlet_identifier     VARCHAR(10)       NOT NULL,
    raw_outlet_size       VARCHAR(20)       NOT NULL, -- Preserved for exact slice reconciliation
    item_visibility_raw   DECIMAL(12, 9)    NOT NULL,
    item_visibility_clean DECIMAL(12, 9)    NULL,     -- NULL where raw visibility = 0
    is_zero_visibility    BIT               NOT NULL,
    item_weight_raw       DECIMAL(8, 3)     NULL,
    item_weight_imputed   DECIMAL(8, 3)     NULL,     -- Cross-SKU imputed weight where available
    is_weight_imputed     BIT               NOT NULL,
    sales                 DECIMAL(10, 4)    NOT NULL,
    rating                DECIMAL(3, 1)     NOT NULL,
    CONSTRAINT UQ_fact_item_outlet UNIQUE (item_identifier, outlet_identifier),
    CONSTRAINT FK_fact_item   FOREIGN KEY (item_identifier)   REFERENCES dbo.dim_item(item_identifier),
    CONSTRAINT FK_fact_outlet FOREIGN KEY (outlet_identifier) REFERENCES dbo.dim_outlet(outlet_identifier)
);
GO
