-- Grant permissions to finance_user for the finance schema
-- Run these commands in pgAdmin

-- Grant usage on the schema
GRANT USAGE ON SCHEMA finance TO finance_user;

-- Grant all privileges on all tables in the finance schema
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA finance TO finance_user;

-- Grant all privileges on all sequences in the finance schema (for auto-increment IDs)
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA finance TO finance_user;

-- Grant all privileges on all functions in the finance schema
GRANT ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA finance TO finance_user;

-- Set default privileges for future tables, sequences, and functions
ALTER DEFAULT PRIVILEGES IN SCHEMA finance GRANT ALL ON TABLES TO finance_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA finance GRANT ALL ON SEQUENCES TO finance_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA finance GRANT ALL ON FUNCTIONS TO finance_user;

-- Verify permissions (optional - check the results)
SELECT 
    schemaname,
    tablename,
    tableowner
FROM pg_tables 
WHERE schemaname = 'finance';

-- Check user permissions on finance schema tables
SELECT 
    t.table_schema,
    t.table_name,
    p.privilege_type,
    p.grantee
FROM information_schema.tables t
LEFT JOIN information_schema.table_privileges p 
    ON t.table_schema = p.table_schema 
    AND t.table_name = p.table_name
    AND p.grantee = 'finance_user'
WHERE t.table_schema = 'finance'
ORDER BY t.table_name, p.privilege_type;

-- Check if permissions were granted successfully
SELECT 
    'Permissions granted successfully!' as status,
    current_user as current_user,
    current_database() as current_database;