# Data Catalog | PostgreSQL Data Warehouse

## 1. Overview

This catalog documents the CRM and ERP data assets used in a PostgreSQL data warehouse built using the Bronze, Silver and Gold (Medallion) architecture. It supports data discovery, lineage, quality validation and analytical reporting.

**Platform:** PostgreSQL / pgAdmin  
**Model:** Star schema implemented using regular SQL views  
**Status:** Definitions developed; database execution and quality results not independently verified.

## 2. Architecture

```mermaid
flowchart LR
    A[CRM CSV files] --> B[Bronze]
    E[ERP CSV files] --> B
    B --> S[Silver: cleansed tables]
    S --> C[Gold: DIM_CUSTOMERS]
    S --> P[Gold: DIM_PRODUCTS]
    S --> F[Gold: FACT_SALES]
    C --> F
    P --> F
    F --> R[Analytics and reporting]
```

## 3. Asset inventory

| Source file | Bronze table | Silver table | Gold destination |
|---|---|---|---|
| `source_crm/CUST_INFO.CSV` | `bronze.crm_cust_info` | `silver.crm_cust_info` | `gold.dim_customers` |
| `source_crm/PRD_INFO.CSV` | `bronze.crm_prd_info` | `silver.crm_prd_info` | `gold.dim_products` |
| `source_crm/SALES_DETAILS.CSV` | `bronze.crm_sales_details` | `silver.crm_sales_details` | `gold.fact_sales` |
| `source_erp/CUST_AZ12.CSV` | `bronze.erp_cust_az12` | `silver.erp_cust_az12` | `gold.dim_customers` |
| `source_erp/LOC_A101.CSV` | `bronze.erp_loc_a101` | `silver.erp_loc_a101` | `gold.dim_customers` |
| `source_erp/PX_CAT_G1V2.CSV` | `bronze.erp_px_cat_g1v2` | `silver.erp_px_cat_g1v2` | `gold.dim_products` |

## 4. Bronze layer

Raw source-aligned tables loaded from CSV files by `bronze.load_bronze()`. The load uses a full refresh (TRUNCATE and COPY). Source values are retained for downstream cleansing. The exact Bronze DDL was not supplied in full; column names below reflect the known transformation inputs, and physical types should be verified in PostgreSQL rather than inferred.

| Table | Known source columns | Description |
|---|---|---|
| `crm_cust_info` | cst_id, cst_key, cst_firstname, cst_lastname, cst_marital_status, cst_gndr, cst_create_date | Customer master records |
| `crm_prd_info` | prd_id, prd_key, prd_nm, prd_cost, prd_line, prd_start_dt, prd_end_dt | Product records and validity history |
| `crm_sales_details` | sls_ord_num, sls_prd_key, sls_cust_id, sls_order_dt, sls_ship_dt, sls_due_dt, sls_sales, sls_quantity, sls_price | Sales order lines; dates supplied as numeric YYYYMMDD |
| `erp_cust_az12` | cid, bdate, gen | Customer demographics |
| `erp_loc_a101` | cid, cntry | Customer geography |
| `erp_px_cat_g1v2` | id, cat, subcat, maintenance | Product classification |

## 5. Silver layer data dictionary

The Silver layer contains cleansed and standardized data. Types below follow the previously developed Silver DDL; verify against the deployed database. All six tables include `dwh_create_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP`, recording the load transaction timestamp. No physical primary or foreign key constraints are assumed.

### `silver.crm_cust_info`

| Column | Data type | Business definition | Transformation |
|---|---|---|---|
| `cst_id` | INTEGER | Customer identifier | Exclude NULL IDs; retain latest record per ID |
| `cst_key` | VARCHAR(50) | Customer business number | Retain source value |
| `cst_firstname` | VARCHAR(50) | First name | TRIM |
| `cst_lastname` | VARCHAR(50) | Last name | TRIM |
| `cst_marital_status` | VARCHAR(50) | Marital status | S → SINGLE; M → MARRIED; otherwise N/A |
| `cst_gndr` | VARCHAR(50) | Gender | F → FEMALE; M → MALE; otherwise N/A |
| `cst_create_date` | DATE | Customer creation date | Retain source date |

