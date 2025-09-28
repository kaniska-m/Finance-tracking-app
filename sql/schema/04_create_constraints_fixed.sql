-- =====================================================
-- Personal Finance Tracker - Constraints and Security (Fixed)
-- =====================================================
-- This script creates constraints, row-level security policies,
-- and business rule enforcement mechanisms
-- Fixed: Removed subquery from CHECK constraint
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- SIMPLE CHECK CONSTRAINTS (No subqueries)
-- =====================================================

-- Note: Complex business rules will be enforced by triggers
-- since PostgreSQL doesn't allow subqueries in CHECK constraints

-- =====================================================
-- ROW LEVEL SECURITY POLICIES
-- =====================================================

-- Enable row level security on all tables
ALTER TABLE accounts ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE recurring_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE budgets ENABLE ROW LEVEL SECURITY;
ALTER TABLE budget_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE transfers ENABLE ROW LEVEL SECURITY;

-- Users can only see their own data
CREATE POLICY policy_accounts_user_isolation ON accounts
    FOR ALL TO PUBLIC
    USING (user_id = current_setting('app.current_user_id', TRUE)::INTEGER);

-- Categories: Users can see system categories + their own categories
CREATE POLICY policy_categories_visibility ON categories
    FOR SELECT TO PUBLIC
    USING (
        is_system = TRUE OR 
        user_id = current_setting('app.current_user_id', TRUE)::INTEGER
    );

-- Categories: Users can only modify their own categories
CREATE POLICY policy_categories_modification ON categories
    FOR ALL TO PUBLIC
    USING (
        user_id = current_setting('app.current_user_id', TRUE)::INTEGER AND
        is_system = FALSE
    );

-- Transactions: Users can only see transactions for their accounts
CREATE POLICY policy_transactions_user_accounts ON transactions
    FOR ALL TO PUBLIC
    USING (
        account_id IN (
            SELECT account_id FROM accounts 
            WHERE user_id = current_setting('app.current_user_id', TRUE)::INTEGER
        )
    );

-- Recurring transactions: Users can only see their account's recurring transactions
CREATE POLICY policy_recurring_user_accounts ON recurring_transactions
    FOR ALL TO PUBLIC
    USING (
        account_id IN (
            SELECT account_id FROM accounts 
            WHERE user_id = current_setting('app.current_user_id', TRUE)::INTEGER
        )
    );

-- Budgets: Users can only see their own budgets
CREATE POLICY policy_budgets_user_isolation ON budgets
    FOR ALL TO PUBLIC
    USING (user_id = current_setting('app.current_user_id', TRUE)::INTEGER);

-- Budget categories: Users can only see budget categories for their budgets
CREATE POLICY policy_budget_categories_user_budgets ON budget_categories
    FOR ALL TO PUBLIC
    USING (
        budget_id IN (
            SELECT budget_id FROM budgets 
            WHERE user_id = current_setting('app.current_user_id', TRUE)::INTEGER
        )
    );

-- Transfers: Users can only see transfers between their accounts
CREATE POLICY policy_transfers_user_accounts ON transfers
    FOR ALL TO PUBLIC
    USING (
        from_account_id IN (
            SELECT account_id FROM accounts 
            WHERE user_id = current_setting('app.current_user_id', TRUE)::INTEGER
        ) AND
        to_account_id IN (
            SELECT account_id FROM accounts 
            WHERE user_id = current_setting('app.current_user_id', TRUE)::INTEGER
        )
    );

-- =====================================================
-- SECURITY FUNCTIONS
-- =====================================================

-- Function to set current user context (called by application)
CREATE OR REPLACE FUNCTION set_current_user_context(p_user_id INTEGER)
RETURNS VOID AS $$
BEGIN
    -- Verify user exists and is active
    IF NOT EXISTS (SELECT 1 FROM users WHERE user_id = p_user_id AND is_active = TRUE) THEN
        RAISE EXCEPTION 'Invalid or inactive user ID: %', p_user_id;
    END IF;
    
    -- Set the current user context
    PERFORM set_config('app.current_user_id', p_user_id::TEXT, FALSE);
    
    -- Update last login time
    UPDATE users 
    SET last_login = current_timestamp_utc() 
    WHERE user_id = p_user_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get current user ID
CREATE OR REPLACE FUNCTION get_current_user_id()
RETURNS INTEGER AS $$
BEGIN
    RETURN current_setting('app.current_user_id', TRUE)::INTEGER;
EXCEPTION
    WHEN OTHERS THEN
        RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Function to check if user owns account
CREATE OR REPLACE FUNCTION user_owns_account(p_account_id INTEGER)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM accounts 
        WHERE account_id = p_account_id 
        AND user_id = get_current_user_id()
    );
END;
$$ LANGUAGE plpgsql;

