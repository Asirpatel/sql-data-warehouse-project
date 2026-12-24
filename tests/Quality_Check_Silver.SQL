/*
===============================================================================
                        SILVER LAYER - QUALITY CHECKS
===============================================================================

Script Purpose:
    This script performs data quality checks on the Silver layer to ensure
    data accuracy, consistency, completeness, validity, and standardization
    before integrating the data into the Gold layer.

Quality Checks Performed:
    1. NULL and duplicate value detection
    2. Unwanted whitespace detection
    3. Data standardization and consistency
    4. Date validity and chronological consistency
    5. Numerical accuracy and business rule validation
    6. Missing and invalid value detection

Tables Validated:
    1. SILVER.CRM_CUST_INFO
    2. SILVER.CRM_PRD_INFO
    3. SILVER.CRM_SALES_DETAILS
    4. SILVER.ERP_CUST_AZ12
    5. SILVER.ERP_LOC_A101
    6. SILVER.ERP_PX_CAT_G1V2

Usage:
    Execute this script after successfully loading the Silver layer.
    Investigate any unexpected results before proceeding to the Gold layer.

Database:
    PostgreSQL

===============================================================================
*/


-- =============================================================================
-- 01. QUALITY CHECKS: SILVER.CRM_CUST_INFO
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Check 01.01: NULL or Duplicate Customer IDs
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    CST_ID,
    COUNT(*) AS RECORD_COUNT
FROM
    SILVER.CRM_CUST_INFO
GROUP BY
    CST_ID
HAVING
    COUNT(*) > 1
    OR CST_ID IS NULL;


-- -----------------------------------------------------------------------------
-- Check 01.02: Unwanted Spaces in Customer Names
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    CST_FIRSTNAME,
    CST_LASTNAME
FROM
    SILVER.CRM_CUST_INFO
WHERE
    CST_FIRSTNAME != TRIM(CST_FIRSTNAME)
    OR CST_LASTNAME != TRIM(CST_LASTNAME);


-- -----------------------------------------------------------------------------
-- Check 01.03: Marital Status Standardization and Consistency
-- Expected Values: SINGLE, MARRIED, N/A
-- -----------------------------------------------------------------------------

SELECT DISTINCT
    CST_MARITAL_STATUS
FROM
    SILVER.CRM_CUST_INFO
ORDER BY
    CST_MARITAL_STATUS;


-- -----------------------------------------------------------------------------
-- Check 01.04: Gender Standardization and Consistency
-- Expected Values: MALE, FEMALE, N/A
-- -----------------------------------------------------------------------------

SELECT DISTINCT
    CST_GNDR
FROM
    SILVER.CRM_CUST_INFO
ORDER BY
    CST_GNDR;


-- -----------------------------------------------------------------------------
-- Check 01.05: Invalid Future Customer Creation Dates
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    *
FROM
    SILVER.CRM_CUST_INFO
WHERE
    CST_CREATE_DATE > CURRENT_DATE;



-- =============================================================================
-- 02. QUALITY CHECKS: SILVER.CRM_PRD_INFO
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Check 02.01: NULL or Duplicate Product IDs
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    PRD_ID,
    COUNT(*) AS RECORD_COUNT
FROM
    SILVER.CRM_PRD_INFO
GROUP BY
    PRD_ID
HAVING
    COUNT(*) > 1
    OR PRD_ID IS NULL;


-- -----------------------------------------------------------------------------
-- Check 02.02: NULL or Negative Product Costs
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    PRD_ID,
    PRD_COST
FROM
    SILVER.CRM_PRD_INFO
WHERE
    PRD_COST < 0
    OR PRD_COST IS NULL;


-- -----------------------------------------------------------------------------
-- Check 02.03: Unwanted Spaces in Product Names
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    PRD_NM
FROM
    SILVER.CRM_PRD_INFO
WHERE
    PRD_NM != TRIM(PRD_NM);


-- -----------------------------------------------------------------------------
-- Check 02.04: Product Line Standardization and Consistency
-- Expectation: Review Against Defined Product Line Mappings
-- -----------------------------------------------------------------------------

SELECT DISTINCT
    PRD_LINE
FROM
    SILVER.CRM_PRD_INFO
ORDER BY
    PRD_LINE;


-- -----------------------------------------------------------------------------
-- Check 02.05: Invalid Product Date Sequences
-- Business Rule: Product End Date >= Product Start Date
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    *
FROM
    SILVER.CRM_PRD_INFO
