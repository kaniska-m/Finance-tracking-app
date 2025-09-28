-- =====================================================
-- Personal Finance Tracker - Sample Data
-- =====================================================
-- Comprehensive sample data with realistic financial scenarios
-- Includes multiple users, various account types, and diverse transactions
-- =====================================================

-- Set search path
SET search_path TO finance, public;

-- Clear existing data (for testing purposes)
-- WARNING: This will delete all existing data
-- Comment out these lines in production
TRUNCATE TABLE budget_categories CASCADE;
TRUNCATE TABLE budgets CASCADE;
TRUNCATE TABLE transactions CASCADE;
TRUNCATE TABLE accounts CASCADE;
TRUNCATE TABLE categories CASCADE;
TRUNCATE TABLE account_types CASCADE;
TRUNCATE TABLE users CASCADE;

-- Reset sequences
ALTER SEQUENCE users_user_id_seq RESTART WITH 1;
ALTER SEQUENCE account_types_type_id_seq RESTART WITH 1;
ALTER SEQUENCE accounts_account_id_seq RESTART WITH 1;
ALTER SEQUENCE categories_category_id_seq RESTART WITH 1;
ALTER SEQUENCE transactions_transaction_id_seq RESTART WITH 1;
ALTER SEQUENCE budgets_budget_id_seq RESTART WITH 1;
ALTER SEQUENCE budget_categories_budget_category_id_seq RESTART WITH 1;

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
-- ACCOUNT TYPES
-- =====================================================

INSERT INTO account_types (type_name, description, is_asset, is_active) VALUES
('Checking Account', 'Primary spending account for daily expenses', TRUE, TRUE),
('Savings Account', 'Interest-bearing savings for emergency funds', TRUE, TRUE),
('Credit Card', 'Revolving credit for purchases and cash advances', FALSE, TRUE),
('Investment Account', '401k, IRA, or brokerage investment accounts', TRUE, TRUE),
('Money Market', 'High-yield savings with limited transactions', TRUE, TRUE),
('Personal Loan', 'Installment loan for personal expenses', FALSE, TRUE),
('Mortgage', 'Home loan with monthly payments', FALSE, TRUE),
('Cash', 'Physical cash and petty cash funds', TRUE, TRUE);

-- =====================================================
-- TRANSACTION CATEGORIES
-- =====================================================

-- Income Categories
INSERT INTO categories (category_name, category_type, description, is_active) VALUES
('Salary', 'INCOME', 'Regular employment income', TRUE),
('Freelance Income', 'INCOME', 'Contract and freelance work', TRUE),
('Investment Returns', 'INCOME', 'Dividends, interest, and capital gains', TRUE),
('Side Business', 'INCOME', 'Income from side business or gig work', TRUE),
('Gifts Received', 'INCOME', 'Money gifts and monetary presents', TRUE),
('Tax Refund', 'INCOME', 'Government tax refunds', TRUE),
('Rental Income', 'INCOME', 'Income from rental properties', TRUE),
('Other Income', 'INCOME', 'Miscellaneous income sources', TRUE);

-- Expense Categories
INSERT INTO categories (category_name, category_type, description, is_active) VALUES
('Groceries', 'EXPENSE', 'Food and household supplies', TRUE),
('Dining Out', 'EXPENSE', 'Restaurants and takeout food', TRUE),
('Transportation', 'EXPENSE', 'Gas, public transit, ride-sharing', TRUE),
('Utilities', 'EXPENSE', 'Electricity, water, gas, internet, phone', TRUE),
('Housing', 'EXPENSE', 'Rent, mortgage, property taxes, insurance', TRUE),
('Healthcare', 'EXPENSE', 'Medical expenses, insurance, pharmacy', TRUE),
('Entertainment', 'EXPENSE', 'Movies, concerts, hobbies, subscriptions', TRUE),
('Shopping', 'EXPENSE', 'Clothing, electronics, general retail', TRUE),
('Personal Care', 'EXPENSE', 'Haircuts, cosmetics, personal services', TRUE),
('Education', 'EXPENSE', 'Tuition, books, courses, training', TRUE),
('Insurance', 'EXPENSE', 'Auto, life, disability insurance premiums', TRUE),
('Taxes', 'EXPENSE', 'Income taxes, property taxes', TRUE),
('Savings Transfer', 'EXPENSE', 'Transfers to savings accounts', TRUE),
('Debt Payment', 'EXPENSE', 'Credit card and loan payments', TRUE),
('Gifts Given', 'EXPENSE', 'Presents and charitable donations', TRUE),
('Travel', 'EXPENSE', 'Vacation, business travel, hotels', TRUE),
('Professional Services', 'EXPENSE', 'Legal, accounting, financial services', TRUE),
('Other Expenses', 'EXPENSE', 'Miscellaneous expenses', TRUE);