-- Function to validate account balance constraints
CREATE OR REPLACE FUNCTION validate_account_balance(
    p_account_id INTEGER,
    p_new_balance DECIMAL(15,2)
)
RETURNS BOOLEAN AS $$
DECLARE
    v_allows_negative BOOLEAN;
BEGIN
    SELECT at.allows_negative_balance INTO v_allows_negative
    FROM accounts a
    JOIN account_types at ON a.type_id = at.type_id
    WHERE a.account_id = p_account_id;
    
    IF v_allows_negative = FALSE AND p_new_balance < 0 THEN
        RETURN FALSE;
    END IF;
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- BUSINESS RULE FUNCTIONS
-- =====================================================

-- Function to check transaction category type compatibility
CREATE OR REPLACE FUNCTION validate_transaction_category(
    p_transaction_type VARCHAR(10),
    p_category_id INTEGER
)
RETURNS BOOLEAN AS $$
DECLARE
    v_category_type VARCHAR(10);
BEGIN
    SELECT category_type INTO v_category_type
    FROM categories
    WHERE category_id = p_category_id;
    
    RETURN v_category_type = p_transaction_type;
END;
$$ LANGUAGE plpgsql;

-- Function to check if budget allocation total exceeds budget limit
CREATE OR REPLACE FUNCTION validate_budget_allocation(
    p_budget_id INTEGER,
    p_new_allocation DECIMAL(15,2),
    p_exclude_category_id INTEGER DEFAULT NULL
)
RETURNS BOOLEAN AS $$
DECLARE
    v_total_budget DECIMAL(15,2);
    v_current_allocated DECIMAL(15,2);
BEGIN
    -- Get total budget amount
    SELECT total_budget INTO v_total_budget
    FROM budgets
    WHERE budget_id = p_budget_id;
    
    -- Calculate current allocated amount (excluding specified category if updating)
    SELECT COALESCE(SUM(allocated_amount), 0) INTO v_current_allocated
    FROM budget_categories
    WHERE budget_id = p_budget_id
    AND (p_exclude_category_id IS NULL OR category_id != p_exclude_category_id);
    
    -- Check if new total would exceed budget
    RETURN (v_current_allocated + p_new_allocation) <= v_total_budget;
END;
$$ LANGUAGE plpgsql;

-- Function to validate transfer between user's accounts
CREATE OR REPLACE FUNCTION validate_transfer_accounts(
    p_from_account_id INTEGER,
    p_to_account_id INTEGER
)
RETURNS BOOLEAN AS $$
DECLARE
    v_user_id INTEGER := get_current_user_id();
BEGIN
    -- Check that both accounts belong to the current user
    RETURN (
        SELECT COUNT(*) = 2
        FROM accounts
        WHERE account_id IN (p_from_account_id, p_to_account_id)
        AND user_id = v_user_id
        AND is_active = TRUE
    );
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- DATA INTEGRITY TRIGGERS
-- =====================================================

-- Trigger function to validate transactions
CREATE OR REPLACE FUNCTION trigger_validate_transaction()
RETURNS TRIGGER AS $$
BEGIN
    -- Ensure transaction type matches category type
    IF NOT validate_transaction_category(NEW.transaction_type, NEW.category_id) THEN
        RAISE EXCEPTION 'Transaction type % does not match category type for category ID %', 
            NEW.transaction_type, NEW.category_id;
    END IF;
    
    -- Ensure user owns the account
    IF NOT user_owns_account(NEW.account_id) THEN
        RAISE EXCEPTION 'User does not own account ID %', NEW.account_id;
    END IF;
    
    -- Set modified date on updates
    IF TG_OP = 'UPDATE' THEN
        NEW.modified_date = current_timestamp_utc();
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger function to validate budget categories
CREATE OR REPLACE FUNCTION trigger_validate_budget_category()
RETURNS TRIGGER AS $$
DECLARE
    v_exclude_category_id INTEGER := NULL;
BEGIN
    -- For updates, exclude the current category from validation
    IF TG_OP = 'UPDATE' THEN
        v_exclude_category_id := OLD.category_id;
    END IF;
    
    -- Validate budget allocation doesn't exceed total budget
    IF NOT validate_budget_allocation(NEW.budget_id, NEW.allocated_amount, v_exclude_category_id) THEN
        RAISE EXCEPTION 'Budget allocation would exceed total budget amount';
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger function to validate transfers
CREATE OR REPLACE FUNCTION trigger_validate_transfer()
RETURNS TRIGGER AS $$
BEGIN
    -- Validate that both accounts belong to the current user
    IF NOT validate_transfer_accounts(NEW.from_account_id, NEW.to_account_id) THEN
        RAISE EXCEPTION 'Transfer accounts must belong to the current user and be active';
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create triggers
CREATE TRIGGER trig_validate_transaction
    BEFORE INSERT OR UPDATE ON transactions
    FOR EACH ROW
    EXECUTE FUNCTION trigger_validate_transaction();

