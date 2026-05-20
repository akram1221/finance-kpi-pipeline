-- ============================================================
-- PROJECT 3: FINANCE KPI REPORTING PIPELINE
-- File: 01_setup_database.sql
-- Purpose: Create the project database in Synapse Serverless,
--          set up master key and external data source pointing
--          to the data lake.
-- Run on:  master database first (for CREATE DATABASE), then
--          finance_analytics database for the rest.
-- ============================================================

-- ----------------------------------------------------------------
-- 1. CREATE DATABASE (run from master)
-- ----------------------------------------------------------------
-- USE master;
-- CREATE DATABASE finance_analytics;

-- ----------------------------------------------------------------
-- 2. SWITCH TO finance_analytics database before running below
-- ----------------------------------------------------------------

-- Create master key (only needed once per database)
IF NOT EXISTS (SELECT * FROM sys.symmetric_keys WHERE name = '##MS_DatabaseMasterKey##')
    CREATE MASTER KEY ENCRYPTION BY PASSWORD = 'StrongPassword!2026#change';

-- ----------------------------------------------------------------
-- 3. CREATE EXTERNAL DATA SOURCE
-- Points to the 'raw' container in our ADLS Gen2 storage account.
-- Synapse Serverless uses managed identity to authenticate.
-- ----------------------------------------------------------------
IF NOT EXISTS (SELECT * FROM sys.external_data_sources WHERE name = 'FinanceLake')
    CREATE EXTERNAL DATA SOURCE FinanceLake
    WITH (
        LOCATION = 'abfss://raw@stfinanceanalytics2026.dfs.core.windows.net'
    );

-- ----------------------------------------------------------------
-- 4. VERIFY
-- ----------------------------------------------------------------
SELECT name, location FROM sys.external_data_sources;