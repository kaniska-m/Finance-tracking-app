-- =====================================================
-- Personal Finance Tracker - Balance Calculation Triggers
-- =====================================================
-- This script creates triggers for automatic balance calculations,
-- data consistency maintenance, and business rule enforcement
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- =====================================================
-- BALANCE UPDATE TRIGGER FUNCTIONS
-- =====================================================

-- Trigger function to update account balance when transactions change
CREATE OR REPLACE FUNCTION trigger_update_account_balance()
RETURNS TRIGGER AS $$
DECLARE
    v_account_id INTEGER;
    v_user_id INTEGER;
BEGIN
    -- Determine which account(s) to update based on operation
    IF TG_OP = 'DELETE' THEN
        v_account_id := OLD.account_id;
    ELSE
        v_account_id := NEW.account_id;
        
        -- If account changed in update, update both old and new accounts
        IF TG_OP = 'UPDATE' AND OLD.account_id != NEW.account_id THEN
            PERFORM refresh_account_balance(OLD.account_id);
        END IF;
    END IF;
    
    -- Update account balance
    PERFORM refresh_account_balance(v_account_id);
    
    -- Update budget spent amounts if this is an expense transaction
    IF TG_OP = 'DELETE' THEN
        SELECT user_id INTO v_user_id FROM accounts WHERE account_id = OLD.account_id;
        IF OLD.transaction_type = 'EXPENSE' THEN
            PERFORM update_budget_spent_amounts(v_user_id, OLD.category_id, OLD.transaction_date);
        END IF;
        RETURN OLD;
    ELSE
        SELECT user_id INTO v_user_id FROM accounts WHERE account_id = NEW.account_id;
        IF NEW.transaction_type = 'EXPENSE' THEN
            PERFORM update_budget_spent_amounts(v_user_id, NEW.category_id, NEW.transaction_date);
        END IF;
        
        -- Also update old category if category changed in update
        IF TG_OP = 'UPDATE' AND OLD.category_id != NEW.category_id AND OLD.transaction_type = 'EXPENSE' THEN
            PERFORM update_budget_spent_amounts(v_user_id, OLD.category_id, OLD.transaction_date);
        END IF;
        
        RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Trigger function to update account balances when transfers change
CREATE OR REPLACE FUNCTION trigger_update_transfer_balances()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        -- Update both accounts involved in the deleted transfer
        PERFORM refresh_account_balance(OLD.from_account_id);
        PERFORM refresh_account_balance(OLD.to_account_id);
        RETURN OLD;
    ELSE
        -- Update both accounts involved in the transfer
        PERFORM refresh_account_balance(NEW.from_account_id);
        PERFORM refresh_account_balance(NEW.to_account_id);
        
        -- If accounts changed in update, update old accounts too
        IF TG_OP = 'UPDATE' THEN
            IF OLD.from_account_id != NEW.from_account_id THEN
                PERFORM refresh_account_balance(OLD.from_account_id);
            END IF;
            IF OLD.to_account_id != NEW.to_account_id THEN
                PERFORM refresh_account_balance(OLD.to_account_id);
            END IF;
        END IF;
        
        RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Trigger function to validate and update budget category spent amounts
CREATE OR REPLACE FUNCTION trigger_update_budget_category_spent()
RETURNS TRIGGER AS $$
DECLARE
    v_user_id INTEGER;
BEGIN
    -- Get user_id from budget
    SELECT user_id INTO v_user_id FROM budgets WHERE budget_id = NEW.budget_id;
    
    -- Refresh spent amount for this budget category
    PERFORM refresh_budget_category_spent_amount(NEW.budget_category_id);
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- RECURRING TRANSACTION PROCESSING
-- =====================================================

-- Function to process due recurring transactions
CREATE OR REPLACE FUNCTION process_due_recurring_transactions()
RETURNS INTEGER AS $$
DECLARE
    v_recurring_record RECORD;
    v_transaction_id INTEGER;
    v_next_due_date DATE;
    v_processed_count INTEGER := 0;
