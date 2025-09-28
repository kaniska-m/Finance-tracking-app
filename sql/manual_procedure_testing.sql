-- =====================================================
-- MANUAL PROCEDURE AND TRIGGER TESTING TEMPLATES
-- Personal Finance Tracker Database  
-- =====================================================
-- Use these templates to manually test your stored procedures,
-- triggers, and business logic. Copy and modify as needed.
-- =====================================================

-- Set search path
SET search_path TO finance, public;

\echo '================================================='
\echo 'MANUAL PROCEDURE & TRIGGER TESTING TEMPLATES'
\echo '================================================='

-- =====================================================
-- TESTING STORED PROCEDURES
-- =====================================================

\echo ''
\echo '=== TESTING STORED PROCEDURES ==='

-- 1. Test User Registration
\echo ''
\echo '--- Testing User Registration ---'
-- First, check existing users
SELECT COUNT(*) as users_before FROM users;

-- Test user registration (modify values as needed)
-- SELECT register_user('testuser123', 'test@example.com', 'securepassword123', 'John', 'Doe');

-- Check if user was created
-- SELECT * FROM users WHERE username = 'testuser123';

-- 2. Test Account Creation
\echo ''
\echo '--- Testing Account Creation ---'
-- Check existing accounts for a user (replace user_id)
-- SELECT * FROM accounts WHERE user_id = 1;

-- Test account creation (modify values as needed)
-- SELECT create_account(1, 1, 'My Test Checking Account', '****1234', 'Test Bank', 1000.00, 'Test account for manual testing');

-- Verify account was created
-- SELECT * FROM accounts WHERE account_name = 'My Test Checking Account';

-- 3. Test Transaction Creation
\echo ''
\echo '--- Testing Transaction Creation ---'
-- Check existing transactions for an account
-- SELECT COUNT(*) as transactions_before FROM transactions WHERE account_id = 1;

-- Test income transaction (modify values as needed)
-- SELECT create_transaction(1, 1, 'INCOME', 500.00, 'Test salary payment', CURRENT_DATE, 'TEST001', 'Manual test transaction');

-- Test expense transaction
-- SELECT create_transaction(1, 8, 'EXPENSE', 150.00, 'Test grocery purchase', CURRENT_DATE, 'TEST002', 'Manual test expense');

-- Check transactions were created
-- SELECT * FROM transactions WHERE reference_number LIKE 'TEST%' ORDER BY created_date DESC;

-- 4. Test Account Balance Calculation
\echo ''
\echo '--- Testing Account Balance Calculation ---'
-- Check current balance vs calculated balance for an account
-- SELECT 
--     account_id,
--     current_balance,
--     calculate_account_balance(account_id) as calculated_balance,
--     ABS(current_balance - calculate_account_balance(account_id)) as difference
-- FROM accounts 
-- WHERE account_id = 1;

-- Refresh account balance manually
-- SELECT refresh_account_balance(1);

-- 5. Test Budget Creation and Management
\echo ''
\echo '--- Testing Budget Creation ---'
-- Test budget creation (modify values as needed)
-- SELECT create_budget(1, 'Test Monthly Budget', 'MONTHLY', CURRENT_DATE, CURRENT_DATE + INTERVAL '1 month', 2000.00, 'Manual test budget');

-- Check budget was created
-- SELECT * FROM budgets WHERE budget_name = 'Test Monthly Budget';

-- Test budget category allocation
-- SELECT add_budget_category(1, 8, 300.00, 'Groceries budget allocation');

-- Check budget category
-- SELECT * FROM budget_categories WHERE budget_id = 1 AND category_id = 8;

-- 6. Test Transfer Creation
\echo ''
\echo '--- Testing Transfer Creation ---'
-- Test transfer between accounts (modify account IDs as needed)
-- SELECT create_transfer(1, 2, 200.00, CURRENT_DATE, 'Test transfer between accounts', 2.50, 'Manual test transfer');