-- =====================================================
-- SAMPLE ACCOUNTS FOR EACH USER
-- =====================================================

-- John Doe's Accounts (user_id: 1)
INSERT INTO accounts (user_id, type_id, account_name, opening_balance, current_balance, currency_code, date_opened) VALUES
(1, 1, 'Chase Checking', 2500.00, 2500.00, 'USD', '2024-01-15'),
(1, 2, 'Chase Savings', 15000.00, 15000.00, 'USD', '2024-01-15'),
(1, 3, 'Chase Freedom Credit Card', 0.00, 0.00, 'USD', '2024-02-01'),
(1, 4, 'Fidelity 401k', 45000.00, 45000.00, 'USD', '2023-06-01');

-- Sarah Smith's Accounts (user_id: 2)
INSERT INTO accounts (user_id, type_id, account_name, opening_balance, current_balance, currency_code, date_opened) VALUES
(2, 1, 'Bank of America Checking', 1800.00, 1800.00, 'USD', '2024-03-01'),
(2, 2, 'High-Yield Savings', 25000.00, 25000.00, 'USD', '2024-03-01'),
(2, 3, 'Capital One Credit Card', 0.00, 0.00, 'USD', '2024-03-15'),
(2, 5, 'Marcus Money Market', 10000.00, 10000.00, 'USD', '2024-04-01');

-- Mike Johnson's Accounts (user_id: 3)
INSERT INTO accounts (user_id, type_id, account_name, opening_balance, current_balance, currency_code, date_opened) VALUES
(3, 1, 'Wells Fargo Checking', 3200.00, 3200.00, 'USD', '2023-12-01'),
(3, 2, 'Wells Fargo Savings', 8500.00, 8500.00, 'USD', '2023-12-01'),
(3, 3, 'Discover Credit Card', 0.00, 0.00, 'USD', '2024-01-10'),
(3, 6, 'Personal Loan', -12000.00, -12000.00, 'USD', '2024-02-15');

-- Emily Brown's Accounts (user_id: 4)
INSERT INTO accounts (user_id, type_id, account_name, opening_balance, current_balance, currency_code, date_opened) VALUES
(4, 1, 'Ally Bank Checking', 2100.00, 2100.00, 'USD', '2024-02-01'),
(4, 2, 'Emergency Fund Savings', 20000.00, 20000.00, 'USD', '2024-02-01'),
(4, 3, 'Amazon Prime Credit Card', 0.00, 0.00, 'USD', '2024-02-15'),
(4, 7, 'Home Mortgage', -285000.00, -285000.00, 'USD', '2023-08-01');

-- Alex Wilson's Accounts (user_id: 5)
INSERT INTO accounts (user_id, type_id, account_name, opening_balance, current_balance, currency_code, date_opened) VALUES
(5, 1, 'Credit Union Checking', 1500.00, 1500.00, 'USD', '2024-01-01'),
(5, 2, 'Credit Union Savings', 12000.00, 12000.00, 'USD', '2024-01-01'),
(5, 4, 'Roth IRA', 35000.00, 35000.00, 'USD', '2022-01-01'),
(5, 8, 'Cash Wallet', 200.00, 200.00, 'USD', '2024-01-01');

-- =====================================================
-- SAMPLE TRANSACTIONS (Last 6 months)
-- =====================================================

