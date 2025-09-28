# Database Views Documentation

This directory contains PostgreSQL views that provide pre-built queries for financial reporting, analysis, and business intelligence. Views simplify complex data retrieval and offer consistent, reusable access to financial insights.

## Overview

**Files in this directory:**
1. **financial_reports.sql** - Core financial reporting views
2. **analytics_views.sql** - Advanced analytics and predictive analysis views

Views provide:
- **Simplified Queries:** Complex joins and calculations pre-built
- **Data Security:** Controlled access to specific data subsets
- **Performance:** Optimized query patterns
- **Consistency:** Standardized business logic across applications
- **Real-time Data:** Always current information without manual updates

---

## Core Financial Reports (financial_reports.sql)

### 1. UserAccountSummary

**Purpose:** Provides a comprehensive overview of all accounts for each user.

**What it shows:**
- Total accounts per user
- Combined account balances by type (assets vs liabilities)
- Net worth calculation (assets - liabilities)
- Account activity levels

**Usage Example:**
```sql
-- Get account summary for a specific user
SELECT * FROM view_user_account_summary WHERE user_id = 1;

-- Get net worth for all users
SELECT user_id, first_name, last_name, net_worth 
FROM view_user_account_summary 
ORDER BY net_worth DESC;
```

**Key Metrics:**
- `total_accounts`: Number of active accounts
- `total_assets`: Sum of all asset account balances
- `total_liabilities`: Sum of all liability account balances  
- `net_worth`: Assets minus liabilities
- `last_transaction_date`: Most recent activity

### 2. TransactionSummary

**Purpose:** Summarizes transaction activity by user, category, and time periods.

**What it shows:**
- Monthly/yearly transaction totals
- Income vs expense breakdowns
- Transaction counts and averages
- Category-wise spending patterns

**Usage Example:**
```sql
-- Monthly summary for current year
SELECT * FROM view_transaction_summary 
WHERE month_year >= '2025-01-01' 
ORDER BY user_id, month_year;

-- Top spending categories this month
SELECT category_name, total_amount 
FROM view_transaction_summary 
WHERE month_year = '2025-09-01' 
ORDER BY total_amount DESC;
```

**Key Metrics:**
- `monthly_income`: Total income for the period
- `monthly_expenses`: Total expenses for the period
- `net_flow`: Income minus expenses
- `transaction_count`: Number of transactions
- `avg_transaction_amount`: Average transaction size

### 3. CategorySpending

**Purpose:** Analyzes spending patterns across different categories with trend analysis.

**What it shows:**
- Current month vs previous month comparisons
- Spending trends (increasing/decreasing)
- Category performance metrics
- Budget vs actual spending

**Usage Example:**
```sql
-- Categories with increasing spending
SELECT * FROM view_category_spending 
WHERE spending_trend = 'INCREASING' 
ORDER BY trend_percentage DESC;

-- Top 5 expense categories this month
SELECT category_name, current_month_total 
FROM view_category_spending 
WHERE category_type = 'EXPENSE' 
ORDER BY current_month_total DESC 
LIMIT 5;
```

**Key Metrics:**
- `current_month_total`: Current month spending
- `previous_month_total`: Previous month spending
- `trend_percentage`: Month-over-month change percentage
- `spending_trend`: Categorized trend (INCREASING, DECREASING, STABLE)

### 4. BudgetAnalysis

**Purpose:** Monitors budget performance with variance analysis and alerts.

**What it shows:**
- Budget vs actual spending comparison
- Over/under budget calculations
- Budget utilization percentages
- Performance recommendations

**Usage Example:**
```sql
-- Budgets that are over-spent
SELECT * FROM view_budget_analysis 
WHERE budget_status = 'OVER_BUDGET' 
ORDER BY variance_amount;

-- Current budget performance
SELECT budget_name, category_name, utilization_percent, budget_status
FROM view_budget_analysis 
WHERE is_active = TRUE 
ORDER BY utilization_percent DESC;
```

**Key Metrics:**
- `allocated_amount`: Budgeted amount for category
- `spent_amount`: Actual spending to date
- `variance_amount`: Over/under budget amount
- `utilization_percent`: Percentage of budget used
- `budget_status`: Status (ON_TRACK, AT_RISK, OVER_BUDGET)

### 5. MonthlyFinancialSummary

