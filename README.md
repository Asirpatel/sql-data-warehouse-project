SQL Data Warehouse Project | PostgreSQL
   
Project Overview
This project demonstrates the development of a relational data warehouse using PostgreSQL, from raw source data ingestion to the preparation of business-ready analytical datasets. It integrates sales, customer, product and category information from CRM and ERP source systems using a structured ETL (Extract, Transform, Load) pipeline.

The project follows the Medallion Architecture, organizing data into Bronze, Silver and Gold layers to improve data quality, consistency, maintainability and analytical usability.
Table of Contents
- Project Objectives
- Data Architecture
- Data Sources
- ETL Pipeline
- Data Quality and Validation
- Gold Layer and Business Analytics
- Tools and Technologies
- Repository Structure
- Getting Started
- Project Status
- Skills Demonstrated
- Future Enhancements
- Acknowledgements and License
- Author
Project Objectives
- Build a centralized data warehouse integrating CRM and ERP data.
- Ingest raw CSV files into PostgreSQL using a repeatable full-load process.
- Cleanse, standardize and transform source records using SQL.
- Implement reusable stored procedures with execution logging, batch timing and exception handling.
- Validate data quality and relationships before analytical integration.
- Design a dimensional model to support sales reporting and business analysis.
Data Architecture
```mermaid
flowchart LR
    CRM[CRM CSV Files] --> B[Bronze Layer]
    ERP[ERP CSV Files] --> B
    B -->|Cleanse and Transform| S[Silver Layer]
    S -->|Validate and Integrate| G[Gold Layer - Planned]
    G --> A[Reporting and Analytics - Planned]
    classDef bronze fill:#a65e32,color:#fff,stroke:#784321
    classDef silver fill:#d5dbe2,color:#222,stroke:#89939e
    classDef gold fill:#e7c45c,color:#222,stroke:#ad8b27
    class B bronze
    class S silver
    class G gold
```
Layer	Purpose	Processing
Bronze	Raw data ingestion	Load CSV data into source-aligned tables
Silver	Cleansed and standardized data	Deduplication, normalization, data type conversion and business rules
Gold	Business-ready analytical data (planned)	Integration, dimension and fact modeling, analytical views
Data Sources
The project uses six CSV datasets from two source systems.
Source	CSV file	Warehouse table name	Description
CRM	cust_info.csv	crm_cust_info	Customer identifiers, names, demographics and creation dates
CRM	prd_info.csv	crm_prd_info	Product identifiers, names, costs, product lines and validity dates
CRM	sales_details.csv	crm_sales_details	Order details, customer and product references, dates, sales, quantities and prices
ERP	cust_az12.csv	erp_cust_az12	Additional customer demographics and birth dates
ERP	loc_a101.csv	erp_loc_a101	Customer geographic information
ERP	px_cat_g1v2.csv	erp_px_cat_g1v2	Product categories, subcategories and maintenance attributes
ETL Pipeline
1. Bronze Layer — Extraction and Loading
The Bronze layer preserves source data in six relational tables. The bronze.load_bronze() stored procedure is designed to truncate existing Bronze tables and reload data from CSV files using PostgreSQL COPY.

