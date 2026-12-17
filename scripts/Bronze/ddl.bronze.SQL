/*

=====================================================================

DDL Script: create bronze table

=====================================================================

Script Purpose:
	This script creates table in the 'bronze' schema, 
	dropping existing tables if they already exist.
	Run the script to re-define the DDL structure of 'bronze' tables

======================================================================
*/

DROP TABLE IF EXISTS BRONZE.CRM_CUST_INFO;

CREATE TABLE BRONZE.CRM_CUST_INFO (
	CST_ID INT,
	CST_KEY VARCHAR(50),
	CST_FIRSTNAME VARCHAR(50),
	CST_LASTNAME VARCHAR(50),
	CST_MATERIAL_STATUS VARCHAR(50),
	CST_GNDR VARCHAR(50),
	CST_CREATE_DATE DATE
);

DROP TABLE IF EXISTS BRONZE.CRM_PDR_INFO;

CREATE TABLE BRONZE.CRM_PDR_INFO (
	PRD_ID INT,
	PRD_KEY VARCHAR(50),
	PRD_NM VARCHAR(50),
	PRD_COST INT,
	PRD_LINE VARCHAR(50),
	PRD_START_DT TIMESTAMP,
	PRD_END_DT TIMESTAMP
);

DROP TABLE IF EXISTS BRONZE.CRM_SALES_DETAILS;

CREATE TABLE BRONZE.CRM_SALES_DETAILS (
	SLS_ORD_NUM VARCHAR(50),
	SLS_PRD_KEY VARCHAR(50),
	SLS_CUST_ID INT,
	SLS_ORDER_DT INT,
	SLS_SHIP_DT INT,
	SLS_DUE_DT INT,
	SLS_SALES INT,
	SLS_QUANTITY INT,
	SLS_PRICE INT
);

DROP TABLE IF EXISTS BRONZE.ERP_CUST_AZ12;

CREATE TABLE BRONZE.ERP_CUST_AZ12 
	(CID VARCHAR(50), 
	BDATE DATE, 
	GEN VARCHAR(50)
);

DROP TABLE IF EXISTS BRONZE.ERP_LOC_A101;

CREATE TABLE BRONZE.ERP_LOC_A101 
	(CID VARCHAR(50), 
	CNTRY VARCHAR(50)
);

DROP TABLE IF EXISTS BRONZE.ERP_PX_CAT_G1V2;

CREATE TABLE BRONZE.ERP_PX_CAT_G1V2 (
	ID VARCHAR(50),
	CAT VARCHAR(50),
	SUBCAT VARCHAR(50),
	MAINTENANCE VARCHAR(50)
);

CREATE OR REPLACE PROCEDURE BRONZE.LOAD_BRONZE()
LANGUAGE PLPGSQL
AS $$
DECLARE
    START_TIME TIMESTAMP;
    END_TIME TIMESTAMP;
    BATCH_START_TIME TIMESTAMP;
    BATCH_END_TIME TIMESTAMP;