BEGIN
    -- Process all due recurring transactions
    FOR v_recurring_record IN
        SELECT * FROM recurring_transactions 
        WHERE is_active = TRUE 
        AND next_due_date <= CURRENT_DATE
        AND (end_date IS NULL OR next_due_date <= end_date)
    LOOP
        -- Create transaction from recurring template
        SELECT create_transaction(
            v_recurring_record.account_id,
            v_recurring_record.category_id,
            v_recurring_record.transaction_type,
            v_recurring_record.amount,
            v_recurring_record.description,
            v_recurring_record.next_due_date,
            'RECURRING-' || v_recurring_record.recurring_id,
            'Auto-generated from recurring transaction: ' || COALESCE(v_recurring_record.notes, '')
        ) INTO v_transaction_id;
        
        -- Mark transaction as recurring
        UPDATE transactions 
        SET is_recurring = TRUE 
        WHERE transaction_id = v_transaction_id;
        
        -- Calculate next due date based on frequency
        v_next_due_date := calculate_next_due_date(
            v_recurring_record.next_due_date,
            v_recurring_record.frequency
        );
        
        -- Update recurring transaction record
        UPDATE recurring_transactions 
        SET 
            next_due_date = v_next_due_date,
            last_processed_date = v_recurring_record.next_due_date
        WHERE recurring_id = v_recurring_record.recurring_id;
        
        -- Check if we've reached the end date
        IF v_recurring_record.end_date IS NOT NULL AND v_next_due_date > v_recurring_record.end_date THEN
            UPDATE recurring_transactions 
            SET is_active = FALSE 
            WHERE recurring_id = v_recurring_record.recurring_id;
        END IF;
        
        v_processed_count := v_processed_count + 1;
    END LOOP;
    
    RETURN v_processed_count;
END;
$$ LANGUAGE plpgsql;

-- Function to calculate next due date based on frequency
CREATE OR REPLACE FUNCTION calculate_next_due_date(
    p_current_date DATE,
    p_frequency VARCHAR(20)
)
RETURNS DATE AS $$
BEGIN
    CASE p_frequency
        WHEN 'DAILY' THEN
            RETURN p_current_date + INTERVAL '1 day';
        WHEN 'WEEKLY' THEN
            RETURN p_current_date + INTERVAL '1 week';
        WHEN 'BI_WEEKLY' THEN
            RETURN p_current_date + INTERVAL '2 weeks';
        WHEN 'MONTHLY' THEN
            RETURN p_current_date + INTERVAL '1 month';
        WHEN 'QUARTERLY' THEN
            RETURN p_current_date + INTERVAL '3 months';
        WHEN 'SEMI_ANNUAL' THEN
            RETURN p_current_date + INTERVAL '6 months';
        WHEN 'YEARLY' THEN
            RETURN p_current_date + INTERVAL '1 year';
        ELSE
            RAISE EXCEPTION 'Invalid frequency: %', p_frequency;
    END CASE;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- DATA INTEGRITY AND VALIDATION TRIGGERS
-- =====================================================

-- Trigger function to prevent deletion of system categories
CREATE OR REPLACE FUNCTION trigger_protect_system_categories()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.is_system = TRUE THEN
        RAISE EXCEPTION 'Cannot delete system categories';
    END IF;
    
    -- Check if category has child categories
    IF EXISTS (SELECT 1 FROM categories WHERE parent_category_id = OLD.category_id) THEN
        RAISE EXCEPTION 'Cannot delete category with subcategories';
    END IF;
    
    -- Check if category is used in transactions
    IF EXISTS (SELECT 1 FROM transactions WHERE category_id = OLD.category_id) THEN
        RAISE EXCEPTION 'Cannot delete category that has transactions. Deactivate it instead.';
    END IF;
    
    -- Check if category is used in budgets
    IF EXISTS (SELECT 1 FROM budget_categories WHERE category_id = OLD.category_id) THEN
        RAISE EXCEPTION 'Cannot delete category that is used in budgets. Deactivate it instead.';
    END IF;
    
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

-- Trigger function to prevent deletion of accounts with transactions
CREATE OR REPLACE FUNCTION trigger_protect_accounts_with_data()
RETURNS TRIGGER AS $$
BEGIN
    -- Check if account has transactions
    IF EXISTS (SELECT 1 FROM transactions WHERE account_id = OLD.account_id) THEN
        RAISE EXCEPTION 'Cannot delete account with transactions. Deactivate it instead.';
    END IF;
    
    -- Check if account has transfers
    IF EXISTS (
        SELECT 1 FROM transfers 
        WHERE from_account_id = OLD.account_id OR to_account_id = OLD.account_id
    ) THEN
        RAISE EXCEPTION 'Cannot delete account with transfers. Deactivate it instead.';
    END IF;
    
    -- Check if account has recurring transactions
    IF EXISTS (SELECT 1 FROM recurring_transactions WHERE account_id = OLD.account_id) THEN
        RAISE EXCEPTION 'Cannot delete account with recurring transactions. Deactivate it instead.';
    END IF;
    
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