-- Helper function to generate random dates in the last 6 months
CREATE OR REPLACE FUNCTION random_date_last_6_months() 
RETURNS DATE AS $$
BEGIN
    RETURN CURRENT_DATE - (RANDOM() * 180)::INTEGER;
END;
$$ LANGUAGE plpgsql;

-- John Doe's Transactions (Steady income earner with regular expenses)
INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date) VALUES
-- Monthly salary
(1, 1, 'INCOME', 4500.00, 'Monthly Salary - Tech Corp', '2025-09-01'),
(1, 1, 'INCOME', 4500.00, 'Monthly Salary - Tech Corp', '2025-08-01'),
(1, 1, 'INCOME', 4500.00, 'Monthly Salary - Tech Corp', '2025-07-01'),
(1, 1, 'INCOME', 4500.00, 'Monthly Salary - Tech Corp', '2025-06-01'),
(1, 1, 'INCOME', 4500.00, 'Monthly Salary - Tech Corp', '2025-05-01'),
(1, 1, 'INCOME', 4500.00, 'Monthly Salary - Tech Corp', '2025-04-01'),

-- Regular expenses
(1, 9, 'EXPENSE', 1200.00, 'Monthly Rent', '2025-09-01'),
(1, 9, 'EXPENSE', 1200.00, 'Monthly Rent', '2025-08-01'),
(1, 9, 'EXPENSE', 1200.00, 'Monthly Rent', '2025-07-01'),
(1, 12, 'EXPENSE', 245.50, 'Electric and Gas Bill', '2025-09-05'),
(1, 12, 'EXPENSE', 198.75, 'Electric and Gas Bill', '2025-08-05'),
(1, 9, 'EXPENSE', 89.99, 'Groceries - Whole Foods', '2025-09-15'),
(1, 9, 'EXPENSE', 125.43, 'Groceries - Safeway', '2025-09-08'),
(1, 10, 'EXPENSE', 45.67, 'Dinner at Italian Restaurant', '2025-09-10'),
(1, 11, 'EXPENSE', 65.00, 'Gas Station Fill-up', '2025-09-12'),
(1, 15, 'EXPENSE', 12.99, 'Netflix Subscription', '2025-09-01'),
(1, 15, 'EXPENSE', 9.99, 'Spotify Premium', '2025-09-01');

-- Sarah Smith's Transactions (Freelancer with variable income)
INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date) VALUES
-- Variable freelance income
(5, 2, 'INCOME', 3200.00, 'Client Project - Web Design', '2025-09-10'),
(5, 2, 'INCOME', 1800.00, 'Client Project - Logo Design', '2025-08-15'),
(5, 2, 'INCOME', 2700.00, 'Client Project - App Development', '2025-07-20'),
(5, 2, 'INCOME', 4100.00, 'Client Project - E-commerce Site', '2025-06-25'),

-- Irregular expenses
(5, 9, 'EXPENSE', 950.00, 'Monthly Rent', '2025-09-01'),
(5, 9, 'EXPENSE', 950.00, 'Monthly Rent', '2025-08-01'),
(5, 9, 'EXPENSE', 67.89, 'Groceries - Trader Joes', '2025-09-14'),
(5, 16, 'EXPENSE', 299.00, 'New Monitor for Work', '2025-09-05'),
(5, 10, 'EXPENSE', 28.50, 'Coffee Shop', '2025-09-11'),
(5, 15, 'EXPENSE', 150.00, 'Concert Tickets', '2025-08-20');

-- Mike Johnson's Transactions (Budget-conscious with debt payments)
INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date) VALUES
-- Regular salary
(9, 1, 'INCOME', 3800.00, 'Bi-weekly Salary', '2025-09-15'),
(9, 1, 'INCOME', 3800.00, 'Bi-weekly Salary', '2025-09-01'),
(9, 1, 'INCOME', 3800.00, 'Bi-weekly Salary', '2025-08-15'),
(9, 1, 'INCOME', 3800.00, 'Bi-weekly Salary', '2025-08-01'),