### `silver.crm_prd_info`

| Column | Data type | Business definition | Transformation |
|---|---|---|---|
| `prd_id` | INTEGER | Product record identifier | Retain source value |
| `cat_id` | VARCHAR(50) | Category identifier | First five characters of prd_key; replace hyphen with underscore |
| `prd_key` | VARCHAR(50) | Product business number | Substring from position 7 |
| `prd_nm` | VARCHAR(50) | Product name | TRIM |
| `prd_cost` | INTEGER | Product cost | COALESCE to zero |
| `prd_line` | VARCHAR(50) | Product line | Normalize source code using CASE; verify business mapping |
| `prd_start_dt` | DATE | Validity start date | Cast to DATE |
| `prd_end_dt` | DATE | Validity end date | Next start date per original product key minus one day; NULL for last record |

### `silver.crm_sales_details`

| Column | Data type | Business definition | Transformation |
|---|---|---|---|
| `sls_ord_num` | VARCHAR(50) | Order number | Retain source value |
| `sls_prd_key` | VARCHAR(50) | Product business number | Retain source value |
| `sls_cust_id` | INTEGER | Customer identifier | Retain source value |
| `sls_order_dt` | DATE | Order date | Convert YYYYMMDD; invalid length or nonpositive values become NULL |
| `sls_ship_dt` | DATE | Shipping date | Same date conversion |
| `sls_due_dt` | DATE | Due date | Same date conversion |
| `sls_sales` | INTEGER | Sales amount | Recalculate invalid or inconsistent sales using quantity × ABS(price) |
| `sls_quantity` | INTEGER | Units sold | Retain source quantity |
| `sls_price` | INTEGER | Unit selling price | If missing or nonpositive, source sales / NULLIF(quantity, 0) |

### `silver.erp_cust_az12`

| Column | Data type | Business definition | Transformation |
|---|---|---|---|
| `cid` | VARCHAR(50) | Customer business number | Remove leading NAS prefix |
| `bdate` | DATE | Birth date | Future dates become NULL |
| `gen` | VARCHAR(50) | Gender | Normalize F/FEMALE and M/MALE; otherwise N/A |

### `silver.erp_loc_a101`

| Column | Data type | Business definition | Transformation |
|---|---|---|---|
| `cid` | VARCHAR(50) | Customer business number | Remove hyphens |
| `cntry` | VARCHAR(50) | Country | DE → Germany; US/USA → United States; missing/blank → N/A; trim others |

### `silver.erp_px_cat_g1v2`

| Column | Data type | Business definition | Transformation |
|---|---|---|---|
| `id` | VARCHAR(50) | Category identifier | Direct load |
| `cat` | VARCHAR(50) | Category name | Direct load |
| `subcat` | VARCHAR(50) | Subcategory name | Direct load |
| `maintenance` | VARCHAR(50) | Maintenance classification | Direct load |

## 6. Gold layer data dictionary

### `gold.dim_customers`

**Purpose:** Unified customer profile.  
**Intended grain:** One row per customer.  
**Logical key:** `customer_key`; business identifier: `customer_id`.  
**Sources:** `silver.crm_cust_info` (CI), `silver.erp_cust_az12` (CA), `silver.erp_loc_a101` (LA). Both ERP sources are left joined using CI.cst_key = CID.

| Column | Data type | Definition | Source / derivation |
|---|---|---|---|
| `customer_key` | BIGINT | Generated customer surrogate key | ROW_NUMBER() ordered by CI.cst_id |
| `customer_id` | INTEGER | CRM customer identifier | CI.cst_id |
| `customer_number` | VARCHAR(50) | Customer business number | CI.cst_key |
| `first_name` | VARCHAR(50) | Customer first name | CI.cst_firstname |
| `last_name` | VARCHAR(50) | Customer last name | CI.cst_lastname |
| `country` | VARCHAR(50) | Customer country | LA.cntry |
| `marital_status` | VARCHAR(50) | Customer marital status | CI.cst_marital_status |
| `gender` | VARCHAR | Standardized gender | CRM preferred unless N/A or NULL; fallback CA.gen then N/A |
| `birthdate` | DATE | Customer birth date | CA.bdate |
| `create_date` | DATE | Customer creation date | CI.cst_create_date |