-- Trigger function to cascade account deactivation
CREATE OR REPLACE FUNCTION trigger_cascade_account_deactivation()
RETURNS TRIGGER AS $$
BEGIN
    -- If account is being deactivated, deactivate related recurring transactions
    IF OLD.is_active = TRUE AND NEW.is_active = FALSE THEN
        UPDATE recurring_transactions 
        SET is_active = FALSE
        WHERE account_id = NEW.account_id AND is_active = TRUE;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger function to maintain audit trail
CREATE OR REPLACE FUNCTION trigger_maintain_audit_trail()
RETURNS TRIGGER AS $$
DECLARE
    v_user_id INTEGER;
    v_record_id INTEGER;
BEGIN
    -- Determine record ID and user ID based on table
    CASE TG_TABLE_NAME
        WHEN 'transactions' THEN
            IF TG_OP = 'DELETE' THEN
                SELECT user_id INTO v_user_id FROM accounts WHERE account_id = OLD.account_id;
                v_record_id := OLD.transaction_id;
            ELSE
                SELECT user_id INTO v_user_id FROM accounts WHERE account_id = NEW.account_id;
                v_record_id := NEW.transaction_id;
            END IF;
        WHEN 'accounts' THEN
            v_user_id := COALESCE(NEW.user_id, OLD.user_id);
            v_record_id := COALESCE(NEW.account_id, OLD.account_id);
        WHEN 'budgets' THEN
            v_user_id := COALESCE(NEW.user_id, OLD.user_id);
            v_record_id := COALESCE(NEW.budget_id, OLD.budget_id);
        WHEN 'budget_categories' THEN
            IF TG_OP = 'DELETE' THEN
                SELECT user_id INTO v_user_id FROM budgets WHERE budget_id = OLD.budget_id;
                v_record_id := OLD.budget_category_id;
            ELSE
                SELECT user_id INTO v_user_id FROM budgets WHERE budget_id = NEW.budget_id;
                v_record_id := NEW.budget_category_id;
            END IF;
        WHEN 'transfers' THEN
            IF TG_OP = 'DELETE' THEN
                SELECT user_id INTO v_user_id FROM accounts WHERE account_id = OLD.from_account_id;
                v_record_id := OLD.transfer_id;
            ELSE
                SELECT user_id INTO v_user_id FROM accounts WHERE account_id = NEW.from_account_id;
                v_record_id := NEW.transfer_id;
            END IF;
        ELSE
            v_user_id := get_current_user_id();
            v_record_id := 0;
    END CASE;
    
    -- Insert audit record
    IF TG_OP = 'DELETE' THEN
        INSERT INTO audit_log (table_name, operation, record_id, user_id, old_values)
        VALUES (TG_TABLE_NAME, TG_OP, v_record_id, v_user_id, to_jsonb(OLD));
        RETURN OLD;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO audit_log (table_name, operation, record_id, user_id, old_values, new_values)
        VALUES (TG_TABLE_NAME, TG_OP, v_record_id, v_user_id, to_jsonb(OLD), to_jsonb(NEW));
        RETURN NEW;
    ELSIF TG_OP = 'INSERT' THEN
        INSERT INTO audit_log (table_name, operation, record_id, user_id, new_values)
        VALUES (TG_TABLE_NAME, TG_OP, v_record_id, v_user_id, to_jsonb(NEW));
        RETURN NEW;
    END IF;
    
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- CREATE TRIGGERS
-- =====================================================

-- Balance update triggers
CREATE TRIGGER trig_transactions_update_balance
    AFTER INSERT OR UPDATE OR DELETE ON transactions
    FOR EACH ROW
    EXECUTE FUNCTION trigger_update_account_balance();

