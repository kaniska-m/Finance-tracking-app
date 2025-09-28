-- Quick check: What triggers are currently installed?
SET search_path TO finance, public;

-- List all triggers in the finance schema
SELECT 
    n.nspname as schema_name,
    c.relname as table_name,
    t.tgname as trigger_name,
    'Trigger for ' || c.relname || ' table' as description
FROM pg_trigger t
JOIN pg_class c ON t.tgrelid = c.oid
JOIN pg_namespace n ON c.relnamespace = n.oid
WHERE n.nspname = 'finance'
  AND NOT t.tgisinternal  -- Exclude internal system triggers
ORDER BY c.relname, t.tgname;