### `gold.dim_products`

**Purpose:** Current product attributes and classification.  
**Intended grain:** One row per current product.  
**Logical key:** `product_key`; business join key: `product_number`.  
**Sources:** `silver.crm_prd_info` (PN), left joined to `silver.erp_px_cat_g1v2` (PC) on PN.cat_id = PC.id. Only records with PN.prd_end_dt IS NULL are included.

| Column | Data type | Definition | Source / derivation |
|---|---|---|---|
| `product_key` | BIGINT | Generated product surrogate key | ROW_NUMBER() ordered by PN.prd_start_dt, PN.prd_key |
| `product_id` | INTEGER | Product record identifier | PN.prd_id |
| `product_number` | VARCHAR(50) | Product business number | PN.prd_key |
| `product_name` | VARCHAR(50) | Product name | PN.prd_nm |
| `category_id` | VARCHAR(50) | Category identifier | PN.cat_id |
| `category` | VARCHAR(50) | Product category | PC.cat |
| `subcategory` | VARCHAR(50) | Product subcategory | PC.subcat |
| `maintenance` | VARCHAR(50) | Maintenance classification | PC.maintenance |
| `cost` | INTEGER | Product cost | PN.prd_cost |
| `product_line` | VARCHAR(50) | Product line | PN.prd_line |
| `start_date` | DATE | Current product validity start | PN.prd_start_dt |

### `gold.fact_sales`

**Purpose:** Sales transactions and measures for business analysis.  
**Intended grain:** One row per sales order line; order number alone is not necessarily unique.  
**Sources:** `silver.crm_sales_details` (SD), `gold.dim_products` (PR), `gold.dim_customers` (CU). Both dimension joins are LEFT JOINs.

| Column | Data type | Definition | Source / derivation |
|---|---|---|---|
| `order_number` | VARCHAR(50) | Order identifier | SD.sls_ord_num |
| `product_key` | BIGINT | Logical product foreign key | PR.product_key via SD.sls_prd_key = PR.product_number |
| `customer_key` | BIGINT | Logical customer foreign key | CU.customer_key via SD.sls_cust_id = CU.customer_id |
| `order_date` | DATE | Order date | SD.sls_order_dt |
| `ship_date` | DATE | Shipping date | SD.sls_ship_dt |
| `due_date` | DATE | Due date | SD.sls_due_dt |
| `sales_amount` | INTEGER | Sales revenue for order line | SD.sls_sales |
| `quantity` | INTEGER | Units sold | SD.sls_quantity |
| `price` | INTEGER | Unit selling price | SD.sls_price |

## 7. Logical relationships

```mermaid
erDiagram
    DIM_CUSTOMERS ||--o{ FACT_SALES : customer_key
    DIM_PRODUCTS ||--o{ FACT_SALES : product_key
    DIM_CUSTOMERS {
        bigint customer_key PK
        int customer_id
        varchar customer_number
        varchar country
        varchar gender
    }
    DIM_PRODUCTS {
        bigint product_key PK
        varchar product_number
        varchar category
        int cost
    }
    FACT_SALES {
        varchar order_number
        bigint customer_key FK
        bigint product_key FK
        date order_date
        int sales_amount
        int quantity
        int price
    }
```

The diagram represents intended cardinalities for matched records, not enforced constraints. Unmatched facts can have NULL keys. Validate uniqueness and row counts before reporting.

## 8. Data quality rules

| Asset | Existing checks | Expected outcome |
|---|---|---|
| CRM_CUST_INFO | 5: ID uniqueness, name whitespace, marital status, gender, future creation dates | No invalid records; approved categories |
| CRM_PRD_INFO | 6: ID uniqueness, cost validity, name whitespace, product line, date order, duplicate validity starts | No violations; approved product lines |
| CRM_SALES_DETAILS | 4: date range, missing dates, date order, sales arithmetic and positivity | Review missing dates; no other violations |
| ERP_CUST_AZ12 | 5: CID uniqueness, birth date range, NAS prefix, gender profile, invalid gender | Review birth dates; standardized IDs and gender |
| ERP_LOC_A101 | 6: CID uniqueness, hyphens, missing countries, whitespace, country profile, untransformed codes | Standardized country names and IDs |
| ERP_PX_CAT_G1V2 | 5: ID uniqueness, whitespace, category, subcategory, maintenance profiles | No invalid IDs or whitespace; review profiles |
| FACT_SALES | Dimension matching | No unmatched customer or product keys, subject to business policy |