**Purpose:** Comprehensive monthly financial dashboard with key performance indicators.

**What it shows:**
- Complete monthly financial picture
- Income, expenses, and savings rates
- Account balance changes
- Financial health indicators

**Usage Example:**
```sql
-- Financial performance trend
SELECT month_date, total_income, total_expenses, savings_rate
FROM view_monthly_financial_summary 
WHERE user_id = 1 
ORDER BY month_date DESC 
LIMIT 12;

-- Users with highest savings rates
SELECT user_id, month_date, savings_rate
FROM view_monthly_financial_summary 
WHERE month_date = DATE_TRUNC('month', CURRENT_DATE)
ORDER BY savings_rate DESC;
```

**Key Metrics:**
- `total_income`: All income for the month
- `total_expenses`: All expenses for the month
- `net_income`: Income minus expenses
- `savings_rate`: Percentage of income saved
- `account_balance_change`: Net change in account balances

---

## Advanced Analytics Views (analytics_views.sql)

### 1. CashFlowAnalysis

**Purpose:** Tracks daily cash flow patterns and net worth changes over time.

**What it shows:**
- Daily net worth calculations
- Cash flow trends and patterns
- 7-day and 30-day moving averages
- Day-over-day financial changes

**Usage Example:**
```sql
-- Net worth trend over last 90 days
SELECT date_point, net_worth, net_worth_7d_avg, daily_change
FROM view_cash_flow_analysis 
WHERE user_id = 1 
ORDER BY date_point DESC 
LIMIT 90;

-- Days with significant financial changes
SELECT * FROM view_cash_flow_analysis 
WHERE ABS(daily_change) > 500 
ORDER BY ABS(daily_change) DESC;
```

**Key Features:**
- Real-time net worth tracking
- Smoothed trends via moving averages
- Volatility detection
- Asset vs liability breakdown

### 2. SpendingPatterns

**Purpose:** Identifies seasonal and behavioral spending patterns for budget optimization.

**What it shows:**
- Day-of-week spending patterns
- Monthly seasonality analysis
- Time-of-day transaction patterns
- Statistical spending measures

**Usage Example:**
```sql
-- Find weekend vs weekday spending patterns
SELECT category_name, 
       (avg_saturday + avg_sunday) / 2 as weekend_avg,
       (avg_monday + avg_tuesday + avg_wednesday + avg_thursday + avg_friday) / 5 as weekday_avg
FROM view_spending_patterns 
WHERE user_id = 1;

-- Seasonal spending analysis
SELECT category_name, avg_december, avg_january, avg_june, avg_july
FROM view_spending_patterns 
WHERE user_id = 1;
```

**Pattern Analysis:**
- Temporal spending habits
- Seasonal variations
- Peak spending times
- Behavioral insights

### 3. AccountPerformance

**Purpose:** Evaluates individual account performance and activity metrics.

**What it shows:**
- Account growth rates and returns
- Transaction velocity and patterns
- Activity levels and engagement
- Performance comparisons

**Usage Example:**
```sql
-- Best performing accounts
SELECT account_name, total_return_percent, avg_daily_change
FROM view_account_performance 
WHERE is_asset = TRUE 
ORDER BY total_return_percent DESC;

-- Accounts needing attention
SELECT account_name, days_since_last_transaction, has_recent_activity
FROM view_account_performance 
WHERE has_recent_activity = FALSE 
ORDER BY days_since_last_transaction DESC;
```

**Performance Metrics:**
- Return on investment calculations
- Activity frequency analysis
- Growth trend identification
- Account health indicators

### 4. BudgetForecasts

**Purpose:** Provides predictive budget analysis with spending projections and recommendations.

**What it shows:**
- Projected spending based on current trends
- Budget variance predictions
- Recommended spending adjustments
- Forecast confidence levels

**Usage Example:**
```sql
-- Budgets at risk of overspending
SELECT budget_name, category_name, projected_variance, budget_health_status
FROM view_budget_forecasts 
WHERE budget_health_status IN ('AT_RISK', 'OVERSPENDING')
ORDER BY projected_variance;

-- Daily spending recommendations
SELECT category_name, recommended_daily_spending, days_remaining
FROM view_budget_forecasts 
WHERE user_id = 1 AND days_remaining > 0
ORDER BY recommended_daily_spending DESC;
```

