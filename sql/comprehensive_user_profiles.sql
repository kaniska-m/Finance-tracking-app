-- =====================================================
-- Comprehensive User Profile Analysis
-- =====================================================
SET search_path TO finance, public;

-- =====================================================
-- USER PROFILES with ACCOUNT BREAKDOWN
-- =====================================================

SELECT 
    u.username,
    u.first_name || ' ' || u.last_name as full_name,
    u.email,
    
    -- Profile Analysis based on data patterns
    CASE 
        WHEN u.username = 'john_doe' THEN 'Tech Professional - Regular $4,500 salary, high savings'
        WHEN u.username = 'sarah_smith' THEN 'Freelance Designer - Variable income ($1,800-$3,200), creative work'
        WHEN u.username = 'mike_johnson' THEN 'Regular Employee - Bi-weekly salary, personal loan debt'
        WHEN u.username = 'emily_brown' THEN 'Finance Director - High salary $6,200, mortgage homeowner'
        WHEN u.username = 'alex_wilson' THEN 'Student - Part-time work $850, tutoring income, low expenses'
        ELSE 'Unknown Profile'
    END as user_profile,
    
    -- Financial Summary
    ROUND(SUM(CASE WHEN at.is_asset THEN a.current_balance ELSE 0 END), 2) as total_assets,
    ROUND(SUM(CASE WHEN NOT at.is_asset THEN ABS(a.current_balance) ELSE 0 END), 2) as total_debt,
    ROUND(SUM(CASE WHEN at.is_asset THEN a.current_balance ELSE -ABS(a.current_balance) END), 2) as net_worth,
    
    -- September Income
    ROUND(COALESCE((
        SELECT SUM(t2.amount) 
        FROM transactions t2 
        JOIN accounts a2 ON t2.account_id = a2.account_id 
        WHERE a2.user_id = u.user_id 
        AND t2.transaction_type = 'INCOME'
        AND EXTRACT(YEAR FROM t2.transaction_date) = 2025
        AND EXTRACT(MONTH FROM t2.transaction_date) = 9
    ), 0), 2) as september_income

FROM users u
LEFT JOIN accounts a ON u.user_id = a.user_id
LEFT JOIN account_types at ON a.type_id = at.type_id
WHERE u.is_active = TRUE
GROUP BY u.user_id, u.username, u.first_name, u.last_name, u.email
ORDER BY net_worth DESC;

-- =====================================================
-- DETAILED ACCOUNT BREAKDOWN BY USER
-- =====================================================

SELECT 
    '=== ACCOUNT DETAILS BY USER ===' as section_header;

SELECT 
    u.username,
    u.first_name || ' ' || u.last_name as owner,
    at.type_name as account_type,
    a.account_name,
    a.bank_name,
    a.current_balance,
    
    -- Debt/Asset Classification with Details
    CASE 
        WHEN at.type_name = 'Checking' THEN 'Daily Transaction Account'
        WHEN at.type_name = 'Savings' THEN 'Emergency Fund / Savings'
        WHEN at.type_name = 'Credit Card' THEN 'Revolving Credit Line'
        WHEN at.type_name = 'Investment' THEN 'Investment Portfolio'
        WHEN at.type_name = 'Money Market' THEN 'High-Yield Savings'
        WHEN at.type_name = 'Loan' THEN 'Personal/Auto Loan Debt'
        WHEN at.type_name = 'Retirement' THEN 'Retirement Account (401k/IRA)'
        WHEN at.type_name = 'Cash' THEN 'Physical Cash Holdings'
        ELSE at.description
    END as account_purpose,
    
    CASE WHEN at.is_asset THEN 'ASSET' ELSE 'DEBT/LIABILITY' END as account_nature,
    
    -- Transaction activity
    (SELECT COUNT(*) FROM transactions t WHERE t.account_id = a.account_id) as transaction_count
    
FROM users u
JOIN accounts a ON u.user_id = a.user_id
JOIN account_types at ON a.type_id = at.type_id
WHERE u.is_active = TRUE AND a.is_active = TRUE
ORDER BY u.username, 
         CASE WHEN at.is_asset THEN 0 ELSE 1 END,  -- Assets first, then debts
         a.current_balance DESC;

-- =====================================================
-- DEBT ANALYSIS - Show what kind of debt each user has
-- =====================================================

SELECT 
    '=== DEBT ANALYSIS ===' as section_header;

SELECT 
    u.username,
    u.first_name || ' ' || u.last_name as full_name,
    at.type_name as debt_type,
    a.account_name as debt_description,
    ABS(a.current_balance) as debt_amount,
    
    -- Debt Category Explanation
    CASE 
        WHEN a.account_name LIKE '%Mortgage%' OR a.account_name LIKE '%Home%' THEN 'HOME MORTGAGE - Real Estate Loan'
        WHEN a.account_name LIKE '%Personal%' THEN 'PERSONAL LOAN - Unsecured Debt'
        WHEN a.account_name LIKE '%Credit%' THEN 'CREDIT CARD - Revolving Credit'
        WHEN a.account_name LIKE '%Auto%' OR a.account_name LIKE '%Car%' THEN 'AUTO LOAN - Vehicle Financing'
        WHEN a.account_name LIKE '%Student%' THEN 'STUDENT LOAN - Education Debt'
        ELSE 'OTHER DEBT'
    END as debt_category
    
FROM users u
JOIN accounts a ON u.user_id = a.user_id
JOIN account_types at ON a.type_id = at.type_id
WHERE u.is_active = TRUE 
  AND a.is_active = TRUE 
  AND NOT at.is_asset  -- Only show debt accounts
  AND a.current_balance != 0  -- Only show accounts with balances
ORDER BY u.username, ABS(a.current_balance) DESC;

-- =====================================================
-- INCOME SOURCE ANALYSIS
-- =====================================================

SELECT 
    '=== INCOME SOURCES (September 2025) ===' as section_header;

SELECT 
    u.username,
    c.category_name as income_source,
    COUNT(t.transaction_id) as transaction_count,
    ROUND(SUM(t.amount), 2) as total_amount,
    ROUND(AVG(t.amount), 2) as average_amount,
    
    -- Income Type Classification
    CASE 
        WHEN c.category_name = 'Salary' THEN 'REGULAR EMPLOYMENT - Fixed monthly/bi-weekly salary'
        WHEN c.category_name = 'Freelance' THEN 'FREELANCE WORK - Variable project-based income'
        WHEN c.category_name = 'Investment Income' THEN 'INVESTMENT RETURNS - Dividends and interest'
        WHEN c.category_name = 'Business Income' THEN 'BUSINESS/TUTORING - Self-employment income'
        ELSE 'OTHER INCOME'
    END as income_type_description
    
FROM users u
JOIN accounts a ON u.user_id = a.user_id
JOIN transactions t ON a.account_id = t.account_id
JOIN categories c ON t.category_id = c.category_id
WHERE t.transaction_type = 'INCOME'
  AND EXTRACT(YEAR FROM t.transaction_date) = 2025
  AND EXTRACT(MONTH FROM t.transaction_date) = 9
GROUP BY u.user_id, u.username, c.category_id, c.category_name
ORDER BY u.username, total_amount DESC;