Key features:
- Source-aligned table structures.
- Full refresh using TRUNCATE TABLE and COPY.
- Execution messages using RAISE NOTICE.
- Individual table and batch execution timing using CLOCK_TIMESTAMP().
- Centralized exception handling.
2. Silver Layer — Data Cleansing and Transformation
The Silver layer applies transformations to the Bronze data using INSERT INTO ... SELECT statements. The six loading operations are combined into silver.load_silver().
Table	Transformation rules
crm_cust_info	Exclude missing customer IDs; retain latest record per customer using ROW_NUMBER(); trim names; standardize gender and marital status.
crm_prd_info	Extract category IDs and product keys; trim product names; replace missing costs with zero; map product line codes; derive historical end dates using LEAD().
crm_sales_details	Convert numeric date fields to dates; handle zero and incorrectly sized dates; attempt to correct sales and unit prices; protect against division by zero using NULLIF().
erp_cust_az12	Remove the NAS customer ID prefix; replace future birth dates with NULL; standardize gender.
erp_loc_a101	Remove hyphens from customer IDs; normalize country codes; trim country names; replace missing country values with N/A.
erp_px_cat_g1v2	Directly load category attributes, subject to data quality validation.
The procedure uses a full-refresh loading strategy. PostgreSQL transactional exception handling allows changes within the protected block to be rolled back if a load fails. Batch timing and centralized error handling are drafted; individual Silver table timing, row counts and failed-table tracking are remaining monitoring improvements.
3. Gold Layer — Analytical Modeling (Planned)
The Gold layer will integrate validated Silver tables into business-oriented dimensions and facts. The proposed design uses a star schema to simplify reporting and analytical queries.
Data Quality and Validation
The Silver-layer quality-check script contains 31 SQL checks across all six tables. These include both exception-detection queries and distinct-value inspection queries.
Table	Checks
CRM Customer Information	5
CRM Product Information	6
CRM Sales Details	4
ERP Customer Information	5
ERP Customer Location	6
ERP Product Categories	5
Total	31
Validation covers uniqueness, completeness, unwanted whitespace, standardized values, date ranges, chronological consistency and numerical business rules.

Example: identify sales records that violate the sales calculation rule.
SELECT
    sls_ord_num,
    sls_prd_key,
    sls_sales,
    sls_quantity,
    sls_price,
    sls_quantity * sls_price AS expected_sales
FROM silver.crm_sales_details
WHERE sls_sales != sls_quantity * sls_price
   OR sls_sales IS NULL
   OR sls_quantity IS NULL
   OR sls_price IS NULL
   OR sls_sales <= 0
   OR sls_quantity <= 0
   OR sls_price <= 0;
Expected result: no records, assuming all transactions must have positive sales, quantities and prices. Distinct-value inspection queries require manual review rather than an empty result.
Remaining Validation
- Verify product line mappings and the business meaning of zero product costs.
- Validate calendar dates before casting; eight digits alone do not guarantee a valid date.
- Resolve sales and price recalculation inconsistencies and integer division limitations.
- Review duplicate customer creation dates and product validity dates.
- Check unmatched customer, product and category keys across tables.
- Confirm the business-defined date ranges and uniqueness assumptions.
Gold Layer and Business Analytics
Proposed Star Schema
```mermaid
erDiagram
    DIM_CUSTOMERS ||--o{ FACT_SALES : customer_key
    DIM_PRODUCTS ||--o{ FACT_SALES : product_key
    DIM_CUSTOMERS {
        bigint customer_key PK
        int customer_id
        string customer_name
        string country
    }
    DIM_PRODUCTS {
        bigint product_key PK
        string product_number
        string product_name
        string category
    }
    FACT_SALES {
        string order_number
        bigint customer_key FK
        bigint product_key FK
        date order_date
        numeric sales_amount
        int quantity
        numeric price
    }
```
This is a proposed logical model, not an implemented database schema. The intended fact grain is one source sales line per record, subject to validation. Product history and surrogate-key assignment will be finalized during Gold-layer development.
Planned Business Questions
- What are total sales, quantities sold and distinct orders?
- How do sales change over time?
- Which products and categories generate the most revenue?
- Which customers contribute the most revenue?
- How do sales vary across countries and customer segments?
- What are the average order value and average selling price?
These are planned analytical outputs, not measured findings.
Tools and Technologies
Tool / Technology	Purpose
PostgreSQL	Relational data warehouse and ETL execution
pgAdmin 4	Database management, SQL development and testing
SQL / PL/pgSQL	Data transformation, stored procedures and validation
CSV	Source data format
Git and GitHub	Intended version control and project documentation
Mermaid	Architecture and proposed data model diagrams
Power BI	Potential future reporting and visualization
Repository Structure
Recommended repository layout (adjust filenames to match the actual repository):
sql-data-warehouse-project/
├── datasets/
│   ├── source_crm/
│   │   ├── cust_info.csv
│   │   ├── prd_info.csv
│   │   └── sales_details.csv
│   └── source_erp/
│       ├── cust_az12.csv
│       ├── loc_a101.csv
│       └── px_cat_g1v2.csv
├── scripts/
│   ├── init_database.sql
│   ├── bronze/
│   │   ├── ddl_bronze.sql
│   │   └── load_bronze.sql
│   ├── silver/
│   │   ├── ddl_silver.sql
│   │   └── load_silver.sql
│   └── gold/                 # Planned
│       └── ddl_gold.sql
├── tests/
│   ├── quality_checks_silver.sql
│   └── quality_checks_gold.sql  # Planned
├── docs/                     # Optional diagrams and data dictionary
└── README.md
Getting Started
Prerequisites
- PostgreSQL 11 or later for stored procedures (a currently supported release is recommended).
- pgAdmin 4 or another PostgreSQL client.
- Access to the six source CSV files.
- Appropriate database and server-side file permissions.
Step 1 — Obtain the Project
Clone or download this repository using GitHub's Code menu. Open the SQL scripts in pgAdmin.
Step 2 — Create the Database and Schemas
Run the database creation statement separately while connected to an existing maintenance database, such as postgres.
CREATE DATABASE datawarehouse;
Connect to datawarehouse and execute:
CREATE SCHEMA IF NOT EXISTS bronze;
CREATE SCHEMA IF NOT EXISTS silver;
CREATE SCHEMA IF NOT EXISTS gold;
Step 3 — Create Bronze and Silver Tables
Execute the Bronze and Silver DDL scripts in that order. Review any DROP TABLE statements before running them against an existing database.
Step 4 — Configure and Load Bronze Data
Update the CSV paths in load_bronze.sql to match the PostgreSQL server's filesystem. Ensure the PostgreSQL service account can read those files and the executing role has the required privileges for server-side COPY.

