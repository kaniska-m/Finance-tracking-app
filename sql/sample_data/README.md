# Sample Data Documentation

This directory contains realistic sample data for testing and demonstrating the Personal Finance Tracker system functionality.

## Overview

**File:** `insert_sample_data.sql`

**Purpose:** Provides comprehensive test data representing various financial scenarios and user profiles to validate system functionality and demonstrate capabilities.

## Sample Data Contents

### 👥 **5 Test Users with Different Financial Profiles**

#### 1. **John Doe** - Steady Income Professional
- **Profile:** Tech worker with regular salary
- **Income:** $4,500/month salary
- **Accounts:** Checking, Savings, Credit Card, 401k
- **Spending:** Regular rent, utilities, groceries, entertainment
- **Budget Style:** Traditional monthly budgeting

#### 2. **Sarah Smith** - Freelancer  
- **Profile:** Freelance designer with variable income
- **Income:** $1,800-$4,100/month (project-based)
- **Accounts:** Checking, High-yield savings, Credit card, Money market
- **Spending:** Irregular income, business equipment, creative lifestyle
- **Budget Style:** Flexible budgeting for variable income

#### 3. **Mike Johnson** - Budget-Conscious with Debt
- **Profile:** Regular employee paying off personal loan
- **Income:** $3,800/month bi-weekly salary
- **Accounts:** Checking, Savings, Credit card, Personal loan
- **Spending:** Careful budgeting, debt payments, discount shopping
- **Budget Style:** Tight budget with debt repayment focus

#### 4. **Emily Brown** - High Earner with Mortgage
- **Profile:** Finance director with high income
- **Income:** $6,200/month + investment returns
- **Accounts:** Checking, Savings, Credit card, Mortgage
- **Spending:** Upscale lifestyle, mortgage payments, travel
- **Budget Style:** Higher spending categories, investment focus

#### 5. **Alex Wilson** - College Student
- **Profile:** Student with part-time work
- **Income:** $850/month part-time + tutoring
- **Accounts:** Checking, Savings, IRA, Cash
- **Spending:** Student expenses, textbooks, basic living
- **Budget Style:** Minimal budget, education-focused

### 🏦 **8 Account Types**
- Checking Account (Asset)
- Savings Account (Asset) 
- Credit Card (Liability)
- Investment Account (Asset)
- Money Market (Asset)
- Personal Loan (Liability)
- Mortgage (Liability)
- Cash (Asset)

### 📊 **26 Transaction Categories**

#### Income Categories (8):
- Salary - Regular employment income
- Freelance Income - Contract work
- Investment Returns - Dividends and gains
- Side Business - Gig economy income
- Gifts Received - Money gifts
- Tax Refund - Government refunds
- Rental Income - Property income
- Other Income - Miscellaneous

#### Expense Categories (18):
- Groceries - Food and supplies
- Dining Out - Restaurant expenses
- Transportation - Gas, transit, rides
- Utilities - Bills and services
- Housing - Rent, mortgage, taxes
- Healthcare - Medical expenses
- Entertainment - Leisure activities
- Shopping - Retail purchases
- Personal Care - Grooming services
- Education - Learning expenses
- Insurance - Premium payments
- Taxes - Tax payments
- Savings Transfer - Savings moves
- Debt Payment - Loan payments
- Gifts Given - Charitable giving
- Travel - Vacation and business
- Professional Services - Legal, accounting
- Other Expenses - Miscellaneous

### 💰 **Realistic Transaction Data**
- **6 months** of transaction history
- **Multiple transaction types** per user
- **Seasonal spending patterns** included
- **Various transaction amounts** ($10 - $6,200)
- **Different spending behaviors** per user profile

### 📋 **Comprehensive Budget Examples**
- **5 active budgets** (September 2025)
- **Multi-category allocations** per user
- **Realistic budget amounts** based on income levels
- **Automatic spent amount calculations** from transactions

## Data Statistics

After loading the sample data:

| **Component** | **Count** | **Details** |
|---------------|-----------|-------------|
| **Users** | 5 | Diverse financial profiles |
| **Account Types** | 8 | Assets and liabilities |
| **Categories** | 26 | 8 income, 18 expense |
| **Accounts** | 16 | 3-4 accounts per user |
| **Transactions** | ~50 | 6 months of activity |
| **Budgets** | 5 | Current month budgets |
| **Budget Categories** | ~40 | Detailed allocations |

## Usage Instructions

### Loading Sample Data
```bash
# Connect to your database
psql -U postgres -d personal_finance_db

# Load sample data
\i sql/sample_data/insert_sample_data.sql
```