BEGIN
    BATCH_START_TIME := CLOCK_TIMESTAMP();

    RAISE NOTICE '================================';
    RAISE NOTICE 'LOADING BRONZE LAYER';
    RAISE NOTICE '================================';

    -- =======================================
    -- LOADING CRM TABLES
    -- =======================================

    RAISE NOTICE '--------------------------------';
    RAISE NOTICE 'LOADING CRM TABLES';
    RAISE NOTICE '--------------------------------';

    START_TIME := CLOCK_TIMESTAMP();

    RAISE NOTICE '>> TRUNCATE TABLE: BRONZE.CRM_CUST_INFO';
    TRUNCATE TABLE BRONZE.CRM_CUST_INFO;

    RAISE NOTICE '>> INSERTING DATA INTO: BRONZE.CRM_CUST_INFO';
    COPY BRONZE.CRM_CUST_INFO
    FROM
        'D:/SQL data/sql-data-warehouse-project/sql-data-warehouse-project/datasets/source_crm/CUST_INFO.CSV'
    WITH
        (FORMAT CSV, HEADER TRUE, DELIMITER ',');

    END_TIME := CLOCK_TIMESTAMP();

    RAISE NOTICE '>> LOAD DURATION: % SECONDS',
        ROUND(EXTRACT(EPOCH FROM (END_TIME - START_TIME)), 2);

    RAISE NOTICE '>> -------------';


    START_TIME := CLOCK_TIMESTAMP();

    RAISE NOTICE '>> TRUNCATE TABLE: BRONZE.CRM_PRD_INFO';
    TRUNCATE TABLE BRONZE.CRM_PRD_INFO;

    RAISE NOTICE '>> INSERTING DATA INTO: BRONZE.CRM_PRD_INFO';
    COPY BRONZE.CRM_PRD_INFO
    FROM
        'D:/SQL data/sql-data-warehouse-project/sql-data-warehouse-project/datasets/source_crm/PRD_INFO.CSV'
    WITH
        (FORMAT CSV, HEADER TRUE, DELIMITER ',');

    END_TIME := CLOCK_TIMESTAMP();

    RAISE NOTICE '>> LOAD DURATION: % SECONDS',
        ROUND(EXTRACT(EPOCH FROM (END_TIME - START_TIME)), 2);

    RAISE NOTICE '>> -------------';


    START_TIME := CLOCK_TIMESTAMP();

    RAISE NOTICE '>> TRUNCATE TABLE: BRONZE.CRM_SALES_DETAILS';
    TRUNCATE TABLE BRONZE.CRM_SALES_DETAILS;

    RAISE NOTICE '>> INSERTING DATA INTO: BRONZE.CRM_SALES_DETAILS';
    COPY BRONZE.CRM_SALES_DETAILS
    FROM
        'D:/SQL data/sql-data-warehouse-project/sql-data-warehouse-project/datasets/source_crm/SALES_DETAILS.CSV'
    WITH
        (FORMAT CSV, HEADER TRUE, DELIMITER ',');

    END_TIME := CLOCK_TIMESTAMP();

    RAISE NOTICE '>> LOAD DURATION: % SECONDS',
        ROUND(EXTRACT(EPOCH FROM (END_TIME - START_TIME)), 2);

    RAISE NOTICE '>> -------------';


    -- =======================================
    -- LOADING ERP TABLES
    -- =======================================

    RAISE NOTICE '--------------------------------';
    RAISE NOTICE 'LOADING ERP TABLES';
    RAISE NOTICE '--------------------------------';

    START_TIME := CLOCK_TIMESTAMP();

    RAISE NOTICE '>> TRUNCATE TABLE: BRONZE.ERP_CUST_AZ12';
    TRUNCATE TABLE BRONZE.ERP_CUST_AZ12;

    RAISE NOTICE '>> INSERTING DATA INTO: BRONZE.ERP_CUST_AZ12';
    COPY BRONZE.ERP_CUST_AZ12
    FROM
        'D:/SQL data/sql-data-warehouse-project/sql-data-warehouse-project/datasets/source_erp/CUST_AZ12.CSV'
    WITH
        (FORMAT CSV, HEADER TRUE, DELIMITER ',');

    END_TIME := CLOCK_TIMESTAMP();

    RAISE NOTICE '>> LOAD DURATION: % SECONDS',
        ROUND(EXTRACT(EPOCH FROM (END_TIME - START_TIME)), 2);

    RAISE NOTICE '>> -------------';


    START_TIME := CLOCK_TIMESTAMP();

    RAISE NOTICE '>> TRUNCATE TABLE: BRONZE.ERP_LOC_A101';
    TRUNCATE TABLE BRONZE.ERP_LOC_A101;

    RAISE NOTICE '>> INSERTING DATA INTO: BRONZE.ERP_LOC_A101';
    COPY BRONZE.ERP_LOC_A101
    FROM
        'D:/SQL data/sql-data-warehouse-project/sql-data-warehouse-project/datasets/source_erp/LOC_A101.CSV'
    WITH
        (FORMAT CSV, HEADER TRUE, DELIMITER ',');

    END_TIME := CLOCK_TIMESTAMP();

    RAISE NOTICE '>> LOAD DURATION: % SECONDS',
        ROUND(EXTRACT(EPOCH FROM (END_TIME - START_TIME)), 2);

    RAISE NOTICE '>> -------------';


    START_TIME := CLOCK_TIMESTAMP();

    RAISE NOTICE '>> TRUNCATE TABLE: BRONZE.ERP_PX_CAT_G1V2';
    TRUNCATE TABLE BRONZE.ERP_PX_CAT_G1V2;

    RAISE NOTICE '>> INSERTING DATA INTO: BRONZE.ERP_PX_CAT_G1V2';
    COPY BRONZE.ERP_PX_CAT_G1V2
    FROM
        'D:/SQL data/sql-data-warehouse-project/sql-data-warehouse-project/datasets/source_erp/PX_CAT_G1V2.CSV'
    WITH
        (FORMAT CSV, HEADER TRUE, DELIMITER ',');

    END_TIME := CLOCK_TIMESTAMP();

    RAISE NOTICE '>> LOAD DURATION: % SECONDS',
        ROUND(EXTRACT(EPOCH FROM (END_TIME - START_TIME)), 2);

    RAISE NOTICE '>> -------------';


    -- =======================================
    -- TOTAL BATCH LOAD DURATION
    -- =======================================

    BATCH_END_TIME := CLOCK_TIMESTAMP();

    RAISE NOTICE '================================';
    RAISE NOTICE 'BRONZE LOADING COMPLETED';

    RAISE NOTICE 'BATCH START TIME: %', BATCH_START_TIME;
    RAISE NOTICE 'BATCH END TIME: %', BATCH_END_TIME;

    RAISE NOTICE '>> TOTAL LOAD DURATION: % SECONDS',
        ROUND(EXTRACT(EPOCH FROM
            (BATCH_END_TIME - BATCH_START_TIME)), 2);

    RAISE NOTICE '================================';


    -- =======================================
    -- ERROR HANDLING
    -- =======================================

EXCEPTION
    WHEN OTHERS THEN

        RAISE NOTICE '================================';
        RAISE NOTICE 'BRONZE LOADING FAILED';
        RAISE NOTICE 'ERROR MESSAGE: %', SQLERRM;
        RAISE NOTICE 'ERROR CODE: %', SQLSTATE;
        RAISE NOTICE '================================';

        RAISE;
END;
$$;

CALL BRONZE.LOAD_BRONZE ();
