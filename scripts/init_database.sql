/*
=======================================================================================

Create Database & Schemas

=======================================================================================

Script Purpose:
	This script create a new database name 'DataWarehouse' after checking if it already exists.
	if the database exists, it is dropped and recreated. Additionally, the scrippt sets up three 
	schemas within the database: 'Bronze', 'Silver', and 'Gold'.

WARNING:
	Running the scrip will drop the enitre 'DataWarehouse' database if it exists.
	All data in the database will be permanently deleted. Proceed with caution and 
	ensure you have proper backups before running the script.
*/

--Drop and recreate the 'DataWarehouse' datebase
-- Drop and recreate the DataWarehouse database

DROP DATABASE IF EXISTS DATAWAREHOUSE
WITH
	(FORCE);

CREATE DATABASE DATAWAREHOUSE;

-- Create 'DataWarehose' Database
CREATE DATABASE DATAWAREHOUSE;

--Create Schemas
CREATE SCHEMA BRONZE;

CREATE SCHEMA SILVER;

CREATE SCHEMA GOLD;