**Predictive Features:**
- Machine learning-like trend analysis
- Confidence scoring
- Actionable recommendations
- Early warning systems

### 5. TransactionAnomalies

**Purpose:** Detects unusual transactions that may indicate fraud or data entry errors.

**What it shows:**
- Statistical outliers in spending
- Unusual timing patterns
- New category transactions
- Risk assessment scores

**Usage Example:**
```sql
-- High-risk transactions for review
SELECT * FROM view_transaction_anomalies 
WHERE risk_level IN ('HIGH_RISK', 'MEDIUM_RISK')
ORDER BY anomaly_score DESC;

-- Recent unusual transactions
SELECT transaction_date, description, amount, anomaly_score, risk_level
FROM view_transaction_anomalies 
WHERE transaction_date >= CURRENT_DATE - INTERVAL '7 days'
ORDER BY anomaly_score DESC;
```

**Anomaly Detection:**
- Z-score statistical analysis
- Time-based pattern recognition
- Risk level classification
- Automated scoring algorithms

---

## Advanced Analytics Function

### calculate_financial_health_score()

**Purpose:** Generates a comprehensive financial health score (0-100) based on multiple factors.

**Parameters:**
- `p_user_id` (INTEGER): User to analyze

**Returns:**
- Overall financial health score
- Component scores (net worth, cash flow, savings rate, etc.)
- Detailed metrics in JSON format

**Usage Example:**
```sql
-- Get financial health score for user
SELECT * FROM calculate_financial_health_score(1);

-- Compare users' financial health
SELECT user_id, overall_score, 
       score_details->>'savings_rate' as savings_rate,
       score_details->>'net_worth' as net_worth
FROM calculate_financial_health_score(1)
UNION ALL
SELECT user_id, overall_score,
       score_details->>'savings_rate' as savings_rate,
       score_details->>'net_worth' as net_worth  
FROM calculate_financial_health_score(2);
```

**Scoring Components:**
- **Net Worth Score** (0-20): Based on total net worth
- **Cash Flow Score** (0-25): Based on income vs expenses
- **Savings Rate Score** (0-20): Percentage of income saved
- **Budget Adherence Score** (0-20): How well budgets are followed
- **Diversification Score** (0-10): Number of different account types
- **Activity Score** (0-5): Recent transaction activity

---

## Usage Guidelines

### Performance Considerations
- Views are computed in real-time (not materialized)
- Complex views may be slower for large datasets
- Use appropriate WHERE clauses to filter results
- Consider creating materialized views for heavy reporting

### Security Notes
- Views respect row-level security policies
- Users only see their own data
- Admin users can access all data
- Sensitive information (like account numbers) is protected

### Best Practices

```sql
-- Good: Filter early for better performance
SELECT * FROM view_transaction_summary 
WHERE user_id = 1 AND month_year >= '2025-01-01';

-- Better: Use specific columns when possible
SELECT user_id, net_worth, total_assets 
FROM view_user_account_summary 
WHERE user_id = 1;

-- Best: Combine with other optimizations
SELECT u.username, s.net_worth 
FROM users u
JOIN view_user_account_summary s ON u.user_id = s.user_id
WHERE u.is_active = TRUE;
```

### Troubleshooting Common Issues

**Slow Query Performance:**
```sql
-- Check if indexes are being used
EXPLAIN ANALYZE SELECT * FROM view_transaction_summary WHERE user_id = 1;

-- Consider adding covering indexes for frequent view queries
CREATE INDEX idx_transactions_user_date_amount 
ON transactions(user_id, transaction_date) 
INCLUDE (amount, transaction_type);
```

**Missing or Incorrect Data:**
```sql
-- Verify underlying table data exists
SELECT COUNT(*) FROM transactions WHERE user_id = 1;

-- Check for date range issues
SELECT MIN(transaction_date), MAX(transaction_date) 
FROM transactions WHERE user_id = 1;
```

## Dependencies

**Required Tables:**
- All core tables (users, accounts, transactions, categories, budgets)
- All indexes for optimal performance
- All stored procedures for data integrity

**Prerequisites:**
1. Complete database schema setup
2. Sample data for meaningful results
3. Proper user permissions
4. PostgreSQL 12+ for advanced features (JSONB, window functions)