WHERE
    PRD_END_DT < PRD_START_DT;


-- -----------------------------------------------------------------------------
-- Check 02.06: Duplicate Product Validity Start Dates
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    PRD_KEY,
    PRD_START_DT,
    COUNT(*) AS RECORD_COUNT
FROM
    SILVER.CRM_PRD_INFO
GROUP BY
    PRD_KEY,
    PRD_START_DT
HAVING
    COUNT(*) > 1;



-- =============================================================================
-- 03. QUALITY CHECKS: SILVER.CRM_SALES_DETAILS
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Check 03.01: Out-of-Range Sales Dates
-- Valid Date Range: 1900-01-01 to 2050-01-01
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    *
FROM
    SILVER.CRM_SALES_DETAILS
WHERE
    SLS_ORDER_DT NOT BETWEEN DATE '1900-01-01' AND DATE '2050-01-01'
    OR SLS_SHIP_DT NOT BETWEEN DATE '1900-01-01' AND DATE '2050-01-01'
    OR SLS_DUE_DT NOT BETWEEN DATE '1900-01-01' AND DATE '2050-01-01';


-- -----------------------------------------------------------------------------
-- Check 03.02: Missing Sales Dates
-- Expectation: Review Results According to Business Requirements
-- -----------------------------------------------------------------------------

SELECT
    *
FROM
    SILVER.CRM_SALES_DETAILS
WHERE
    SLS_ORDER_DT IS NULL
    OR SLS_SHIP_DT IS NULL
    OR SLS_DUE_DT IS NULL;


-- -----------------------------------------------------------------------------
-- Check 03.03: Invalid Sales Date Sequences
-- Business Rules:
--     Order Date <= Shipping Date
--     Order Date <= Due Date
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    *
FROM
    SILVER.CRM_SALES_DETAILS
WHERE
    SLS_ORDER_DT > SLS_SHIP_DT
    OR SLS_ORDER_DT > SLS_DUE_DT;


-- -----------------------------------------------------------------------------
-- Check 03.04: Sales, Quantity, and Price Consistency
-- Business Rules:
--     Sales = Quantity * Price
--     Sales, Quantity, and Price must not be NULL, negative, or zero.
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    SLS_ORD_NUM,
    SLS_PRD_KEY,
    SLS_SALES,
    SLS_QUANTITY,
    SLS_PRICE,
    SLS_QUANTITY * SLS_PRICE AS EXPECTED_SALES
FROM
    SILVER.CRM_SALES_DETAILS
WHERE
    SLS_SALES != SLS_QUANTITY * SLS_PRICE
    OR SLS_SALES IS NULL
    OR SLS_QUANTITY IS NULL
    OR SLS_PRICE IS NULL
    OR SLS_SALES <= 0
    OR SLS_QUANTITY <= 0
    OR SLS_PRICE <= 0
ORDER BY
    SLS_SALES,
    SLS_QUANTITY,
    SLS_PRICE;



-- =============================================================================
-- 04. QUALITY CHECKS: SILVER.ERP_CUST_AZ12
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Check 04.01: NULL, Empty, or Duplicate Customer IDs
-- Expectation: No Results, if Customer ID Must Be Unique
-- -----------------------------------------------------------------------------

SELECT
    CID,
    COUNT(*) AS RECORD_COUNT
FROM
    SILVER.ERP_CUST_AZ12
GROUP BY
    CID
HAVING
    COUNT(*) > 1
    OR CID IS NULL
    OR TRIM(CID) = '';


-- -----------------------------------------------------------------------------
-- Check 04.02: Out-of-Range Customer Birth Dates
-- Valid Date Range: 1924-01-01 to Current Date
-- Expectation: Review Any Out-of-Range Records
-- -----------------------------------------------------------------------------

SELECT
    CID,
    BDATE
FROM
    SILVER.ERP_CUST_AZ12
WHERE
    BDATE < DATE '1924-01-01'
    OR BDATE > CURRENT_DATE;


-- -----------------------------------------------------------------------------
-- Check 04.03: Unwanted Customer ID Prefixes
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    CID
FROM
    SILVER.ERP_CUST_AZ12
WHERE
    CID LIKE 'NAS%';


-- -----------------------------------------------------------------------------
-- Check 04.04: Gender Standardization and Consistency
-- Expected Values: MALE, FEMALE, N/A
-- -----------------------------------------------------------------------------

