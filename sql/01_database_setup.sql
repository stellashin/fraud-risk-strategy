-- ==================================================
-- Project: Fraud Risk Strategy & Financial Loss Optimization
-- Step 1: Database Setup
-- Database: PostgreSQL
-- Client: DBeaver
-- ==================================================
-- ==============================
-- STEP 1. Data Setup
-- ==============================
-- Create project database 
SELECT version();
create database fraud_project;

-- verify database creation
select datname 
from pg_database;

-- verify imported data 
SELECT COUNT(*)
FROM transactions;

SELECT current_database();