Create the Bronze stored procedure, then execute:
CALL bronze.load_bronze();
If server-side file access is unavailable, consider pgAdmin's Import/Export dialog or client-side \copy in psql. \copy is not a SQL statement for the pgAdmin Query Tool.
Step 5 — Load Silver Data
Review and create the Silver stored procedure, then execute:
CALL silver.load_silver();
Inspect the Messages tab for load progress, timing and errors. The load procedures truncate target tables; use a dedicated development database and preserve any required existing data.
Step 6 — Execute Quality Checks
Run tests/quality_checks_silver.sql. Investigate returned exceptions and inspect distinct-value outputs. Successful procedure execution alone does not prove that the data is correct.
Step 7 — Build the Gold Layer (Planned)
After validating Silver data, implement the Gold views or tables and test their grain, joins, keys and analytical measures.
Project Status
Milestone	Status
Medallion architecture design	Defined
Bronze table definitions and loading procedure	Developed
Silver table definitions and six transformation scripts	Developed
Silver stored procedure	Drafted; final corrections and monitoring pending
Silver data quality script	Developed; execution results not documented
Cross-table relationship validation	Pending
Gold dimensional model	Planned
Business analytics and dashboards	Planned
Skills Demonstrated
- Relational database design and schema management
- SQL ETL development and full-refresh loading
- Data cleansing, deduplication and standardization
- Window functions (ROW_NUMBER, LEAD)
- Conditional logic (CASE, COALESCE, NULLIF)
- String and date transformations
- Aggregation and data quality testing
- PL/pgSQL stored procedures and exception handling
- Execution logging and performance timing
- Medallion architecture and dimensional modeling fundamentals
Future Enhancements
- Complete Gold-layer fact and dimension development.
- Add automated pass/fail quality checks and persistent ETL audit logs.
- Add row-count reconciliation and per-table Silver load metrics.
- Implement incremental loading where appropriate.
- Evaluate indexes and query performance using EXPLAIN ANALYZE.
- Develop analytical SQL queries and Power BI dashboards.
- Document column definitions, business rules and data lineage in a data dictionary.
Acknowledgements and License
This is an educational portfolio project. Add the original dataset and tutorial attribution here, including the verified source repository link and any applicable dataset license, before publishing.

A repository license has not yet been specified. Review the rights associated with the source datasets and adapted code before choosing a license or redistributing source files.
Author
Asir Patel — Aspiring Data Analyst

Focused on SQL, PostgreSQL, Excel, Power BI and Python, with an interest in transforming raw data into actionable business insights.
This project is being developed as part of a Data Analyst portfolio to demonstrate practical data warehousing, ETL and analytical data preparation skills.
