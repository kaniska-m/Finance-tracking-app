-- =====================================================
-- Personal Finance Tracker - Sample Data (Fixed)
-- =====================================================
-- Compatible sample data that matches your actual table structure
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- Clear existing sample data (preserve system categories and account_types)
-- WARNING: This will delete all existing sample data
-- Order matters to avoid foreign key constraint violations

-- First, clear child tables that reference other tables
DELETE FROM budget_categories WHERE budget_id IN (SELECT budget_id FROM budgets);
DELETE FROM transactions WHERE account_id IN (SELECT account_id FROM accounts);
DELETE FROM recurring_transactions WHERE account_id IN (SELECT account_id FROM accounts);
DELETE FROM transfers WHERE from_account_id IN (SELECT account_id FROM accounts) OR to_account_id IN (SELECT account_id FROM accounts);

-- Then clear parent tables
DELETE FROM budgets WHERE user_id IS NOT NULL;  -- Keep any system budgets if they exist
DELETE FROM accounts WHERE user_id IS NOT NULL;  -- Keep any system accounts if they exist  
DELETE FROM users WHERE user_id IS NOT NULL;    -- Clear all users (sample data)

-- Note: categories and account_types tables preserved to keep system data

-- Reset sequences for clean IDs
ALTER SEQUENCE users_user_id_seq RESTART WITH 1;
ALTER SEQUENCE accounts_account_id_seq RESTART WITH 1;
ALTER SEQUENCE transactions_transaction_id_seq RESTART WITH 1;
ALTER SEQUENCE budgets_budget_id_seq RESTART WITH 1;
ALTER SEQUENCE budget_categories_budget_category_id_seq RESTART WITH 1;
-- Note: categories sequence NOT reset to preserve existing system categories

-- =====================================================
-- SAMPLE USERS
-- =====================================================

INSERT INTO users (username, email, password_hash, first_name, last_name, is_active) VALUES
('john_doe', 'john.doe@email.com', '$2a$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LeB04NMpJlzs3CFge', 'John', 'Doe', TRUE),
('sarah_smith', 'sarah.smith@email.com', '$2a$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LeB04NMpJlzs3CFge', 'Sarah', 'Smith', TRUE),
('mike_johnson', 'mike.johnson@email.com', '$2a$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LeB04NMpJlzs3CFge', 'Mike', 'Johnson', TRUE),
('emily_brown', 'emily.brown@email.com', '$2a$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LeB04NMpJlzs3CFge', 'Emily', 'Brown', TRUE),
('alex_wilson', 'alex.wilson@email.com', '$2a$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LeB04NMpJlzs3CFge', 'Alex', 'Wilson', TRUE);

-- =====================================================
-- TRANSACTION CATEGORIES
-- =====================================================
-- Note: System categories are already created in the schema file (02_create_tables.sql)
-- Available system categories include:
-- Income: Salary, Freelance, Investment Income, Business Income, Other Income
-- Expense: Housing, Transportation, Food, Utilities, Healthcare, Entertainment, Shopping, 
--          Education, Insurance, Debt Payments, Savings, Taxes, Other Expenses

-- =====================================================
-- SAMPLE ACCOUNTS FOR EACH USER
-- =====================================================

-- John Doe's Accounts (user_id: 1)
-- Using existing account type IDs: 1=Checking, 2=Savings, 3=Credit Card, 4=Investment
INSERT INTO accounts (user_id, type_id, account_name, opening_balance, current_balance, date_opened) VALUES
(1, 1, 'Chase Checking', 2500.00, 2500.00, '2024-01-15'),
(1, 2, 'Chase Savings', 15000.00, 15000.00, '2024-01-15'),
(1, 3, 'Chase Freedom Credit Card', 0.00, 0.00, '2024-02-01'),
(1, 4, 'Fidelity 401k', 45000.00, 45000.00, '2023-06-01');