CREATE TRIGGER trig_transfers_update_balance
    AFTER INSERT OR UPDATE OR DELETE ON transfers
    FOR EACH ROW
    EXECUTE FUNCTION trigger_update_transfer_balances();

-- Budget tracking triggers
CREATE TRIGGER trig_budget_categories_update_spent
    AFTER INSERT ON budget_categories
    FOR EACH ROW
    EXECUTE FUNCTION trigger_update_budget_category_spent();

-- Data protection triggers
CREATE TRIGGER trig_categories_protect_system
    BEFORE DELETE ON categories
    FOR EACH ROW
    EXECUTE FUNCTION trigger_protect_system_categories();

CREATE TRIGGER trig_accounts_protect_data
    BEFORE DELETE ON accounts
    FOR EACH ROW
    EXECUTE FUNCTION trigger_protect_accounts_with_data();

CREATE TRIGGER trig_accounts_cascade_deactivation
    AFTER UPDATE ON accounts
    FOR EACH ROW
    EXECUTE FUNCTION trigger_cascade_account_deactivation();

-- Audit trail triggers
CREATE TRIGGER trig_transactions_audit
    AFTER INSERT OR UPDATE OR DELETE ON transactions
    FOR EACH ROW
    EXECUTE FUNCTION trigger_maintain_audit_trail();

CREATE TRIGGER trig_accounts_audit
    AFTER INSERT OR UPDATE OR DELETE ON accounts
    FOR EACH ROW
    EXECUTE FUNCTION trigger_maintain_audit_trail();

CREATE TRIGGER trig_budgets_audit
    AFTER INSERT OR UPDATE OR DELETE ON budgets
    FOR EACH ROW
    EXECUTE FUNCTION trigger_maintain_audit_trail();

CREATE TRIGGER trig_budget_categories_audit
    AFTER INSERT OR UPDATE OR DELETE ON budget_categories
    FOR EACH ROW
    EXECUTE FUNCTION trigger_maintain_audit_trail();

CREATE TRIGGER trig_transfers_audit
    AFTER INSERT OR UPDATE OR DELETE ON transfers
    FOR EACH ROW
    EXECUTE FUNCTION trigger_maintain_audit_trail();

-- =====================================================
-- AUTOMATED MAINTENANCE PROCEDURES
-- =====================================================

-- Function to perform daily maintenance tasks
CREATE OR REPLACE FUNCTION perform_daily_maintenance()
RETURNS TEXT AS $$
DECLARE
    v_processed_count INTEGER;
    v_result TEXT := '';
BEGIN
    -- Process due recurring transactions
    v_processed_count := process_due_recurring_transactions();
    v_result := v_result || 'Processed ' || v_processed_count || ' recurring transactions. ';
    
    -- Update statistics for query planner
    ANALYZE transactions;
    ANALYZE accounts;
    ANALYZE budget_categories;
    v_result := v_result || 'Updated table statistics. ';
    
    -- Clean up old audit logs (older than 2 years)
    DELETE FROM audit_log WHERE timestamp < CURRENT_DATE - INTERVAL '2 years';
    GET DIAGNOSTICS v_processed_count = ROW_COUNT;
    v_result := v_result || 'Cleaned up ' || v_processed_count || ' old audit records. ';
    
    RETURN v_result || 'Daily maintenance completed at ' || current_timestamp_utc();
END;
$$ LANGUAGE plpgsql;

-- Function to recalculate all account balances (for maintenance)
CREATE OR REPLACE FUNCTION recalculate_all_balances()
RETURNS TEXT AS $$
DECLARE
    v_account_record RECORD;
    v_updated_count INTEGER := 0;
    v_balance_diff DECIMAL(15,2);
BEGIN
    FOR v_account_record IN 
        SELECT account_id, current_balance FROM accounts WHERE is_active = TRUE
    LOOP
        -- Recalculate and update balance
        PERFORM refresh_account_balance(v_account_record.account_id);
        v_updated_count := v_updated_count + 1;
    END LOOP;
    
    RETURN 'Recalculated balances for ' || v_updated_count || ' accounts at ' || current_timestamp_utc();
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to refresh all budget spent amounts
CREATE OR REPLACE FUNCTION refresh_all_budget_spent_amounts()
RETURNS TEXT AS $$
DECLARE
    v_budget_record RECORD;
    v_updated_count INTEGER := 0;
