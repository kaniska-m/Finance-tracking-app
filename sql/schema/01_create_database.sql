-- =====================================================
-- Personal Finance Tracker Database Creation Script
-- =====================================================
-- This script creates the main database and sets up
-- the basic configuration for the Personal Finance Tracker
-- =====================================================

-- Create the database (run as superuser)
-- Note: This command should be run separately in psql
CREATE DATABASE personal_finance_tracker 
    WITH 
    OWNER = postgres
    ENCODING = 'UTF8'
    LC_COLLATE = 'English_United States.1252'
    LC_CTYPE = 'English_United States.1252'
    TABLESPACE = pg_default
    CONNECTION LIMIT = -1;

-- Connect to the database after creation
-- Note: In pgAdmin, you're already connected to personal_finance_tracker database

-- Create schema for better organization
CREATE SCHEMA IF NOT EXISTS finance;

-- Set default schema
SET search_path TO finance, public;

-- Create extension for UUID generation if needed
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Create extension for advanced cryptographic functions
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- =====================================================
-- Configuration Settings
-- =====================================================

-- Set timezone
SET timezone = 'UTC';

-- Enable row-level security (will be configured per table)
-- This ensures data isolation between users

COMMENT ON SCHEMA finance IS 'Main schema for Personal Finance Tracker application';

-- =====================================================
-- Custom Types and Domains
-- =====================================================

-- Domain for monetary amounts (ensures precision)
CREATE DOMAIN money_amount AS DECIMAL(15,2)
    CHECK (VALUE >= -999999999999.99 AND VALUE <= 999999999999.99);

-- Domain for positive monetary amounts
CREATE DOMAIN positive_money AS DECIMAL(15,2)
    CHECK (VALUE >= 0);

-- Domain for email addresses
CREATE DOMAIN email_address AS VARCHAR(100)
    CHECK (VALUE ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');

-- Domain for transaction types
CREATE DOMAIN transaction_type AS VARCHAR(10)
    CHECK (VALUE IN ('INCOME', 'EXPENSE'));

-- Domain for account status
CREATE DOMAIN account_status AS BOOLEAN DEFAULT TRUE;

-- Domain for frequency types
CREATE DOMAIN frequency_type AS VARCHAR(20)
    CHECK (VALUE IN ('DAILY', 'WEEKLY', 'BI_WEEKLY', 'MONTHLY', 'QUARTERLY', 'SEMI_ANNUAL', 'YEARLY'));

-- Domain for budget periods
CREATE DOMAIN budget_period_type AS VARCHAR(20)
    CHECK (VALUE IN ('WEEKLY', 'MONTHLY', 'QUARTERLY', 'YEARLY'));

-- =====================================================
-- Audit and Logging Functions
-- =====================================================

-- Function to get current timestamp
CREATE OR REPLACE FUNCTION current_timestamp_utc()
RETURNS TIMESTAMP WITH TIME ZONE AS $$
BEGIN
    RETURN NOW() AT TIME ZONE 'UTC';
END;
$$ LANGUAGE plpgsql;

-- Function to generate unique reference numbers
CREATE OR REPLACE FUNCTION generate_reference_number()
RETURNS VARCHAR(20) AS $$
BEGIN
    RETURN 'REF' || TO_CHAR(NOW(), 'YYYYMMDD') || LPAD(FLOOR(RANDOM() * 999999)::TEXT, 6, '0');
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION generate_reference_number() IS 'Generates unique reference numbers for transactions';
COMMENT ON FUNCTION current_timestamp_utc() IS 'Returns current UTC timestamp for audit trails';