-- Sarah Smith's Accounts (user_id: 2)
INSERT INTO accounts (user_id, type_id, account_name, opening_balance, current_balance, date_opened) VALUES
(2, 1, 'Bank of America Checking', 1800.00, 1800.00, '2024-03-01'),
(2, 2, 'High-Yield Savings', 25000.00, 25000.00, '2024-03-01'),
(2, 3, 'Capital One Credit Card', 0.00, 0.00, '2024-03-15'),
(2, 6, 'Marcus Money Market', 10000.00, 10000.00, '2024-04-01');

-- Mike Johnson's Accounts (user_id: 3)
INSERT INTO accounts (user_id, type_id, account_name, opening_balance, current_balance, date_opened) VALUES
(3, 1, 'Wells Fargo Checking', 3200.00, 3200.00, '2023-12-01'),
(3, 2, 'Wells Fargo Savings', 8500.00, 8500.00, '2023-12-01'),
(3, 3, 'Discover Credit Card', 0.00, 0.00, '2024-01-10'),
(3, 9, 'Personal Loan', -12000.00, -12000.00, '2024-02-15');

-- Emily Brown's Accounts (user_id: 4)
INSERT INTO accounts (user_id, type_id, account_name, opening_balance, current_balance, date_opened) VALUES
(4, 1, 'Ally Bank Checking', 2100.00, 2100.00, '2024-02-01'),
(4, 2, 'Emergency Fund Savings', 20000.00, 20000.00, '2024-02-01'),
(4, 3, 'Amazon Prime Credit Card', 0.00, 0.00, '2024-02-15'),
(4, 9, 'Home Mortgage', -285000.00, -285000.00, '2023-08-01');

-- Alex Wilson's Accounts (user_id: 5)
INSERT INTO accounts (user_id, type_id, account_name, opening_balance, current_balance, date_opened) VALUES
(5, 1, 'Credit Union Checking', 1500.00, 1500.00, '2024-01-01'),
(5, 2, 'Credit Union Savings', 12000.00, 12000.00, '2024-01-01'),
(5, 10, 'Roth IRA', 35000.00, 35000.00, '2022-01-01'),
(5, 5, 'Cash Wallet', 200.00, 200.00, '2024-01-01');

-- =====================================================
-- SAMPLE TRANSACTIONS (Recent transactions)
-- =====================================================

-- Set user context for John Doe (user_id: 1)
SELECT set_config('app.current_user_id', '1', false);

-- John Doe's Transactions (account_id: 1-4, using system category IDs)
INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date) VALUES
-- Monthly salary to checking account (account_id: 1)
(1, 1, 'INCOME', 4500.00, 'Monthly Salary - Tech Corp', '2025-09-01'),
(1, 1, 'INCOME', 4500.00, 'Monthly Salary - Tech Corp', '2025-08-01'),
(1, 1, 'INCOME', 4500.00, 'Monthly Salary - Tech Corp', '2025-07-01'),

-- Regular expenses from checking account
(1, 6, 'EXPENSE', 1200.00, 'Monthly Rent', '2025-09-01'),
(1, 6, 'EXPENSE', 1200.00, 'Monthly Rent', '2025-08-01'),
(1, 9, 'EXPENSE', 245.50, 'Electric and Gas Bill', '2025-09-05'),
(1, 9, 'EXPENSE', 198.75, 'Electric and Gas Bill', '2025-08-05'),
(1, 8, 'EXPENSE', 89.99, 'Groceries - Whole Foods', '2025-09-15'),
(1, 8, 'EXPENSE', 125.43, 'Groceries - Safeway', '2025-09-08'),
(1, 8, 'EXPENSE', 45.67, 'Dinner at Italian Restaurant', '2025-09-10'),
(1, 7, 'EXPENSE', 65.00, 'Gas Station Fill-up', '2025-09-12'),
(1, 11, 'EXPENSE', 12.99, 'Netflix Subscription', '2025-09-01'),
(1, 11, 'EXPENSE', 9.99, 'Spotify Premium', '2025-09-01');

-- Set user context for Sarah Smith (user_id: 2)
SELECT set_config('app.current_user_id', '2', false);

