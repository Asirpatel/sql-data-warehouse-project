/*
===============================================================================
                        GOLD LAYER - BUSINESS DATA MODEL
===============================================================================

Script Purpose:
    This script creates views for the Gold layer of the data warehouse.
    The Gold layer represents the business-ready data model organized
    using a Star Schema.

    These views integrate, enrich, and transform data from the Silver
    layer into dimension and fact views for analytical reporting,
    business intelligence, and data analysis.

Views Created:
    1. GOLD.DIM_CUSTOMERS
    2. GOLD.DIM_PRODUCTS
    3. GOLD.FACT_SALES

Data Model:
    Star Schema

Dimension Views:
    - DIM_CUSTOMERS: Customer descriptive information.
    - DIM_PRODUCTS: Product descriptive information.

Fact View:
    - FACT_SALES: Sales transactions and measurable business metrics.

Usage:
    1. Ensure the Silver layer has been successfully loaded.
    2. Execute the Silver layer data quality checks.
    3. Execute this script to create the Gold layer views.
    4. Perform Gold layer data quality and integrity checks.
    5. Use the Gold layer for reporting and analytical purposes.

Database:
    PostgreSQL

===============================================================================
*/


-- =============================================================================
-- 01. CREATE GOLD SCHEMA
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS GOLD;



-- =============================================================================
-- 02. CREATE DIMENSION VIEW: GOLD.DIM_CUSTOMERS
-- =============================================================================
-- Purpose:
--     Integrate customer information from CRM and ERP systems into a
--     unified customer dimension.
--
-- Source Tables:
--     SILVER.CRM_CUST_INFO
--     SILVER.ERP_CUST_AZ12
--     SILVER.ERP_LOC_A101
--
-- Intended Granularity:
--     One record per customer.
--
-- Business Rules:
--     1. CRM is the master source for customer information.
--     2. CRM gender information takes priority over ERP gender.
--     3. ERP gender is used when CRM gender is unavailable.
--     4. Missing gender information is represented as 'N/A'.
-- =============================================================================

CREATE OR REPLACE VIEW GOLD.DIM_CUSTOMERS AS

SELECT
    -- Surrogate Key
    ROW_NUMBER() OVER (
        ORDER BY
            CI.CST_ID
    ) AS CUSTOMER_KEY,

    -- Customer Identification
    CI.CST_ID AS CUSTOMER_ID,
    CI.CST_KEY AS CUSTOMER_NUMBER,

    -- Customer Personal Information
    CI.CST_FIRSTNAME AS FIRST_NAME,
    CI.CST_LASTNAME AS LAST_NAME,
    LA.CNTRY AS COUNTRY,
    CI.CST_MARITAL_STATUS AS MARITAL_STATUS,

    -- Gender Standardization and Source Prioritization
    CASE
        WHEN CI.CST_GNDR != 'N/A' THEN CI.CST_GNDR
        ELSE COALESCE(CA.GEN, 'N/A')
    END AS GENDER,

    -- Additional Customer Attributes
    CA.BDATE AS BIRTHDATE,
    CI.CST_CREATE_DATE AS CREATE_DATE

FROM
    SILVER.CRM_CUST_INFO AS CI

LEFT JOIN
    SILVER.ERP_CUST_AZ12 AS CA
    ON CI.CST_KEY = CA.CID

LEFT JOIN
    SILVER.ERP_LOC_A101 AS LA
    ON CI.CST_KEY = LA.CID;



-- =============================================================================
-- 03. CREATE DIMENSION VIEW: GOLD.DIM_PRODUCTS
-- =============================================================================
-- Purpose:
--     Integrate product information with product category details to
--     create a unified product dimension for analytical reporting.
--
-- Source Tables:
--     SILVER.CRM_PRD_INFO
--     SILVER.ERP_PX_CAT_G1V2
--
-- Intended Granularity:
--     One record per current product.
--
-- Business Rules:
--     1. Include only current product records.
--     2. Exclude historical product records.
--     3. Enrich products with category and subcategory information.
--     4. Generate a surrogate key for each product record.
-- =============================================================================

CREATE OR REPLACE VIEW GOLD.DIM_PRODUCTS AS