### Verification Queries
```sql
-- Check data was loaded successfully
SELECT 'Users' as table_name, COUNT(*) as record_count FROM users
UNION ALL
SELECT 'Transactions', COUNT(*) FROM transactions
UNION ALL
SELECT 'Budgets', COUNT(*) FROM budgets;

-- View user summary
SELECT 
    u.username,
    COUNT(DISTINCT a.account_id) as accounts,
    COUNT(DISTINCT t.transaction_id) as transactions,
    ROUND(SUM(CASE WHEN at.is_asset THEN a.current_balance 
                   ELSE -ABS(a.current_balance) END), 2) as net_worth
FROM users u
LEFT JOIN accounts a ON u.user_id = a.user_id
LEFT JOIN account_types at ON a.type_id = at.type_id  
LEFT JOIN transactions t ON a.account_id = t.account_id
GROUP BY u.user_id, u.username;
```

## Testing Scenarios Enabled

### 1. **User Management Testing**
- User authentication with various profiles
- Account creation across different user types
- Profile management and updates

### 2. **Transaction Processing**
- Various transaction amounts and types
- Different account interactions
- Balance calculation verification
- Date range testing

### 3. **Budget Analysis**
- Budget vs actual spending comparisons
- Multiple category allocations
- Over/under budget scenarios
- Spending pattern analysis

### 4. **Reporting Validation**
- Account summary generation
- Monthly financial reports
- Category spending analysis
- Net worth calculations

### 5. **Analytics Testing**
- Spending pattern identification
- Seasonal behavior analysis
- Anomaly detection validation
- Cash flow analysis

### 6. **Performance Testing**
- Multi-user concurrent access
- Query performance with realistic data volumes
- Index effectiveness validation
- View performance testing

## Sample Query Examples

### Basic Data Exploration
```sql
-- View all users and their account summaries
SELECT * FROM view_user_account_summary;

-- Check recent transactions
SELECT u.username, t.description, t.amount, t.transaction_date
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
JOIN users u ON a.user_id = u.user_id
WHERE t.transaction_date >= CURRENT_DATE - INTERVAL '30 days'
ORDER BY t.transaction_date DESC;

-- Budget performance analysis
SELECT * FROM view_budget_analysis 
WHERE is_active = TRUE
ORDER BY utilization_percent DESC;
```

### Advanced Analytics
```sql
-- Spending patterns by user
SELECT * FROM view_spending_patterns 
WHERE user_id = 1;

-- Cash flow analysis
SELECT * FROM view_cash_flow_analysis 
WHERE user_id = 1 
ORDER BY date_point DESC 
LIMIT 30;

-- Financial health scores
SELECT username, overall_score, net_worth_score, savings_rate_score
FROM users u
JOIN calculate_financial_health_score(u.user_id) f ON true
WHERE u.is_active = TRUE;
```

### Anomaly Detection
```sql
-- Check for transaction anomalies
SELECT * FROM view_transaction_anomalies 
WHERE risk_level IN ('HIGH_RISK', 'MEDIUM_RISK')
ORDER BY anomaly_score DESC;
```

## Data Reset Instructions

**Warning:** The sample data script includes TRUNCATE statements that will delete existing data.

### Safe Loading (Preserve Existing Data)
```sql
-- Comment out these lines in the script before running:
-- TRUNCATE TABLE budget_categories CASCADE;
-- TRUNCATE TABLE budgets CASCADE; 
-- ... (all TRUNCATE statements)
```

### Complete Reset (Fresh Start)
```sql
-- Run the script as-is to completely reset the database
\i sql/sample_data/insert_sample_data.sql
```

## Customization

### Adding More Users
```sql
-- Add additional users following the pattern
INSERT INTO users (username, email, password_hash, first_name, last_name, is_active) 
VALUES ('new_user', 'email@example.com', 'hash', 'First', 'Last', TRUE);
```

### Adding More Transactions
```sql
-- Add transactions for existing accounts
INSERT INTO transactions (account_id, category_id, transaction_type, amount, description, transaction_date)
VALUES (1, 9, 'EXPENSE', 75.50, 'Additional grocery shopping', CURRENT_DATE);
```

### Creating Historical Data
- Modify date ranges in the script
- Add more months of transaction history  
- Create seasonal spending patterns
- Include yearly trends

## Integration with Testing

This sample data is designed to work with:
- **Validation scripts** for testing procedures
- **Performance benchmarks** for optimization
- **Report generation** for demonstration
- **User acceptance testing** for real-world scenarios

The comprehensive nature of this sample data ensures that all system features can be thoroughly tested and demonstrated with realistic financial scenarios.