BEGIN
    FOR v_budget_record IN 
        SELECT budget_id FROM budgets WHERE is_active = TRUE
    LOOP
        PERFORM refresh_budget_spent_amounts(v_budget_record.budget_id);
        v_updated_count := v_updated_count + 1;
    END LOOP;
    
    RETURN 'Refreshed spent amounts for ' || v_updated_count || ' budgets at ' || current_timestamp_utc();
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- MONITORING AND ALERTING FUNCTIONS
-- =====================================================

-- Function to check for data inconsistencies
CREATE OR REPLACE FUNCTION check_data_consistency()
RETURNS TABLE(
    issue_type TEXT,
    issue_description TEXT,
    affected_records INTEGER,
    severity TEXT
) AS $$
BEGIN
    -- Check for accounts with incorrect balances
    RETURN QUERY
    SELECT 
        'Balance Mismatch'::TEXT as issue_type,
        'Accounts with calculated balance different from stored balance'::TEXT as issue_description,
        COUNT(*)::INTEGER as affected_records,
        'HIGH'::TEXT as severity
    FROM accounts a
    WHERE a.is_active = TRUE 
    AND ABS(a.current_balance - calculate_account_balance(a.account_id)) > 0.01
    HAVING COUNT(*) > 0;
    
    -- Check for budget categories with incorrect spent amounts
    RETURN QUERY
    SELECT 
        'Budget Tracking Error'::TEXT as issue_type,
        'Budget categories with incorrect spent amounts'::TEXT as issue_description,
        COUNT(*)::INTEGER as affected_records,
        'MEDIUM'::TEXT as severity
    FROM budget_categories bc
    JOIN budgets b ON bc.budget_id = b.budget_id
    WHERE b.is_active = TRUE
    AND ABS(bc.spent_amount - (
        SELECT COALESCE(SUM(t.amount), 0)
        FROM transactions t
        JOIN accounts a ON t.account_id = a.account_id
        WHERE a.user_id = b.user_id
        AND t.category_id = bc.category_id
        AND t.transaction_type = 'EXPENSE'
        AND t.transaction_date >= b.start_date
        AND t.transaction_date <= b.end_date
    )) > 0.01
    HAVING COUNT(*) > 0;
    
    -- Check for orphaned records
    RETURN QUERY
    SELECT 
        'Orphaned Records'::TEXT as issue_type,
        'Transactions with invalid account references'::TEXT as issue_description,
        COUNT(*)::INTEGER as affected_records,
        'HIGH'::TEXT as severity
    FROM transactions t
    WHERE NOT EXISTS (SELECT 1 FROM accounts a WHERE a.account_id = t.account_id)
    HAVING COUNT(*) > 0;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- COMMENTS
-- =====================================================

COMMENT ON FUNCTION trigger_update_account_balance() IS 'Automatically updates account balances when transactions change';
COMMENT ON FUNCTION trigger_update_transfer_balances() IS 'Automatically updates account balances when transfers change';
COMMENT ON FUNCTION trigger_update_budget_category_spent() IS 'Updates budget category spent amounts';
COMMENT ON FUNCTION process_due_recurring_transactions() IS 'Processes all due recurring transactions and creates actual transactions';
COMMENT ON FUNCTION calculate_next_due_date(DATE, VARCHAR) IS 'Calculates next due date based on frequency pattern';
COMMENT ON FUNCTION trigger_protect_system_categories() IS 'Prevents deletion of system categories and categories with dependencies';
COMMENT ON FUNCTION trigger_protect_accounts_with_data() IS 'Prevents deletion of accounts that have associated data';
COMMENT ON FUNCTION trigger_cascade_account_deactivation() IS 'Cascades account deactivation to related recurring transactions';
COMMENT ON FUNCTION trigger_maintain_audit_trail() IS 'Maintains audit trail for all data changes';
COMMENT ON FUNCTION perform_daily_maintenance() IS 'Performs automated daily maintenance tasks';
COMMENT ON FUNCTION recalculate_all_balances() IS 'Recalculates all account balances for maintenance purposes';
COMMENT ON FUNCTION refresh_all_budget_spent_amounts() IS 'Refreshes spent amounts for all active budgets';
COMMENT ON FUNCTION check_data_consistency() IS 'Checks for data inconsistencies and reports issues';