-- Sarah Smith's Transactions (account_id: 5-8)
INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date) VALUES
-- Variable freelance income to checking account (account_id: 5)
(5, 2, 'INCOME', 3200.00, 'Client Project - Web Design', '2025-09-10'),
(5, 2, 'INCOME', 1800.00, 'Client Project - Logo Design', '2025-08-15'),
(5, 2, 'INCOME', 2700.00, 'Client Project - App Development', '2025-07-20'),

-- Expenses from checking account
(5, 6, 'EXPENSE', 950.00, 'Monthly Rent', '2025-09-01'),
(5, 6, 'EXPENSE', 950.00, 'Monthly Rent', '2025-08-01'),
(5, 8, 'EXPENSE', 67.89, 'Groceries - Trader Joes', '2025-09-14'),
(5, 12, 'EXPENSE', 299.00, 'New Monitor for Work', '2025-09-05'),
(5, 8, 'EXPENSE', 28.50, 'Coffee Shop', '2025-09-11'),
(5, 11, 'EXPENSE', 150.00, 'Concert Tickets', '2025-08-20');

-- Set user context for Mike Johnson (user_id: 3)
SELECT set_config('app.current_user_id', '3', false);

-- Mike Johnson's Transactions (account_id: 9-12)
INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date) VALUES
-- Regular salary to checking account (account_id: 9)
(9, 1, 'INCOME', 3800.00, 'Bi-weekly Salary', '2025-09-15'),
(9, 1, 'INCOME', 3800.00, 'Bi-weekly Salary', '2025-09-01'),
(9, 1, 'INCOME', 3800.00, 'Bi-weekly Salary', '2025-08-15'),

-- Expenses from checking account
(9, 15, 'EXPENSE', 385.00, 'Personal Loan Payment', '2025-09-05'),
(9, 15, 'EXPENSE', 385.00, 'Personal Loan Payment', '2025-08-05'),
(9, 8, 'EXPENSE', 85.50, 'Groceries - Walmart', '2025-09-12'),
(9, 7, 'EXPENSE', 45.00, 'Gas Station', '2025-09-10'),
(9, 9, 'EXPENSE', 145.75, 'Utilities Bill', '2025-09-03');

-- Set user context for Emily Brown (user_id: 4)
SELECT set_config('app.current_user_id', '4', false);

-- Emily Brown's Transactions (account_id: 13-16)
INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date) VALUES
-- High salary to checking account (account_id: 13)
(13, 1, 'INCOME', 6200.00, 'Monthly Salary - Finance Director', '2025-09-01'),
(13, 1, 'INCOME', 6200.00, 'Monthly Salary - Finance Director', '2025-08-01'),
(13, 3, 'INCOME', 485.50, 'Investment Dividends', '2025-09-15'),

-- Expenses from checking account
(13, 15, 'EXPENSE', 2150.00, 'Mortgage Payment', '2025-09-01'),
(13, 15, 'EXPENSE', 2150.00, 'Mortgage Payment', '2025-08-01'),
(13, 8, 'EXPENSE', 175.80, 'Groceries - Whole Foods', '2025-09-13'),
(13, 8, 'EXPENSE', 89.50, 'Fine Dining Restaurant', '2025-09-09'),
(13, 11, 'EXPENSE', 1200.00, 'Weekend Getaway', '2025-08-25');

-- Set user context for Alex Wilson (user_id: 5)
SELECT set_config('app.current_user_id', '5', false);

-- Alex Wilson's Transactions (account_id: 17-20)
INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date) VALUES
-- Part-time income to checking account (account_id: 17)
(17, 1, 'INCOME', 850.00, 'Part-time Job - Campus Store', '2025-09-15'),
(17, 1, 'INCOME', 850.00, 'Part-time Job - Campus Store', '2025-09-01'),
(17, 4, 'INCOME', 300.00, 'Tutoring Sessions', '2025-09-10'),

