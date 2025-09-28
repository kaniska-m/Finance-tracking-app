-- Fix Budget Constraints for Overlapping Budgets and Zero Allocations
-- This script removes constraints that prevent realistic budget management

SET search_path TO finance, public;

-- Show current constraints before changes
SELECT 'BEFORE CHANGES' as status;
SELECT 
    conname as constraint_name,
    conrelid::regclass as table_name,
    pg_get_constraintdef(oid) as constraint_definition
FROM pg_constraint 
WHERE conrelid IN ('budgets'::regclass, 'budget_categories'::regclass)
    AND (conname LIKE '%budget%' OR contype IN ('u', 'c'));

-- 1. Remove the unique constraint that prevents overlapping budget periods
-- This allows multiple active budgets like real banking systems
DO $$ 
BEGIN
    -- Check if constraint exists and drop it
    IF EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'uq_budgets_user_period') THEN
        ALTER TABLE budgets DROP CONSTRAINT uq_budgets_user_period;
        RAISE NOTICE 'Dropped constraint: uq_budgets_user_period';
    ELSE
        RAISE NOTICE 'Constraint uq_budgets_user_period does not exist';
    END IF;
END $$;

-- 2. Modify the budget categories constraint to allow zero allocations
-- This allows creating budgets without requiring category allocations upfront
DO $$
BEGIN
    -- Drop existing constraint if it exists
    IF EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_budget_categories_allocated') THEN
        ALTER TABLE budget_categories DROP CONSTRAINT chk_budget_categories_allocated;
        RAISE NOTICE 'Dropped constraint: chk_budget_categories_allocated';
    END IF;
    
    -- Add new constraint that allows zero or positive allocations
    ALTER TABLE budget_categories ADD CONSTRAINT chk_budget_categories_allocated 
    CHECK (allocated_amount >= 0);
    RAISE NOTICE 'Added new constraint: chk_budget_categories_allocated (allows >= 0)';
END $$;

-- Show constraints after changes
SELECT 'AFTER CHANGES' as status;
SELECT 
    conname as constraint_name,
    conrelid::regclass as table_name,
    pg_get_constraintdef(oid) as constraint_definition
FROM pg_constraint 
WHERE conrelid IN ('budgets'::regclass, 'budget_categories'::regclass)
    AND (conname LIKE '%budget%' OR contype IN ('u', 'c'));