SELECT
    -- Surrogate Key
    ROW_NUMBER() OVER (
        ORDER BY
            PN.PRD_START_DT,
            PN.PRD_KEY
    ) AS PRODUCT_KEY,

    -- Product Identification
    PN.PRD_ID AS PRODUCT_ID,
    PN.PRD_KEY AS PRODUCT_NUMBER,
    PN.PRD_NM AS PRODUCT_NAME,

    -- Product Classification
    PN.CAT_ID AS CATEGORY_ID,
    PC.CAT AS CATEGORY,
    PC.SUBCAT AS SUBCATEGORY,
    PC.MAINTENANCE,

    -- Product Attributes
    PN.PRD_COST AS COST,
    PN.PRD_LINE AS PRODUCT_LINE,
    PN.PRD_START_DT AS START_DATE

FROM
    SILVER.CRM_PRD_INFO AS PN

LEFT JOIN
    SILVER.ERP_PX_CAT_G1V2 AS PC
    ON PN.CAT_ID = PC.ID

-- Include Only Current Products and Exclude Historical Records
WHERE
    PN.PRD_END_DT IS NULL;



-- =============================================================================
-- 04. CREATE FACT VIEW: GOLD.FACT_SALES
-- =============================================================================
-- Purpose:
--     Create a centralized sales fact view containing transactional
--     information, dimensional relationship keys, and business measures.
--
-- Source Tables and Views:
--     SILVER.CRM_SALES_DETAILS
--     GOLD.DIM_PRODUCTS
--     GOLD.DIM_CUSTOMERS
--
-- Intended Granularity:
--     One record per sales order line.
--
-- Business Measures:
--     1. Sales Amount
--     2. Quantity
--     3. Price
--
-- Business Rules:
--     1. Connect sales transactions to the customer dimension.
--     2. Connect sales transactions to the product dimension.
--     3. Use dimensional surrogate keys for analytical relationships.
--     4. Retain all sales records, including unmatched transactions.
-- =============================================================================

CREATE OR REPLACE VIEW GOLD.FACT_SALES AS

SELECT
    -- Transaction Identification
    SD.SLS_ORD_NUM AS ORDER_NUMBER,

    -- Dimensional Relationship Keys
    PR.PRODUCT_KEY,
    CU.CUSTOMER_KEY,

    -- Transaction Dates
    SD.SLS_ORDER_DT AS ORDER_DATE,
    SD.SLS_SHIP_DT AS SHIP_DATE,
    SD.SLS_DUE_DT AS DUE_DATE,

    -- Business Measures
    SD.SLS_SALES AS SALES_AMOUNT,
    SD.SLS_QUANTITY AS QUANTITY,
    SD.SLS_PRICE AS PRICE

FROM
    SILVER.CRM_SALES_DETAILS AS SD

LEFT JOIN
    GOLD.DIM_PRODUCTS AS PR
    ON SD.SLS_PRD_KEY = PR.PRODUCT_NUMBER

LEFT JOIN
    GOLD.DIM_CUSTOMERS AS CU
    ON SD.SLS_CUST_ID = CU.CUSTOMER_ID;



-- =============================================================================
-- 05. GOLD LAYER - DATA EXPLORATION
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 05.01: Preview Customer Dimension
-- -----------------------------------------------------------------------------

SELECT
    *
FROM
    GOLD.DIM_CUSTOMERS;


-- -----------------------------------------------------------------------------
-- 05.02: Preview Product Dimension
-- -----------------------------------------------------------------------------

SELECT
    *
FROM
    GOLD.DIM_PRODUCTS;


-- -----------------------------------------------------------------------------
-- 05.03: Preview Sales Fact View
-- -----------------------------------------------------------------------------

SELECT
    *
FROM
    GOLD.FACT_SALES;



-- =============================================================================
-- 06. GOLD LAYER - DATA QUALITY AND INTEGRITY CHECKS
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Check 06.01: Dimensional Referential Integrity
--
-- Purpose:
--     Identify sales transactions that do not have a matching customer
--     or product in the corresponding dimension views.
--
-- Expectation: No Results
-- -----------------------------------------------------------------------------

SELECT
    F.*
FROM
    GOLD.FACT_SALES AS F

LEFT JOIN
    GOLD.DIM_CUSTOMERS AS C
    ON C.CUSTOMER_KEY = F.CUSTOMER_KEY

LEFT JOIN
    GOLD.DIM_PRODUCTS AS P
    ON P.PRODUCT_KEY = F.PRODUCT_KEY

WHERE
    P.PRODUCT_KEY IS NULL
    OR C.CUSTOMER_KEY IS NULL;



-- =============================================================================
--                       END OF GOLD LAYER SCRIPT
-- ============================================================================= 