-- Check transfer was created
-- SELECT * FROM transfers WHERE description = 'Test transfer between accounts';

-- =====================================================
-- TESTING TRIGGERS
-- =====================================================

\echo ''
\echo '=== TESTING TRIGGERS ==='

-- 1. Test Balance Update Triggers
\echo ''
\echo '--- Testing Balance Update Triggers ---'

-- Get account balance before transaction
-- SELECT account_id, current_balance FROM accounts WHERE account_id = 1;

-- Insert a transaction manually (this should trigger balance update)
-- INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date)
-- VALUES (1, 8, 'EXPENSE', 50.00, 'Manual trigger test', CURRENT_DATE);

-- Check balance after transaction (should be automatically updated)
-- SELECT account_id, current_balance FROM accounts WHERE account_id = 1;

-- 2. Test Transfer Balance Triggers  
\echo ''
\echo '--- Testing Transfer Balance Triggers ---'

-- Get balances before transfer
-- SELECT account_id, account_name, current_balance 
-- FROM accounts WHERE account_id IN (1, 2);

-- Insert transfer manually (this should trigger balance updates)
-- INSERT INTO transfers (from_account_id, to_account_id, amount, transfer_date, description)
-- VALUES (1, 2, 100.00, CURRENT_DATE, 'Manual transfer trigger test');

-- Check balances after transfer
-- SELECT account_id, account_name, current_balance 
-- FROM accounts WHERE account_id IN (1, 2);

-- 3. Test Audit Trail Triggers
\echo ''
\echo '--- Testing Audit Trail Triggers ---'

-- Check audit log count before
-- SELECT COUNT(*) as audit_entries_before FROM audit_log WHERE table_name = 'transactions';

-- Update a transaction (this should create audit entry)
-- UPDATE transactions 
-- SET amount = 75.00, description = 'Updated manual trigger test'
-- WHERE description = 'Manual trigger test';

-- Check audit log after update
-- SELECT * FROM audit_log 
-- WHERE table_name = 'transactions' 
-- ORDER BY timestamp DESC LIMIT 5;

-- 4. Test Data Protection Triggers
\echo ''
\echo '--- Testing Data Protection Triggers ---'

-- Try to delete a system category (this should fail)
-- DELETE FROM categories WHERE is_system = TRUE AND category_id = 1;

-- Try to delete an account with transactions (this should fail)  
-- DELETE FROM accounts WHERE account_id = 1;

-- 5. Test Budget Update Triggers
\echo ''
\echo '--- Testing Budget Update Triggers ---'

-- Check budget category spent amount before
-- SELECT allocated_amount, spent_amount FROM budget_categories WHERE budget_category_id = 1;

-- Add an expense transaction in the budget category
-- INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date)
-- VALUES (1, 8, 'EXPENSE', 25.00, 'Budget trigger test', CURRENT_DATE);

-- Check budget category spent amount after (should be automatically updated)
-- SELECT allocated_amount, spent_amount FROM budget_categories WHERE budget_category_id = 1;

-- =====================================================
-- TESTING BUSINESS RULES
-- =====================================================

\echo ''
\echo '=== TESTING BUSINESS RULES ==='

-- 1. Test Negative Balance Rules
\echo ''
\echo '--- Testing Negative Balance Rules ---'

-- Try to create transaction that would make checking account negative (should be prevented by balance trigger)
-- SELECT current_balance FROM accounts WHERE account_id = 1 AND type_id IN (SELECT type_id FROM account_types WHERE allows_negative_balance = FALSE);
-- INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date)
-- VALUES (1, 8, 'EXPENSE', 99999.00, 'Large expense test', CURRENT_DATE);

-- 2. Test Category Hierarchy Rules
\echo ''
\echo '--- Testing Category Hierarchy Rules ---'