-- Student expenses from checking account
(17, 13, 'EXPENSE', 350.00, 'Textbooks', '2025-09-02'),
(17, 8, 'EXPENSE', 45.25, 'Groceries - Budget Mart', '2025-09-11'),
(17, 8, 'EXPENSE', 15.75, 'Fast Food', '2025-09-08'),
(17, 7, 'EXPENSE', 25.00, 'Bus Pass', '2025-09-01');

-- =====================================================
-- SAMPLE BUDGETS
-- =====================================================

-- Set user context for John Doe (user_id: 1)
SELECT set_config('app.current_user_id', '1', false);

-- John Doe's September 2025 Budget
INSERT INTO budgets (user_id, budget_name, budget_period, start_date, end_date, total_budget, is_active) VALUES
(1, 'September 2025 Budget', 'MONTHLY', '2025-09-01', '2025-09-30', 3500.00, TRUE);

-- Budget categories for John (budget_id: 1)
INSERT INTO budget_categories (budget_id, category_id, allocated_amount, spent_amount) VALUES
(1, 8, 300.00, 0.00),   -- Food (Groceries & Dining)
(1, 7, 200.00, 0.00),   -- Transportation
(1, 9, 250.00, 0.00),   -- Utilities
(1, 11, 200.00, 0.00),  -- Entertainment
(1, 12, 500.00, 0.00),  -- Shopping
(1, 16, 500.00, 0.00),  -- Savings Transfer
(1, 18, 350.00, 0.00);  -- Other Expenses

-- Set user context for Sarah Smith (user_id: 2)
SELECT set_config('app.current_user_id', '2', false);

-- Sarah Smith's September 2025 Budget
INSERT INTO budgets (user_id, budget_name, budget_period, start_date, end_date, total_budget, is_active) VALUES
(2, 'September 2025 Budget', 'MONTHLY', '2025-09-01', '2025-09-30', 2800.00, TRUE);

-- Budget categories for Sarah (budget_id: 2)
INSERT INTO budget_categories (budget_id, category_id, allocated_amount, spent_amount) VALUES
(2, 8, 400.00, 0.00),   -- Food (Groceries & Dining)
(2, 7, 150.00, 0.00),   -- Transportation  
(2, 9, 200.00, 0.00),   -- Utilities
(2, 11, 300.00, 0.00),  -- Entertainment
(2, 12, 600.00, 0.00),  -- Shopping
(2, 16, 500.00, 0.00),  -- Savings Transfer
(2, 18, 650.00, 0.00);  -- Other Expenses (includes professional services)

-- =====================================================
-- VERIFICATION QUERIES
-- =====================================================

SELECT '=== SAMPLE DATA LOADED SUCCESSFULLY ===' as status;

-- Verify data creation
SELECT 'Users' as table_name, COUNT(*) as record_count FROM users
UNION ALL
SELECT 'Account Types', COUNT(*) FROM account_types
UNION ALL  
SELECT 'Categories', COUNT(*) FROM categories
UNION ALL
SELECT 'Accounts', COUNT(*) FROM accounts
UNION ALL
SELECT 'Transactions', COUNT(*) FROM transactions
UNION ALL
SELECT 'Budgets', COUNT(*) FROM budgets
UNION ALL
SELECT 'Budget Categories', COUNT(*) FROM budget_categories;

-- Show summary by user
SELECT 
    u.username,
    COUNT(DISTINCT a.account_id) as accounts,
    COUNT(DISTINCT t.transaction_id) as transactions,
    COUNT(DISTINCT b.budget_id) as budgets,
    ROUND(SUM(CASE WHEN at.is_asset THEN a.current_balance ELSE -ABS(a.current_balance) END), 2) as net_worth
FROM users u
LEFT JOIN accounts a ON u.user_id = a.user_id
LEFT JOIN account_types at ON a.type_id = at.type_id
LEFT JOIN transactions t ON a.account_id = t.account_id
LEFT JOIN budgets b ON u.user_id = b.user_id
WHERE u.is_active = TRUE
GROUP BY u.user_id, u.username
ORDER BY u.username;

-- =====================================================
-- CLEANUP: Reset user context
-- =====================================================
SELECT set_config('app.current_user_id', NULL, false);