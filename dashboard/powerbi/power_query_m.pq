// ============================================================================
// RetailPulse Power Query (M) Scripts — Portable CSV Fallback Option
// Note: RetailPulse.pbix connects directly to SQL Server (RetailPulseDB).
//       Use these M queries if you want a CSV-backed model without SQL Server.
// Prerequisite: Create Text Parameter 'pRepoRoot' in Power Query Editor
// Example pRepoRoot: "C:\path\to\RetailPulse"
// ============================================================================

// --- Query 1: Fact_Retail_Listings (reads data/processed/retail_cleaned.csv) ---
let
    Source = Csv.Document(
        File.Contents(pRepoRoot & "\data\processed\retail_cleaned.csv"),
        [Delimiter=",", Columns=22, Encoding=65001, QuoteStyle=QuoteStyle.Csv]
    ),
    PromotedHeaders = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    ChangedTypes = Table.TransformColumnTypes(PromotedHeaders, {
        {"item_fat_content", type text},
        {"item_identifier", type text},
        {"item_type", type text},
        {"outlet_establishment_year", Int64.Type},
        {"outlet_identifier", type text},
        {"outlet_location_type", type text},
        {"outlet_size", type text},
        {"outlet_type", type text},
        {"item_visibility", type number},
        {"item_weight", type number},
        {"sales", type number},
        {"rating", type number},              // CRITICAL FIX: Decimal Number, NOT Int64.Type
        {"item_fat_content_std", type text},
        {"item_prefix", type text},
        {"item_super_category", type text},
        {"item_fat_content_biz", type text},
        {"is_weight_imputed", Int64.Type},
        {"item_weight_imputed", type number},
        {"is_zero_visibility", Int64.Type},
        {"item_visibility_clean", type number},
        {"has_mixed_outlet_size", Int64.Type},
        {"canonical_outlet_size", type text}
    }),
    RenamedOutletSize = Table.RenameColumns(ChangedTypes, {{"outlet_size", "raw_outlet_size"}})
in
    RenamedOutletSize


// --- Query 2: Dim_Item (Reference Fact_Retail_Listings) ---
let
    Source = Fact_Retail_Listings,
    SelectedCols = Table.SelectColumns(Source, {
        "item_identifier",
        "item_super_category",
        "item_type",
        "item_fat_content_std",
        "item_fat_content_biz"
    }),
    DistinctItems = Table.Distinct(SelectedCols, {"item_identifier"})
in
    DistinctItems


// --- Query 3: Dim_Outlet (Reference Fact_Retail_Listings) ---
let
    Source = Fact_Retail_Listings,
    SelectedCols = Table.SelectColumns(Source, {
        "outlet_identifier",
        "outlet_establishment_year",
        "outlet_location_type",
        "outlet_type",
        "canonical_outlet_size",
        "has_mixed_outlet_size"
    }),
    DistinctOutlets = Table.Distinct(SelectedCols, {"outlet_identifier"})
in
    DistinctOutlets