-- Check category relationships
-- SELECT 
--     c1.category_name as parent_category,
--     c2.category_name as child_category
-- FROM categories c1
-- RIGHT JOIN categories c2 ON c1.category_id = c2.parent_category_id
-- WHERE c2.parent_category_id IS NOT NULL;

-- 3. Test Date Validation Rules
\echo ''
\echo '--- Testing Date Validation Rules ---'

-- Try to create transaction with future date (should be allowed within 1 day)
-- INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date)
-- VALUES (1, 8, 'EXPENSE', 10.00, 'Future date test', CURRENT_DATE + INTERVAL '1 day');

-- Try to create account with future opening date (should fail)
-- INSERT INTO accounts (user_id, type_id, account_name, date_opened)
-- VALUES (1, 1, 'Future Account Test', CURRENT_DATE + INTERVAL '2 days');

-- =====================================================
-- TESTING DATA CONSISTENCY
-- =====================================================

\echo ''
\echo '=== TESTING DATA CONSISTENCY ==='

-- Run the built-in consistency check function
-- SELECT * FROM check_data_consistency();

-- Manual consistency checks
\echo ''
\echo '--- Manual Consistency Checks ---'

-- Check for accounts with balance mismatches
-- SELECT 
--     a.account_id,
--     a.account_name,
--     a.current_balance as stored_balance,
--     calculate_account_balance(a.account_id) as calculated_balance,
--     ABS(a.current_balance - calculate_account_balance(a.account_id)) as difference
-- FROM accounts a
-- WHERE ABS(a.current_balance - calculate_account_balance(a.account_id)) > 0.01;

-- Check for budget categories with incorrect spent amounts
-- SELECT 
--     bc.budget_category_id,
--     bc.allocated_amount,
--     bc.spent_amount as stored_spent,
--     (SELECT COALESCE(SUM(t.amount), 0)
--      FROM transactions t
--      JOIN accounts a ON t.account_id = a.account_id  
--      JOIN budgets b ON bc.budget_id = b.budget_id
--      WHERE a.user_id = b.user_id
--      AND t.category_id = bc.category_id
--      AND t.transaction_type = 'EXPENSE'
--      AND t.transaction_date >= b.start_date
--      AND t.transaction_date <= b.end_date) as calculated_spent
-- FROM budget_categories bc
-- JOIN budgets b ON bc.budget_id = b.budget_id;

-- =====================================================
-- TESTING MAINTENANCE PROCEDURES
-- =====================================================

\echo ''
\echo '=== TESTING MAINTENANCE PROCEDURES ==='

-- Test daily maintenance function
-- SELECT perform_daily_maintenance();

-- Test balance recalculation
-- SELECT recalculate_all_balances();

-- Test budget spent amount refresh  
-- SELECT refresh_all_budget_spent_amounts();

-- =====================================================
-- CLEANUP SECTION (OPTIONAL)
-- =====================================================

\echo ''
\echo '=== CLEANUP TEST DATA (UNCOMMENT TO USE) ==='

-- Clean up test data (uncomment and modify as needed)
-- DELETE FROM transactions WHERE reference_number LIKE 'TEST%';
-- DELETE FROM transfers WHERE description LIKE '%Manual%test%';
-- DELETE FROM budget_categories WHERE notes LIKE '%Manual test%';
-- DELETE FROM budgets WHERE budget_name LIKE '%Test%Budget%';
-- DELETE FROM accounts WHERE account_name LIKE '%Test%';
-- DELETE FROM users WHERE username LIKE 'testuser%';

\echo ''
\echo '================================================='
\echo 'MANUAL TESTING TEMPLATES COMPLETE'
\echo ''
\echo 'INSTRUCTIONS:'
\echo '1. Uncomment the queries you want to test'
\echo '2. Modify values (IDs, names, amounts) to match your data'
\echo '3. Run queries one at a time'
\echo '4. Check results after each test'
\echo '5. Use cleanup section to remove test data'
\echo '================================================='