SELECT DISTINCT
    GEN
FROM
    SILVER.ERP_CUST_AZ12
ORDER BY
    GEN;


-- -----------------------------------------------------------------------------
-- Check 04.05: Invalid or Missing Gender Values
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    *
FROM
    SILVER.ERP_CUST_AZ12
WHERE
    GEN NOT IN ('MALE', 'FEMALE', 'N/A')
    OR GEN IS NULL;



-- =============================================================================
-- 05. QUALITY CHECKS: SILVER.ERP_LOC_A101
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Check 05.01: NULL, Empty, or Duplicate Customer IDs
-- Expectation: No Results, if Customer ID Must Be Unique
-- -----------------------------------------------------------------------------

SELECT
    CID,
    COUNT(*) AS RECORD_COUNT
FROM
    SILVER.ERP_LOC_A101
GROUP BY
    CID
HAVING
    COUNT(*) > 1
    OR CID IS NULL
    OR TRIM(CID) = '';


-- -----------------------------------------------------------------------------
-- Check 05.02: Unwanted Hyphens in Customer IDs
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    CID
FROM
    SILVER.ERP_LOC_A101
WHERE
    CID LIKE '%-%';


-- -----------------------------------------------------------------------------
-- Check 05.03: NULL or Empty Country Values
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    *
FROM
    SILVER.ERP_LOC_A101
WHERE
    CNTRY IS NULL
    OR TRIM(CNTRY) = '';


-- -----------------------------------------------------------------------------
-- Check 05.04: Unwanted Spaces in Country Names
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    CNTRY
FROM
    SILVER.ERP_LOC_A101
WHERE
    CNTRY != TRIM(CNTRY);


-- -----------------------------------------------------------------------------
-- Check 05.05: Country Standardization and Consistency
-- Expectation: Review Standardized Country Names
-- -----------------------------------------------------------------------------

SELECT DISTINCT
    CNTRY
FROM
    SILVER.ERP_LOC_A101
ORDER BY
    CNTRY;


-- -----------------------------------------------------------------------------
-- Check 05.06: Untransformed Country Codes
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    *
FROM
    SILVER.ERP_LOC_A101
WHERE
    UPPER(TRIM(CNTRY)) IN ('DE', 'US', 'USA');



-- =============================================================================
-- 06. QUALITY CHECKS: SILVER.ERP_PX_CAT_G1V2
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Check 06.01: NULL, Empty, or Duplicate Category IDs
-- Expectation: No Results, if Category ID Must Be Unique
-- -----------------------------------------------------------------------------

SELECT
    ID,
    COUNT(*) AS RECORD_COUNT
FROM
    SILVER.ERP_PX_CAT_G1V2
GROUP BY
    ID
HAVING
    COUNT(*) > 1
    OR ID IS NULL
    OR TRIM(ID) = '';


-- -----------------------------------------------------------------------------
-- Check 06.02: Unwanted Spaces in Category Attributes
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    *
FROM
    SILVER.ERP_PX_CAT_G1V2
WHERE
    ID != TRIM(ID)
    OR CAT != TRIM(CAT)
    OR SUBCAT != TRIM(SUBCAT)
    OR MAINTENANCE != TRIM(MAINTENANCE);


-- -----------------------------------------------------------------------------
-- Check 06.03: Category Standardization and Consistency
-- Expectation: Review Standardized Category Values
-- -----------------------------------------------------------------------------

SELECT DISTINCT
    CAT
FROM
    SILVER.ERP_PX_CAT_G1V2
ORDER BY
    CAT;


-- -----------------------------------------------------------------------------
-- Check 06.04: Subcategory Standardization and Consistency
-- Expectation: Review Standardized Subcategory Values
-- -----------------------------------------------------------------------------

SELECT DISTINCT
    SUBCAT
FROM
    SILVER.ERP_PX_CAT_G1V2
ORDER BY
    SUBCAT;


-- -----------------------------------------------------------------------------
-- Check 06.05: Maintenance Standardization and Consistency
-- Expectation: Review Standardized Maintenance Values
-- -----------------------------------------------------------------------------

SELECT DISTINCT
    MAINTENANCE
FROM
    SILVER.ERP_PX_CAT_G1V2
ORDER BY
    MAINTENANCE;



-- =============================================================================
--                     END OF SILVER LAYER QUALITY CHECKS
-- =============================================================================