-- Debt payments and careful spending
(9, 22, 'EXPENSE', 385.00, 'Personal Loan Payment', '2025-09-05'),
(9, 22, 'EXPENSE', 385.00, 'Personal Loan Payment', '2025-08-05'),
(9, 9, 'EXPENSE', 85.50, 'Groceries - Walmart', '2025-09-12'),
(9, 9, 'EXPENSE', 92.15, 'Groceries - Costco', '2025-09-06'),
(9, 11, 'EXPENSE', 45.00, 'Gas Station', '2025-09-10'),
(9, 12, 'EXPENSE', 145.75, 'Utilities Bill', '2025-09-03');

-- Emily Brown's Transactions (High earner with mortgage)
INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date) VALUES
-- High salary
(13, 1, 'INCOME', 6200.00, 'Monthly Salary - Finance Director', '2025-09-01'),
(13, 1, 'INCOME', 6200.00, 'Monthly Salary - Finance Director', '2025-08-01'),
(13, 3, 'INCOME', 485.50, 'Investment Dividends', '2025-09-15'),

-- Mortgage and upscale expenses
(13, 13, 'EXPENSE', 2150.00, 'Mortgage Payment', '2025-09-01'),
(13, 13, 'EXPENSE', 2150.00, 'Mortgage Payment', '2025-08-01'),
(13, 9, 'EXPENSE', 175.80, 'Groceries - Whole Foods', '2025-09-13'),
(13, 10, 'EXPENSE', 89.50, 'Fine Dining Restaurant', '2025-09-09'),
(13, 24, 'EXPENSE', 1200.00, 'Weekend Getaway', '2025-08-25');

-- Alex Wilson's Transactions (Student with part-time work)
INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date) VALUES
-- Part-time income
(17, 1, 'INCOME', 850.00, 'Part-time Job - Campus Store', '2025-09-15'),
(17, 1, 'INCOME', 850.00, 'Part-time Job - Campus Store', '2025-09-01'),
(17, 4, 'INCOME', 300.00, 'Tutoring Sessions', '2025-09-10'),

-- Student expenses
(17, 18, 'EXPENSE', 350.00, 'Textbooks', '2025-09-02'),
(17, 9, 'EXPENSE', 45.25, 'Groceries - Budget Mart', '2025-09-11'),
(17, 10, 'EXPENSE', 15.75, 'Fast Food', '2025-09-08'),
(17, 11, 'EXPENSE', 25.00, 'Bus Pass', '2025-09-01');

-- Drop the helper function
DROP FUNCTION IF EXISTS random_date_last_6_months();

-- =====================================================
-- SAMPLE BUDGETS
-- =====================================================

-- John Doe's September 2025 Budget
INSERT INTO budgets (user_id, budget_name, start_date, end_date, total_allocated, total_spent, is_active) VALUES
(1, 'September 2025 Budget', '2025-09-01', '2025-09-30', 3500.00, 0.00, TRUE);

-- Budget categories for John
INSERT INTO budget_categories (budget_id, category_id, allocated_amount, spent_amount) VALUES
(1, 9, 1200.00, 0.00),   -- Groceries
(1, 10, 300.00, 0.00),   -- Dining Out  
(1, 11, 200.00, 0.00),   -- Transportation
(1, 12, 250.00, 0.00),   -- Utilities
(1, 15, 200.00, 0.00),   -- Entertainment
(1, 16, 500.00, 0.00),   -- Shopping
(1, 17, 100.00, 0.00),   -- Personal Care
(1, 21, 500.00, 0.00),   -- Savings Transfer
(1, 26, 250.00, 0.00);   -- Other Expenses

-- Sarah Smith's September 2025 Budget (Freelancer)
INSERT INTO budgets (user_id, budget_name, start_date, end_date, total_allocated, total_spent, is_active) VALUES
(2, 'September 2025 Budget', '2025-09-01', '2025-09-30', 2800.00, 0.00, TRUE);

