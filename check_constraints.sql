-- Check current constraints on budgets and budget_categories tables
SET search_path TO finance, public;

-- Check if the unique constraint on budgets was removed
SELECT 
    conname as constraint_name,
    conrelid::regclass as table_name,
    pg_get_constraintdef(oid) as constraint_definition
FROM pg_constraint 
WHERE conrelid = 'budgets'::regclass
    AND contype = 'u'; -- unique constraints only

-- Check budget_categories constraints
SELECT 
    conname as constraint_name,
    conrelid::regclass as table_name,  
    pg_get_constraintdef(oid) as constraint_definition
FROM pg_constraint 
WHERE conrelid = 'budget_categories'::regclass
    AND contype = 'c'; -- check constraints only