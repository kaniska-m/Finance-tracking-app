# Personal Finance Tracker - User Guide

## Overview
The Personal Finance Tracker is a comprehensive database management system designed to help users manage their personal finances effectively. This guide provides step-by-step instructions for using all features of the system.

## Table of Contents
1. [Getting Started](#getting-started)
2. [User Management](#user-management)
3. [Account Management](#account-management)
4. [Transaction Recording](#transaction-recording)
5. [Budget Planning](#budget-planning)
6. [Financial Reports](#financial-reports)
7. [Analytics & Insights](#analytics--insights)
8. [Troubleshooting](#troubleshooting)

## Getting Started

### System Requirements
- PostgreSQL 12 or higher
- Database client (pgAdmin, DBeaver, or command line)
- Minimum 1GB storage space
- Network access to PostgreSQL server

### Initial Setup
1. **Deploy the Database**
   ```bash
   # Windows
   cd C:\DBMS\project\deployment
   deploy_database.bat
   
   # Linux/macOS
   cd /path/to/project/deployment
   ./deploy_database.sh
   ```

2. **Get Connection Information**
   - After deployment, check `deployment/connection_info.txt`
   - Note your database credentials for connection

3. **Test Connection**
   ```sql
   -- Connect using your database client
   Host: localhost (or your server)
   Port: 5432 (default)
   Database: personal_finance_tracker
   User: [from connection_info.txt]
   Password: [from connection_info.txt]
   ```

### Sample Data
The system includes realistic sample data with 5 users and complete financial scenarios:
- John Doe (Tech Professional)
- Sarah Smith (Freelancer)
- Mike Johnson (Budget-conscious with debt)
- Emily Brown (High earner with mortgage)
- Alex Wilson (College student)

## User Management

### Creating a New User
```sql
-- Register a new user
SELECT register_user(
    'user@email.com',    -- Email (must be unique)
    'John Smith',        -- Full name
    '1990-05-15'        -- Date of birth
);
```

**Example:**
```sql
-- Create your personal account
SELECT register_user('myemail@example.com', 'My Full Name', '1985-03-20');
```

### User Information
```sql
-- View user information
SELECT * FROM users WHERE email = 'myemail@example.com';

-- Get user ID for other operations
SELECT user_id FROM users WHERE email = 'myemail@example.com';
```

## Account Management

### Account Types
The system supports multiple account types:
- **Checking**: Day-to-day transactions, overdraft protection
- **Savings**: Interest-bearing, limited transactions
- **Credit Card**: Negative balances allowed, payment tracking
- **Investment**: Portfolio tracking
- **Cash**: Physical cash management

### Creating Accounts
```sql
-- Create a checking account
SELECT create_account(
    1,                      -- Your user_id
    'Main Checking',        -- Account name
    'Checking',            -- Account type
    1000.00                -- Initial balance
);

-- Create a savings account
SELECT create_account(1, 'Emergency Fund', 'Savings', 5000.00);

-- Create a credit card account (negative balance for existing debt)
SELECT create_account(1, 'Visa Credit Card', 'Credit Card', -850.00);
```

### Viewing Accounts
```sql
-- View all your accounts
SELECT 
    account_name,
    account_type,
    balance,
    created_at
FROM accounts 
WHERE user_id = 1  -- Replace with your user_id
ORDER BY account_type, account_name;

-- Check total net worth
SELECT 
    SUM(CASE WHEN account_type != 'Credit Card' THEN balance ELSE 0 END) as assets,
    SUM(CASE WHEN account_type = 'Credit Card' AND balance < 0 THEN ABS(balance) ELSE 0 END) as debts,
    SUM(balance) as net_worth
FROM accounts WHERE user_id = 1;
```

## Transaction Recording

### Transaction Types
- **Income**: Salary, freelance, gifts, refunds
- **Expense**: Bills, groceries, entertainment, etc.

### Recording Transactions
```sql
-- Record income (salary)
SELECT record_transaction(
    1,                          -- account_id (your checking account)
    'income',                   -- transaction type
    3500.00,                   -- amount
    'Monthly Salary',          -- description
    1                          -- category_id (1 = Salary)
);

-- Record expense (groceries)
SELECT record_transaction(
    1,                          -- account_id
    'expense',                  -- transaction type
    125.50,                    -- amount
    'Weekly Groceries - Walmart', -- description
    3                          -- category_id (3 = Food)
);

-- Record credit card payment
SELECT record_transaction(
    3,                          -- credit card account_id
    'income',                   -- payment reduces negative balance
    200.00,                    -- payment amount
    'Credit Card Payment',     -- description
    7                          -- category_id (7 = Payments)
);
```

### Transaction Categories
```sql
-- View available categories
SELECT category_id, category_name, category_type 
FROM categories 
ORDER BY category_type, category_name;

-- Common categories:
-- Income: 1=Salary, 6=Freelance, 9=Gifts
-- Expenses: 2=Utilities, 3=Food, 4=Transportation, 5=Entertainment, 8=Fees
```

### Viewing Transactions
```sql
-- Recent transactions (last 30 days)
SELECT 
    t.transaction_date,
    a.account_name,
    t.transaction_type,
    t.amount,
    t.description,
    c.category_name
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
JOIN categories c ON t.category_id = c.category_id
WHERE a.user_id = 1  -- Replace with your user_id
    AND t.transaction_date >= CURRENT_DATE - INTERVAL '30 days'
ORDER BY t.transaction_date DESC;

-- Monthly spending by category
SELECT 
    c.category_name,
    SUM(t.amount) as total_spent,
    COUNT(*) as transaction_count
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
JOIN categories c ON t.category_id = c.category_id
WHERE a.user_id = 1
    AND t.transaction_type = 'expense'
    AND DATE_TRUNC('month', t.transaction_date) = DATE_TRUNC('month', CURRENT_DATE)
GROUP BY c.category_name
ORDER BY total_spent DESC;
```

## Budget Planning

### Creating Budgets
```sql
-- Create a monthly budget
SELECT create_budget(
    1,                          -- user_id
    'September 2025 Budget',    -- budget name
    '2025-09-01',              -- start date
    '2025-09-30',              -- end date
    2800.00                    -- total budget limit
);
```

### Adding Budget Categories
```sql
-- Add category allocations to your budget
-- First, get your budget_id
SELECT budget_id FROM budgets WHERE user_id = 1 ORDER BY created_at DESC LIMIT 1;

-- Add allocations (replace 5 with your actual budget_id)
INSERT INTO budget_categories (budget_id, category_id, allocated_amount) VALUES
(5, 3, 400.00),   -- Food: $400
(5, 2, 250.00),   -- Utilities: $250
(5, 4, 300.00),   -- Transportation: $300
(5, 5, 200.00);   -- Entertainment: $200
```

### Budget Monitoring
```sql
-- Check budget performance
SELECT 
    b.budget_name,
    bc.allocated_amount,
    bc.spent_amount,
    (bc.allocated_amount - bc.spent_amount) as remaining,
    c.category_name,
    ROUND((bc.spent_amount / bc.allocated_amount) * 100, 1) as percent_used
FROM budgets b
JOIN budget_categories bc ON b.budget_id = bc.budget_id
JOIN categories c ON bc.category_id = c.category_id
WHERE b.user_id = 1
    AND b.end_date >= CURRENT_DATE
ORDER BY percent_used DESC;

-- Budget summary
SELECT 
    budget_name,
    total_limit,
    (SELECT SUM(spent_amount) FROM budget_categories WHERE budget_id = b.budget_id) as total_spent,
    total_limit - (SELECT SUM(spent_amount) FROM budget_categories WHERE budget_id = b.budget_id) as remaining
FROM budgets b
WHERE user_id = 1 AND end_date >= CURRENT_DATE;
```

## Financial Reports

### Pre-built Views
The system includes several ready-to-use financial reports:

```sql
-- Personal financial summary
SELECT * FROM user_financial_summary WHERE user_id = 1;

-- Monthly spending analysis
SELECT * FROM monthly_spending_analysis 
WHERE user_id = 1 
ORDER BY spending_month DESC;

-- Budget performance report
SELECT * FROM budget_performance WHERE user_id = 1;

-- Account balance history
SELECT * FROM account_balance_history WHERE user_id = 1;
```

### Custom Reports

#### Income vs Expenses (Monthly)
```sql
SELECT 
    DATE_TRUNC('month', t.transaction_date) as month,
    SUM(CASE WHEN t.transaction_type = 'income' THEN t.amount ELSE 0 END) as total_income,
    SUM(CASE WHEN t.transaction_type = 'expense' THEN t.amount ELSE 0 END) as total_expenses,
    SUM(CASE WHEN t.transaction_type = 'income' THEN t.amount ELSE -t.amount END) as net_income
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
WHERE a.user_id = 1
    AND t.transaction_date >= CURRENT_DATE - INTERVAL '12 months'
GROUP BY DATE_TRUNC('month', t.transaction_date)
ORDER BY month DESC;
```

#### Top Spending Categories
```sql
SELECT 
    c.category_name,
    SUM(t.amount) as total_spent,
    COUNT(*) as transactions,
    AVG(t.amount) as avg_transaction
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
JOIN categories c ON t.category_id = c.category_id
WHERE a.user_id = 1
    AND t.transaction_type = 'expense'
    AND t.transaction_date >= CURRENT_DATE - INTERVAL '3 months'
GROUP BY c.category_name
ORDER BY total_spent DESC
LIMIT 10;
```

#### Daily Balance Trend
```sql
SELECT 
    date_series.date,
    SUM(
        CASE 
            WHEN t.transaction_type = 'income' THEN t.amount 
            WHEN t.transaction_type = 'expense' THEN -t.amount 
            ELSE 0 
        END
    ) OVER (ORDER BY date_series.date) + 
    (SELECT SUM(balance) FROM accounts WHERE user_id = 1 AND created_at <= date_series.date) as running_balance
FROM (
    SELECT generate_series(
        CURRENT_DATE - INTERVAL '30 days',
        CURRENT_DATE,
        INTERVAL '1 day'
    )::date as date
) date_series
LEFT JOIN transactions t ON DATE(t.transaction_date) = date_series.date
LEFT JOIN accounts a ON t.account_id = a.account_id AND a.user_id = 1
ORDER BY date_series.date;
```

## Analytics & Insights

### Financial Health Scoring
```sql
-- Calculate financial health metrics
WITH financial_metrics AS (
    SELECT 
        -- Savings rate (income vs expenses ratio)
        (total_income - total_expenses) / NULLIF(total_income, 0) * 100 as savings_rate,
        -- Debt to asset ratio
        total_debt / NULLIF(total_assets, 0) * 100 as debt_ratio,
        -- Budget adherence
        budget_performance
    FROM user_financial_summary 
    WHERE user_id = 1
)
SELECT 
    savings_rate,
    debt_ratio,
    CASE 
        WHEN savings_rate >= 20 AND debt_ratio <= 30 THEN 'Excellent'
        WHEN savings_rate >= 10 AND debt_ratio <= 50 THEN 'Good'  
        WHEN savings_rate >= 0 AND debt_ratio <= 70 THEN 'Fair'
        ELSE 'Needs Improvement'
    END as financial_health_score
FROM financial_metrics;
```

### Spending Patterns
```sql
-- Weekly spending patterns
SELECT 
    EXTRACT(dow FROM t.transaction_date) as day_of_week,
    CASE EXTRACT(dow FROM t.transaction_date)
        WHEN 0 THEN 'Sunday'
        WHEN 1 THEN 'Monday'
        WHEN 2 THEN 'Tuesday'
        WHEN 3 THEN 'Wednesday'
        WHEN 4 THEN 'Thursday'
        WHEN 5 THEN 'Friday'
        WHEN 6 THEN 'Saturday'
    END as day_name,
    AVG(t.amount) as avg_spending,
    COUNT(*) as transaction_count
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
WHERE a.user_id = 1
    AND t.transaction_type = 'expense'
    AND t.transaction_date >= CURRENT_DATE - INTERVAL '90 days'
GROUP BY EXTRACT(dow FROM t.transaction_date)
ORDER BY day_of_week;
```

### Anomaly Detection
```sql
-- Detect unusual spending (transactions >2 standard deviations from mean)
WITH spending_stats AS (
    SELECT 
        AVG(amount) as avg_amount,
        STDDEV(amount) as std_amount
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    WHERE a.user_id = 1 
        AND t.transaction_type = 'expense'
        AND t.transaction_date >= CURRENT_DATE - INTERVAL '90 days'
)
SELECT 
    t.transaction_date,
    t.amount,
    t.description,
    c.category_name,
    'Unusually High' as alert_type
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
JOIN categories c ON t.category_id = c.category_id
CROSS JOIN spending_stats s
WHERE a.user_id = 1
    AND t.transaction_type = 'expense'
    AND t.amount > s.avg_amount + (2 * s.std_amount)
    AND t.transaction_date >= CURRENT_DATE - INTERVAL '30 days'
ORDER BY t.transaction_date DESC;
```

## Performance Monitoring

### Query Performance Analysis
```sql
-- Analyze query performance for optimization
SELECT * FROM analyze_query_performance('transactions');
SELECT * FROM check_index_usage();
SELECT * FROM find_unused_indexes();
```

### Database Statistics
```sql
-- Database size and statistics
SELECT 
    pg_size_pretty(pg_database_size(current_database())) as database_size,
    (SELECT COUNT(*) FROM users) as total_users,
    (SELECT COUNT(*) FROM accounts) as total_accounts,
    (SELECT COUNT(*) FROM transactions) as total_transactions,
    (SELECT COUNT(*) FROM budgets) as total_budgets;
```

## Troubleshooting

### Common Issues

#### 1. Connection Problems
**Error**: "Could not connect to database"
**Solution**: 
- Check PostgreSQL is running
- Verify credentials in `deployment/connection_info.txt`
- Test network connectivity

#### 2. Permission Denied
**Error**: "Permission denied for table/function"
**Solution**:
- Ensure you're connecting with the correct user
- Check user has necessary privileges
- Re-run deployment script if needed

#### 3. Balance Discrepancies
**Error**: Account balance doesn't match transactions
**Solution**:
```sql
-- Check trigger functionality
SELECT * FROM transactions WHERE account_id = YOUR_ACCOUNT_ID ORDER BY transaction_date;
-- Recalculate balance manually and compare
```

#### 4. Slow Queries
**Issue**: Reports taking too long to load
**Solution**:
```sql
-- Check index usage
SELECT * FROM check_index_usage();
-- Run performance analysis
SELECT * FROM analyze_query_performance('table_name');
```

### Data Integrity Checks
```sql
-- Verify data consistency
-- 1. Check all accounts have valid users
SELECT a.* FROM accounts a 
LEFT JOIN users u ON a.user_id = u.user_id 
WHERE u.user_id IS NULL;

-- 2. Check all transactions have valid accounts
SELECT t.* FROM transactions t 
LEFT JOIN accounts a ON t.account_id = a.account_id 
WHERE a.account_id IS NULL;

-- 3. Check budget allocations don't exceed limits
SELECT 
    b.budget_name,
    b.total_limit,
    SUM(bc.allocated_amount) as total_allocated
FROM budgets b
JOIN budget_categories bc ON b.budget_id = bc.budget_id
GROUP BY b.budget_id, b.budget_name, b.total_limit
HAVING SUM(bc.allocated_amount) > b.total_limit;
```

### Backup and Recovery
```bash
# Create backup
cd deployment
./backup_database.sh

# Restore from backup  
./restore_database.sh backup_file.sql
```

## Best Practices

### 1. Regular Data Entry
- Record transactions daily for accuracy
- Use consistent descriptions for similar transactions
- Categorize transactions properly for better reporting

### 2. Budget Management
- Review and adjust budgets monthly
- Set realistic budget limits
- Monitor budget performance weekly

### 3. Account Organization
- Use descriptive account names
- Separate accounts by purpose (checking, savings, etc.)
- Regular account reconciliation

### 4. Data Maintenance
- Run performance analysis monthly
- Create regular backups (automated recommended)
- Monitor database size and clean old data if needed

### 5. Security
- Use strong database passwords
- Limit access to authorized users only
- Regular security updates for PostgreSQL

## Advanced Features

### Automated Reporting
Set up automated monthly reports using cron jobs or scheduled tasks:
```bash
# Example cron job for monthly report
0 9 1 * * psql -d personal_finance_tracker -c "SELECT * FROM monthly_spending_analysis WHERE user_id = 1;" > monthly_report.txt
```

### Data Export
```sql
-- Export transactions to CSV format
COPY (
    SELECT 
        t.transaction_date,
        a.account_name,
        t.transaction_type,
        t.amount,
        t.description,
        c.category_name
    FROM transactions t
    JOIN accounts a ON t.account_id = a.account_id
    JOIN categories c ON t.category_id = c.category_id
    WHERE a.user_id = 1
        AND t.transaction_date >= '2025-01-01'
) TO '/path/to/export.csv' WITH CSV HEADER;
```

## Support and Resources

### Getting Help
1. Check this user guide for common tasks
2. Review the troubleshooting section
3. Check database logs for error details
4. Verify system requirements are met

### Additional Documentation
- [Database Schema Documentation](../sql/schema/README.md)
- [API Integration Guide](./integration_guide.md)
- [Deployment Guide](../deployment/README.md)
- [Testing Documentation](../sql/tests/README.md)

---

**Note**: This user guide assumes basic familiarity with SQL and database concepts. For beginners, consider using a graphical database client like pgAdmin or DBeaver for easier interaction with the system.