-- Budget categories for Sarah
INSERT INTO budget_categories (budget_id, category_id, allocated_amount, spent_amount) VALUES
(2, 9, 400.00, 0.00),    -- Groceries
(2, 10, 250.00, 0.00),   -- Dining Out
(2, 11, 150.00, 0.00),   -- Transportation  
(2, 12, 200.00, 0.00),   -- Utilities
(2, 15, 300.00, 0.00),   -- Entertainment
(2, 16, 600.00, 0.00),   -- Shopping (business equipment)
(2, 25, 400.00, 0.00),   -- Professional Services
(2, 21, 500.00, 0.00);   -- Savings Transfer

-- Mike Johnson's September 2025 Budget (Tight budget with debt)
INSERT INTO budgets (user_id, budget_name, start_date, end_date, total_allocated, total_spent, is_active) VALUES
(3, 'September 2025 Budget', '2025-09-01', '2025-09-30', 2200.00, 0.00, TRUE);

-- Budget categories for Mike
INSERT INTO budget_categories (budget_id, category_id, allocated_amount, spent_amount) VALUES
(3, 9, 350.00, 0.00),    -- Groceries
(3, 10, 100.00, 0.00),   -- Dining Out
(3, 11, 180.00, 0.00),   -- Transportation
(3, 12, 200.00, 0.00),   -- Utilities  
(3, 15, 80.00, 0.00),    -- Entertainment
(3, 22, 400.00, 0.00),   -- Debt Payment
(3, 21, 300.00, 0.00),   -- Savings Transfer
(3, 26, 590.00, 0.00);   -- Other Expenses

-- Emily Brown's September 2025 Budget (High income)
INSERT INTO budgets (user_id, budget_name, start_date, end_date, total_allocated, total_spent, is_active) VALUES
(4, 'September 2025 Budget', '2025-09-01', '2025-09-30', 4500.00, 0.00, TRUE);

-- Budget categories for Emily
INSERT INTO budget_categories (budget_id, category_id, allocated_amount, spent_amount) VALUES
(4, 9, 600.00, 0.00),    -- Groceries
(4, 10, 400.00, 0.00),   -- Dining Out
(4, 11, 300.00, 0.00),   -- Transportation
(4, 12, 350.00, 0.00),   -- Utilities
(4, 15, 500.00, 0.00),   -- Entertainment
(4, 16, 800.00, 0.00),   -- Shopping
(4, 24, 800.00, 0.00),   -- Travel
(4, 21, 750.00, 0.00);   -- Savings Transfer

-- Alex Wilson's September 2025 Budget (Student)
INSERT INTO budgets (user_id, budget_name, start_date, end_date, total_allocated, total_spent, is_active) VALUES
(5, 'September 2025 Budget', '2025-09-01', '2025-09-30', 900.00, 0.00, TRUE);

-- Budget categories for Alex
INSERT INTO budget_categories (budget_id, category_id, allocated_amount, spent_amount) VALUES
(5, 9, 200.00, 0.00),    -- Groceries
(5, 10, 150.00, 0.00),   -- Dining Out
(5, 11, 50.00, 0.00),    -- Transportation
(5, 15, 100.00, 0.00),   -- Entertainment
(5, 18, 300.00, 0.00),   -- Education
(5, 21, 100.00, 0.00);   -- Savings Transfer

-- =====================================================
-- UPDATE SPENT AMOUNTS IN BUDGETS (Recalculate based on actual transactions)
-- =====================================================

-- Update budget_categories spent_amount based on actual transactions
UPDATE budget_categories 
SET spent_amount = (
    SELECT COALESCE(SUM(t.amount), 0)
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN budgets b ON budget_categories.budget_id = b.budget_id
    WHERE t.category_id = budget_categories.category_id
    AND a.user_id = b.user_id
    AND t.transaction_type = 'EXPENSE'
    AND t.transaction_date >= b.start_date
    AND t.transaction_date <= b.end_date
);

-- Update budgets total_spent based on budget_categories
UPDATE budgets 
SET total_spent = (
    SELECT COALESCE(SUM(bc.spent_amount), 0)
    FROM budget_categories bc
    WHERE bc.budget_id = budgets.budget_id
);

-- =====================================================
-- VERIFICATION QUERIES
-- =====================================================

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