CREATE TRIGGER trig_validate_budget_category
    BEFORE INSERT OR UPDATE ON budget_categories
    FOR EACH ROW
    EXECUTE FUNCTION trigger_validate_budget_category();

CREATE TRIGGER trig_validate_transfer
    BEFORE INSERT OR UPDATE ON transfers
    FOR EACH ROW
    EXECUTE FUNCTION trigger_validate_transfer();

-- =====================================================
-- AUDIT TRIGGER FUNCTION
-- =====================================================

-- Generic audit function for tracking changes
CREATE OR REPLACE FUNCTION trigger_audit_log()
RETURNS TRIGGER AS $$
DECLARE
    v_record_id INTEGER;
    v_user_id INTEGER := get_current_user_id();
BEGIN
    -- Determine record ID based on table structure
    IF TG_TABLE_NAME = 'users' THEN
        v_record_id := COALESCE(NEW.user_id, OLD.user_id);
    ELSIF TG_TABLE_NAME = 'accounts' THEN
        v_record_id := COALESCE(NEW.account_id, OLD.account_id);
    ELSIF TG_TABLE_NAME = 'transactions' THEN
        v_record_id := COALESCE(NEW.transaction_id, OLD.transaction_id);
    ELSE
        v_record_id := 0; -- Default for other tables
    END IF;

    IF TG_OP = 'DELETE' THEN
        INSERT INTO audit_log (table_name, operation, record_id, user_id, old_values)
        VALUES (
            TG_TABLE_NAME,
            TG_OP,
            v_record_id,
            v_user_id,
            to_jsonb(OLD)
        );
        RETURN OLD;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO audit_log (table_name, operation, record_id, user_id, old_values, new_values)
        VALUES (
            TG_TABLE_NAME,
            TG_OP,
            v_record_id,
            v_user_id,
            to_jsonb(OLD),
            to_jsonb(NEW)
        );
        RETURN NEW;
    ELSIF TG_OP = 'INSERT' THEN
        INSERT INTO audit_log (table_name, operation, record_id, user_id, new_values)
        VALUES (
            TG_TABLE_NAME,
            TG_OP,
            v_record_id,
            v_user_id,
            to_jsonb(NEW)
        );
        RETURN NEW;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- SECURITY ROLES AND PERMISSIONS
-- =====================================================

-- Create application role
CREATE ROLE finance_app_role;

-- Grant necessary permissions to application role
GRANT USAGE ON SCHEMA finance TO finance_app_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA finance TO finance_app_role;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA finance TO finance_app_role;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA finance TO finance_app_role;

-- Create read-only reporting role
CREATE ROLE finance_readonly_role;
GRANT USAGE ON SCHEMA finance TO finance_readonly_role;
GRANT SELECT ON ALL TABLES IN SCHEMA finance TO finance_readonly_role;
GRANT EXECUTE ON FUNCTION get_current_user_id() TO finance_readonly_role;

-- Set default privileges for future objects
ALTER DEFAULT PRIVILEGES IN SCHEMA finance 
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO finance_app_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA finance 
    GRANT USAGE, SELECT ON SEQUENCES TO finance_app_role;
ALTER DEFAULT PRIVILEGES IN SCHEMA finance 
    GRANT EXECUTE ON FUNCTIONS TO finance_app_role;

ALTER DEFAULT PRIVILEGES IN SCHEMA finance 
    GRANT SELECT ON TABLES TO finance_readonly_role;

-- =====================================================
-- COMMENTS ON SECURITY OBJECTS
-- =====================================================

COMMENT ON FUNCTION set_current_user_context(INTEGER) IS 'Sets the current user context for row-level security';
COMMENT ON FUNCTION get_current_user_id() IS 'Returns the current user ID from session context';
COMMENT ON FUNCTION user_owns_account(INTEGER) IS 'Checks if the current user owns the specified account';
COMMENT ON FUNCTION validate_account_balance(INTEGER, DECIMAL) IS 'Validates account balance against account type rules';
COMMENT ON FUNCTION validate_transaction_category(VARCHAR, INTEGER) IS 'Ensures transaction type matches category type';
COMMENT ON FUNCTION validate_budget_allocation(INTEGER, DECIMAL, INTEGER) IS 'Validates budget allocation does not exceed total budget';
COMMENT ON FUNCTION validate_transfer_accounts(INTEGER, INTEGER) IS 'Validates transfer accounts belong to current user';
COMMENT ON FUNCTION trigger_audit_log() IS 'Generic audit trigger function for tracking data changes';

-- =====================================================
-- CONSTRAINTS SETUP COMPLETED
-- =====================================================
-- All constraints, security policies, and business rules are now in place!
-- Your Personal Finance Tracker database is fully configured.
-- =====================================================