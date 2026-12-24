/*
===============================================================================
Stored Procedure: Load Silver Layer (Bronze -> Silver)
===============================================================================
Script Purpose:
    This stored procedure performs the ETL process to populate
    the Silver schema from the Bronze schema.

    Operations Performed:
        - Truncate Silver tables before loading.
        - Cleanse and standardize source data.
        - Transform and load data into Silver tables.
        - Track individual table loading duration.
        - Track total batch loading duration.
        - Monitor inserted row counts.
        - Handle errors during the loading process.

Parameters:
    None

Usage Example:
    CALL SILVER.LOAD_SILVER();

Load Strategy:
    Full Load (Truncate and Insert)
===============================================================================
*/

CREATE OR REPLACE PROCEDURE SILVER.LOAD_SILVER()
LANGUAGE PLPGSQL
AS $$
DECLARE
	START_TIME TIMESTAMPTZ;
	END_TIME TIMESTAMPTZ;
	BATCH_START_TIME TIMESTAMPTZ;
	BATCH_END_TIME TIMESTAMPTZ;
	ROWS_LOADED BIGINT;
	CURRENT_TABLE TEXT;

BEGIN

	BATCH_START_TIME := CLOCK_TIMESTAMP();

	RAISE NOTICE '=============================================================================';
	RAISE NOTICE 'Loading SILVER layer';
	RAISE NOTICE '=============================================================================';

	RAISE NOTICE '-----------------------------------------------------------------------------';
	RAISE NOTICE 'Loading CRM Tables';
	RAISE NOTICE '-----------------------------------------------------------------------------';

	RAISE NOTICE '-----------------------------------------------------------------------------';
	RAISE NOTICE 'Loading CRM_CUST_INFO';
	RAISE NOTICE '-----------------------------------------------------------------------------';
	
    RAISE NOTICE '>> Truncating Table: SILVER.CRM_CUST_INFO';

    TRUNCATE TABLE SILVER.CRM_CUST_INFO;

    RAISE NOTICE '>> Inserting Data Into: SILVER.CRM_CUST_INFO';

    INSERT INTO SILVER.CRM_CUST_INFO (
        CST_ID,
        CST_KEY,
        CST_FIRSTNAME,
        CST_LASTNAME,
        CST_MARITAL_STATUS,
        CST_GNDR,
        CST_CREATE_DATE
    )
    SELECT
        CST_ID,
        CST_KEY,
        TRIM(CST_FIRSTNAME) AS CST_FIRSTNAME,
        TRIM(CST_LASTNAME) AS CST_LASTNAME, -- Remove unwanted spaces from customer names
        CASE
            WHEN UPPER(TRIM(CST_MARITAL_STATUS)) = 'S' THEN 'SINGLE'
            WHEN UPPER(TRIM(CST_MARITAL_STATUS)) = 'M' THEN 'MARRIED'
            ELSE 'N/A'
        END AS CST_MARITAL_STATUS,  -- Normalize marital status to readable values
        CASE
            WHEN UPPER(TRIM(CST_GNDR)) = 'F' THEN 'FEMALE'
            WHEN UPPER(TRIM(CST_GNDR)) = 'M' THEN 'MALE'
            ELSE 'N/A'
        END AS CST_GNDR,  -- Normalize gender to readable values
        CST_CREATE_DATE
    FROM
        (
            SELECT
                *,
                ROW_NUMBER() OVER (
                    PARTITION BY
                        CST_ID
                    ORDER BY
                        CST_CREATE_DATE DESC NULLS LAST
                ) AS FLAG_LAST
            FROM
                BRONZE.CRM_CUST_INFO
            WHERE
                CST_ID IS NOT NULL
        ) AS T
    WHERE
        FLAG_LAST = 1;  -- Retain the most recent record per customer

    RAISE NOTICE '>> Successfully Loaded: SILVER.CRM_CUST_INFO';

	RAISE NOTICE '-----------------------------------------------------------------------------';
	RAISE NOTICE 'Loading CRM_PRD_INFO';
	RAISE NOTICE '-----------------------------------------------------------------------------';

	RAISE NOTICE '>> Truncating Table: SILVER.CRM_PRD_INFO';
	
	TRUNCATE TABLE SILVER.CRM_PRD_INFO;
	
	RAISE NOTICE '>> Inserting Data Into: SILVER.CRM_PRD_INFO';
	
	INSERT INTO
		SILVER.CRM_PRD_INFO (
			PRD_ID,
			CAT_ID,
			PRD_KEY,
			PRD_NM,
			PRD_COST,
			PRD_LINE,
			PRD_START_DT,
			PRD_END_DT
		)
	SELECT
		PRD_ID,
		REPLACE(SUBSTRING(PRD_KEY, 1, 5), '-', '_') AS CAT_ID, -- Extract category ID
		SUBSTRING(PRD_KEY, 7) AS PRD_KEY, -- Extract product key
		TRIM(PRD_NM) AS PRD_NM, -- Remove unwanted spaces from product names
		COALESCE(PRD_COST, 0) AS PRD_COST, -- Replace missing product costs with zero
		CASE
			WHEN UPPER(TRIM(PRD_LINE)) = 'M' THEN 'Mouse'
			WHEN UPPER(TRIM(PRD_LINE)) = 'R' THEN 'RUG'
			WHEN UPPER(TRIM(PRD_LINE)) = 'S' THEN 'SCREEN'
			WHEN UPPER(TRIM(PRD_LINE)) = 'T' THEN 'TABLE'
			ELSE 'N/A'
		END AS PRD_LINE, -- Map product line codes to descriptive values
		CAST(PRD_START_DT AS DATE) AS PRD_START_DT, -- Convert product start date to DATE
		CAST(
			LEAD(PRD_START_DT) OVER (
				PARTITION BY
					PRD_KEY
				ORDER BY
					PRD_START_DT
			) AS DATE
		) - 1 AS PRD_END_DT -- Calculate end date as one day before the next start date
	FROM
		BRONZE.CRM_PRD_INFO;
	
	RAISE NOTICE '>> Successfully Loaded: SILVER.CRM_PRD_INFO';
	
	RAISE NOTICE '-----------------------------------------------------------------------------';
	RAISE NOTICE 'Loading CRM_SALES_DETAILS';
	RAISE NOTICE '-----------------------------------------------------------------------------';

    RAISE NOTICE '>> Truncating Table: SILVER.CRM_SALES_DETAILS';

    TRUNCATE TABLE SILVER.CRM_SALES_DETAILS;

    RAISE NOTICE '>> Inserting Data Into: SILVER.CRM_SALES_DETAILS';

    INSERT INTO SILVER.CRM_SALES_DETAILS (
        SLS_ORD_NUM,
        SLS_PRD_KEY,
        SLS_CUST_ID,
        SLS_ORDER_DT,
        SLS_SHIP_DT,
        SLS_DUE_DT,
        SLS_SALES,
        SLS_QUANTITY,
        SLS_PRICE
    )
    SELECT
        SLS_ORD_NUM,
        SLS_PRD_KEY,
        SLS_CUST_ID,
        CASE
            WHEN SLS_ORDER_DT <= 0
                OR LENGTH(CAST(SLS_ORDER_DT AS TEXT)) != 8
            THEN NULL
            ELSE CAST(CAST(SLS_ORDER_DT AS VARCHAR) AS DATE)
        END AS SLS_ORDER_DT,  -- Handle invalid order dates and convert to DATE
        CASE
            WHEN SLS_SHIP_DT <= 0
                OR LENGTH(CAST(SLS_SHIP_DT AS TEXT)) != 8
            THEN NULL
            ELSE CAST(CAST(SLS_SHIP_DT AS VARCHAR) AS DATE)
        END AS SLS_SHIP_DT,  -- Handle invalid shipping dates and convert to DATE
        CASE
            WHEN SLS_DUE_DT <= 0
                OR LENGTH(CAST(SLS_DUE_DT AS TEXT)) != 8
            THEN NULL
            ELSE CAST(CAST(SLS_DUE_DT AS VARCHAR) AS DATE)
        END AS SLS_DUE_DT, -- Handle invalid due dates and convert to DATE
        CASE
            WHEN SLS_SALES IS NULL
                OR SLS_SALES <= 0
                OR SLS_SALES != SLS_QUANTITY * ABS(SLS_PRICE)
            THEN SLS_QUANTITY * ABS(SLS_PRICE)
            ELSE SLS_SALES
        END AS SLS_SALES,  -- Recalculate sales if the original value is missing or incorrect
        SLS_QUANTITY,
        CASE
            WHEN SLS_PRICE IS NULL
                OR SLS_PRICE <= 0
            THEN SLS_SALES / NULLIF(SLS_QUANTITY, 0)
            ELSE SLS_PRICE
        END AS SLS_PRICE  -- Derive unit price if the original value is missing or invalid
    FROM
        BRONZE.CRM_SALES_DETAILS;

    RAISE NOTICE '>> Successfully Loaded: SILVER.CRM_SALES_DETAILS';

	RAISE NOTICE '-----------------------------------------------------------------------------';
	RAISE NOTICE 'Loading ERP Tables';
	RAISE NOTICE '-----------------------------------------------------------------------------';
	
	RAISE NOTICE '-----------------------------------------------------------------------------';
	RAISE NOTICE 'Loading ERP_CUST_AZ12';
	RAISE NOTICE '-----------------------------------------------------------------------------';

    RAISE NOTICE '>> Truncating Table: SILVER.ERP_CUST_AZ12';

    TRUNCATE TABLE SILVER.ERP_CUST_AZ12;

    RAISE NOTICE '>> Inserting Data Into: SILVER.ERP_CUST_AZ12';

    INSERT INTO SILVER.ERP_CUST_AZ12 (
        CID,
        BDATE,
        GEN
    )
    SELECT 
        CASE
            WHEN CID LIKE 'NAS%' THEN SUBSTRING(CID, 4)
            ELSE CID
        END AS CID,  -- Remove unnecessary prefix from customer ID   
        CASE
            WHEN BDATE > CURRENT_DATE THEN NULL
            ELSE BDATE
        END AS BDATE, -- Replace invalid future birth dates with NULL
        CASE
            WHEN UPPER(TRIM(GEN)) IN ('F', 'FEMALE') THEN 'FEMALE'
            WHEN UPPER(TRIM(GEN)) IN ('M', 'MALE') THEN 'MALE'
            ELSE 'N/A'
        END AS GEN -- Normalize gender to readable and consistent values
    FROM
        BRONZE.ERP_CUST_AZ12;

    RAISE NOTICE '>> Successfully Loaded: SILVER.ERP_CUST_AZ12';

	RAISE NOTICE '-----------------------------------------------------------------------------';
	RAISE NOTICE 'Loading ERP_LOC_A101';
	RAISE NOTICE '-----------------------------------------------------------------------------';

    RAISE NOTICE '>> Truncating Table: SILVER.ERP_LOC_A101';

    TRUNCATE TABLE SILVER.ERP_LOC_A101;

    RAISE NOTICE '>> Inserting Data Into: SILVER.ERP_LOC_A101';

    INSERT INTO SILVER.ERP_LOC_A101 (
        CID,
        CNTRY
    )
    SELECT
        REPLACE(CID, '-', '') AS CID,  -- Remove unwanted hyphens from customer ID 
        CASE
            WHEN UPPER(TRIM(CNTRY)) = 'DE' THEN 'Germany'
            WHEN UPPER(TRIM(CNTRY)) IN ('US', 'USA') THEN 'United States'
            WHEN TRIM(CNTRY) = '' OR CNTRY IS NULL THEN 'N/A'
            ELSE TRIM(CNTRY)
        END AS CNTRY -- Normalize country codes to descriptive country names
    FROM
        BRONZE.ERP_LOC_A101;

    RAISE NOTICE '>> Successfully Loaded: SILVER.ERP_LOC_A101';

	RAISE NOTICE '-----------------------------------------------------------------------------';
	RAISE NOTICE 'Loading ERP_PX_CAT_G1V2';
	RAISE NOTICE '-----------------------------------------------------------------------------';

    RAISE NOTICE '>> Truncating Table: SILVER.ERP_PX_CAT_G1V2';

    TRUNCATE TABLE SILVER.ERP_PX_CAT_G1V2;

    RAISE NOTICE '>> Inserting Data Into: SILVER.ERP_PX_CAT_G1V2';

    INSERT INTO SILVER.ERP_PX_CAT_G1V2 (
        ID,
        CAT,
        SUBCAT,
        MAINTENANCE
    )
    SELECT
        ID,
        CAT,
        SUBCAT,
        MAINTENANCE
    FROM
        BRONZE.ERP_PX_CAT_G1V2;

    RAISE NOTICE '>> Successfully Loaded: SILVER.ERP_PX_CAT_G1V2';

	BATCH_END_TIME := CLOCK_TIMESTAMP();

	RAISE NOTICE '=============================================================================';
	RAISE NOTICE 'Silver layer Loading Compeleted';
	RAISE NOTICE '=============================================================================';
	RAISE NOTICE '>> BATCH START TIMR: %', BATCH_START_TIME;
	RAISE NOTICE '>> BATCH END TIME: %', BATCH_END_TIME;
	RAISE NOTICE '>> TOTAL LOAD DURATION: % SECOND',
		ROUND(
			EXTRACT(
				EPOCH FROM
				(BATCH_END_TIME - BATCH_START_TIME)
			), 2
		);
	RAISE NOTICE '=============================================================================';

EXCEPTION
	WHEN OTHERS THEN

		RAISE NOTICE '=============================================================================';
		RAISE NOTICE 'Error Occurred During Silver layer Loading';
		RAISE NOTICE '=============================================================================';
		RAISE NOTICE '>> FAILED TABLE: %', CURRENT_TABLE;
		RAISE NOTICE '>> ERROR MESSAGE: %', SQLERRM;
		RAISE NOTICE '>> ERROR CODE: %', SQLSTATE;
		RAISE NOTICE '=============================================================================';

		RAISE;

END;
$$;

CALL SILVER.LOAD_SILVER();