**31 Silver checks** are defined in `tests/quality_checks_silver.sql` (recommended path). Actual pass/fail results are not recorded here.

Recommended additional Gold checks:

```sql
-- Duplicate customer business IDs
SELECT customer_id, COUNT(*) FROM gold.dim_customers
GROUP BY customer_id HAVING COUNT(*) > 1 OR customer_id IS NULL;

-- Duplicate current product numbers
SELECT product_number, COUNT(*) FROM gold.dim_products
GROUP BY product_number HAVING COUNT(*) > 1 OR product_number IS NULL;

-- Unmatched dimensional keys
SELECT * FROM gold.fact_sales
WHERE customer_key IS NULL OR product_key IS NULL;

-- Reconcile source and fact row counts and sales totals
SELECT 'silver' AS layer, COUNT(*) AS row_count, SUM(sls_sales) AS total_sales
FROM silver.crm_sales_details
UNION ALL
SELECT 'gold', COUNT(*), SUM(sales_amount) FROM gold.fact_sales;
```

## 9. Business glossary and measures

| Term / KPI | Definition | SQL expression |
|---|---|---|
| Total sales | Sum of order-line sales amounts | `SUM(sales_amount)` |
| Units sold | Total quantity sold | `SUM(quantity)` |
| Total orders | Distinct order numbers | `COUNT(DISTINCT order_number)` |
| Average order value | Revenue per distinct order | `SUM(sales_amount)::numeric / NULLIF(COUNT(DISTINCT order_number),0)` |
| Weighted average selling price | Revenue per unit | `SUM(sales_amount)::numeric / NULLIF(SUM(quantity),0)` |
| Active purchasing customers | Distinct matched customers in fact data | `COUNT(DISTINCT customer_key)` |
| Surrogate key | Generated technical identifier | `ROW_NUMBER()` |
| Business key | Source identifier used for matching | Customer ID / product number |
| Grain | Meaning of a single row | Customer, current product or order line |

Currency and cost units have not been confirmed. Do not assume a currency or sum unit prices. Current product cost should not be treated as historical transaction cost.

## 10. Operational metadata and limitations

- Bronze and Silver use full-refresh loading procedures; Gold views read underlying data at query time.
- Refresh schedule, data owner, row counts, database version and dataset license are not confirmed.
- Customer names, gender and birth dates are personal attributes; avoid publishing real identifiable records and restrict access where appropriate.
- `ROW_NUMBER()` keys can change when source records change; they are not persistent production surrogate keys.
- Current-only product modeling does not preserve historical product attributes in sales reporting.
- Duplicate source join keys may multiply records. Validate cardinality and totals.
- Sales date conversion based on length and positivity alone does not guarantee calendar validity. Integer division and independent sales/price corrections can leave inconsistent measures.
- Product line mappings and zero-cost substitution require business confirmation. Date thresholds (1900–2050 for sales; 1924 for birth dates) are project rules, not universal standards.

## 11. Verify physical metadata

Run this query in PostgreSQL to confirm actual deployed column types, lengths, nullability and defaults, including Bronze definitions not fully available in the project discussion.

```sql
SELECT table_schema, table_name, ordinal_position, column_name,
       data_type, character_maximum_length, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema IN ('bronze', 'silver', 'gold')
ORDER BY table_schema, table_name, ordinal_position;
```

## 12. Related documentation

- [Project README](../README.md)
- Recommended location: `docs/data_catalog.md`
- Recommended scripts: `scripts/bronze/`, `scripts/silver/`, `scripts/gold/`, `tests/`.

Update this catalog whenever source definitions, transformations, quality rules or Gold views change.
