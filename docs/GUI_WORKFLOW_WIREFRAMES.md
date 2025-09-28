# Personal Finance Tracker - GUI Workflow & Wireframe Design

## 🎯 Application Overview
A **fully personalized** Personal Finance Tracker web application that dynamically adapts to each user's unique financial data. The UI is completely data-driven, showing only relevant information based on the user's actual accounts, transactions, budgets, and financial patterns stored in PostgreSQL.

### 🔑 **Personalization Strategy**
- **Dynamic Content**: All UI elements populate from user's database records
- **Adaptive Layout**: Pages show/hide sections based on user's data availability
- **Smart Defaults**: System learns from user behavior to suggest categories, budgets
- **Progressive Enhancement**: UI grows with user's financial complexity
- **Empty States**: Helpful onboarding for users with no data yet

---

## 🚀 Core User Flow

### 1. Authentication Flow
```
Landing Page → Login/Register → Dashboard (Protected)
     ↓              ↓              ↓
 Marketing      JWT Token      Main App
 Content       Generation     Experience
```

### 2. Main Application Flow
```
Dashboard (Home) → Accounts → Transactions → Budgets → Reports
     ↑                ↓           ↓           ↓         ↓
 Quick Actions    Account Mgmt  Transaction  Budget   Analytics
     ↑              Details      History     Tracker   & Insights
 Navigation      Add/Edit Acct  Add/Edit TX  Goals    Export Data
```

---

## 📱 Page Structure & Wireframes

### 🏠 **Landing Page** (`/`)
```
┌─────────────────────────────────────────────────────────────┐
│ [Logo] Personal Finance Tracker    [Login] [Sign Up]        │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│     💰 Take Control of Your Financial Future                │
│                                                             │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐        │
│  │ 📊 Track    │  │ 💡 Budget   │  │ 📈 Analyze  │        │
│  │ Expenses    │  │ Smart       │  │ Trends      │        │
│  └─────────────┘  └─────────────┘  └─────────────┘        │
│                                                             │
│              [Get Started Free] [Learn More]                │
│                                                             │
│  Features • Security • Testimonials • Footer                │
└─────────────────────────────────────────────────────────────┘
```

**Backend Integration:**
- Static content served from Express
- No API calls required
- Registration/Login form submission to `/api/v1/auth/`

---

### 🔐 **Login/Register Pages** (`/login`, `/register`)
```
┌─────────────────────────────────────────────────────────────┐
│ [🏠 Home] Personal Finance Tracker                          │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│        ┌─────────────────────────────────┐                 │
│        │  👤 Welcome Back                │                 │
│        │                                 │                 │
│        │  📧 Email: ________________     │                 │
│        │  🔒 Password: ______________     │                 │
│        │                                 │                 │
│        │  [ ] Remember me  Forgot pwd?   │                 │
│        │                                 │                 │
│        │        [Login to Dashboard]     │                 │
│        │                                 │                 │
│        │  Don't have account? Sign up    │                 │
│        └─────────────────────────────────┘                 │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

**Backend Integration:**
```javascript
// Login Flow
POST /api/v1/auth/login
{
  "usernameOrEmail": "user@email.com",
  "password": "password123"
}
→ Returns JWT token + User data
→ Redirect to Dashboard

// Register Flow  
POST /api/v1/auth/register
{
  "username": "johndoe",
  "email": "john@email.com", 
  "password": "password123",
  "full_name": "John Doe"
}
→ Creates user in finance.users table
→ Auto-login + Redirect to Dashboard
```

---

### 🏠 **Dashboard/Home Page** (`/dashboard`)

#### **🎯 PERSONALIZED DASHBOARD - Adapts to User's Real Data**

**For New User (No Data Yet):**
```
┌─────────────────────────────────────────────────────────────┐
│ 💰 FinTracker    [🔔] [👤 John D ▼] [Logout]               │
├─────────────────────────────────────────────────────────────┤
│ [Dashboard] [Accounts] [Transactions] [Budgets] [Reports]    │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│ 🌟 Welcome to your Financial Journey, John!                │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 🚀 Let's Get Started!                                   │ │
│ │ You haven't added any accounts yet. Let's set up your   │ │
│ │ first account to start tracking your finances.          │ │
│ │                                                         │ │
│ │  [➕ Add Your First Account] [� Quick Tutorial]        │ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ ⚡ Quick Setup Guide                                    │ │
│ │ ☐ Add your bank accounts (0/3 recommended)             │ │
│ │ ☐ Import your recent transactions                       │ │
│ │ ☐ Set up your first budget                             │ │
│ │ ☐ Define your financial goals                          │ │
│ └─────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

**For Active User (With Real Financial Data):**
```
┌─────────────────────────────────────────────────────────────┐
│ 💰 FinTracker    [🔔 3] [👤 John D ▼] [Logout]             │
├─────────────────────────────────────────────────────────────┤
│ [Dashboard] [Accounts] [Transactions] [Budgets] [Reports]    │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│ 👋 Good {timeOfDay}, {user.firstName}!    📅 {currentDate} │
│ 💡 {personalizedInsight}                                    │
│                                                             │
│ ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌─────────┐│
│ │💳 Net Worth │ │📈 Income    │ │📉 Expenses  │ │🎯Budget ││
│ │{netWorth}   │ │{monthIncome}│ │{monthExpense│ │{budgetPct││
│ │{changeΔ}    │ │  This Month │ │  This Month │ │{status} ││
│ └─────────────┘ └─────────────┘ └─────────────┘ └─────────┘│
│                                                             │
│ ┌─────────────────────────────────┐ ┌─────────────────────┐ │
│ │ 📊 Spending Overview            │ │ ⚡ Quick Actions    │ │
│ │ ┌─────────────────────────────┐ │ │ [➕ Add Transaction]│ │
│ │ │     📈 Chart Area           │ │ │ [🏦 Add Account]   │ │
│ │ │  (Monthly spending trends)   │ │ │ [💰 Transfer Money]│ │
│ │ └─────────────────────────────┘ │ │ [📋 Set Budget]    │ │
│ └─────────────────────────────────┘ └─────────────────────┘ │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 💳 Account Summary                                      │ │
│ │ Checking (****1234)     $2,450.00    [View Details]    │ │
│ │ Savings  (****5678)     $8,900.00    [View Details]    │ │
│ │ Credit   (****9012)    -$1,200.00    [View Details]    │ │
│ │                                      [+ Add Account]   │ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 🕒 Recent Transactions                  [View All]      │ │
│ │ Sep 19  🍕 Pizza Palace        -$15.99  Food           │ │
│ │ Sep 18  💰 Salary Deposit    +$2,500.00  Income        │ │
│ │ Sep 17  ⛽ Gas Station        -$45.00   Transport      │ │
│ │ Sep 16  🏪 Grocery Store      -$85.50   Food           │ │
│ └─────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

**🎯 PERSONALIZED BACKEND INTEGRATION:**
```javascript
// Dashboard loads completely personalized data for logged-in user
GET /api/v1/dashboard/personalized-summary
Authorization: Bearer {jwt_token}
→ {
  user: {
    firstName: "John", 
    lastName: "Doe",
    memberSince: "2023-01-15",
    lastLogin: "2025-09-20T08:30:00Z"
  },
  hasAccounts: true,
  hasTransactions: true,
  hasBudgets: false, // User hasn't set budgets yet
  netWorth: 15450.75,
  monthlyIncome: 5200.00,
  monthlyExpenses: 3150.25,
  budgetProgress: null, // No budgets set
  personalizedInsight: "You saved $2,049 this month - great job!",
  timeBasedGreeting: "Good morning" // Based on server time
}

// Account data filtered by user_id from JWT token
GET /api/v1/accounts/user-summary
→ SQL: SELECT * FROM finance.accounts WHERE user_id = {tokenUserId}
→ [
  {id: 1, name: "John's Checking", balance: 2450.75, type: "checking"},
  {id: 2, name: "Emergency Fund", balance: 8900.00, type: "savings"},
  {id: 3, name: "Chase Sapphire", balance: -1200.00, type: "credit"}
]

// User's personal transaction history only
GET /api/v1/transactions/user-recent?limit=5
→ SQL: SELECT t.* FROM finance.transactions t 
       JOIN finance.accounts a ON t.account_id = a.account_id
       WHERE a.user_id = {tokenUserId} 
       ORDER BY t.transaction_date DESC

// Smart category suggestions based on user's transaction history
GET /api/v1/analytics/user-spending-patterns
→ Analyzes user's past transactions to suggest budgets and categories
```

---

### 🏦 **Accounts Page** (`/accounts`)
```
┌─────────────────────────────────────────────────────────────┐
│ 💰 FinTracker    [🔔] [👤 John D ▼] [Logout]               │
├─────────────────────────────────────────────────────────────┤
│ [Dashboard] [Accounts] [Transactions] [Budgets] [Reports]    │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│ 🏦 My Accounts                           [➕ Add Account]   │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 💳 Checking Account                    [⚙️] [📊] [✏️]  │ │
│ │ Bank of America ****1234                                │ │
│ │ Current Balance: $2,450.00              Available: $2,450│ │
│ │ Last Transaction: Sep 19, 2025                          │ │
│ │ ───────────────────────────────────────────────────────── │ │
│ │ Recent: $15.99 Pizza • $45.00 Gas • $85.50 Grocery     │ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 💰 Savings Account                     [⚙️] [📊] [✏️]  │ │
│ │ Chase Bank ****5678                                     │ │
│ │ Current Balance: $8,900.00             Interest: 2.5%   │ │
│ │ Monthly Growth: +$18.54                                 │ │
│ │ ───────────────────────────────────────────────────────── │ │
│ │ Goal: Emergency Fund (6 months) - 78% complete         │ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 💳 Credit Card                         [⚙️] [📊] [✏️]  │ │
│ │ Chase Sapphire ****9012                                 │ │
│ │ Current Balance: -$1,200.00            Limit: $5,000   │ │
│ │ Available Credit: $3,800.00            Due: Oct 15     │ │
│ │ ───────────────────────────────────────────────────────── │ │
│ │ ⚠️  Payment Due Soon: $1,200.00         [Pay Now]      │ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│     [Transfer Between Accounts] [Account Settings]          │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

**Account Details Modal:**
```
┌─────────────────────────────────────┐
│ ✖️  Account Details                  │
├─────────────────────────────────────┤
│ 📊 Balance History (30 days)        │
│ ┌─────────────────────────────────┐ │
│ │      📈 Balance Trend Chart     │ │
│ │   $2,500 ┌─┐                   │ │
│ │   $2,400 │ └┐                  │ │
│ │   $2,300 │  └─┐                │ │
│ │   $2,200 │    └─┐              │ │
│ └─────────────────────────────────┘ │
│                                     │
│ 💰 Account Information              │
│ Type: Checking Account              │
│ Bank: Bank of America               │
│ Account #: ****1234                 │
│ Routing #: ****5678                 │
│ Opened: Jan 15, 2023                │
│                                     │
│      [Edit Account] [Close]         │
└─────────────────────────────────────┘
```

**Backend Integration:**
```javascript
// Accounts API
GET /api/v1/accounts
→ All user accounts with balances

GET /api/v1/accounts/:id
→ Specific account details + recent transactions

POST /api/v1/accounts
→ Create new account

PUT /api/v1/accounts/:id
→ Update account information

GET /api/v1/accounts/:id/balance-history?days=30
→ Balance history for charts
```

---

### 💳 **Transactions Page** (`/transactions`)
```
┌─────────────────────────────────────────────────────────────┐
│ 💰 FinTracker    [🔔] [👤 John D ▼] [Logout]               │
├─────────────────────────────────────────────────────────────┤
│ [Dashboard] [Accounts] [Transactions] [Budgets] [Reports]    │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│ 💳 Transactions                        [➕ Add Transaction] │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 🔍 Search & Filter                                      │ │
│ │ Search: [____________] 📅 [This Month ▼] 🏷️ [All ▼]   │ │
│ │ Account: [All Accounts ▼] Amount: [$___] to [$___]     │ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ Date     | Description    | Category | Account | Amount  │ │
│ ├─────────────────────────────────────────────────────────┤ │
│ │ Sep 19   │ 🍕 Pizza Palace│ Food    │Checking │ -$15.99││ │
│ │ Sep 18   │ 💰 Salary      │ Income  │Checking │+$2,500 ││ │
│ │ Sep 17   │ ⛽ Gas Station │Transport│Credit   │ -$45.00││ │
│ │ Sep 16   │ 🏪 Grocery     │ Food    │Checking │ -$85.50││ │
│ │ Sep 15   │ 💡 Electric    │Utilities│Checking │-$125.00││ │
│ │ Sep 14   │ 🎬 Netflix     │Entertain│Credit   │ -$15.99││ │
│ │ Sep 13   │ 🚗 Car Payment │Transport│Checking │-$350.00││ │
│ │ ─────────┼────────────────┼─────────┼─────────┼────────││ │
│ │          │                │         │   Total │+$1,863 ││ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 📊 Transaction Analytics                                │ │
│ │ This Month: Income $2,500 | Expenses $1,637 | Net +$863│ │
│ │ Top Category: Food ($101.49) | Avg Transaction: $73.21 │ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│      [Export CSV] [Print Statement] [Bulk Actions]          │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

**Add Transaction Modal:**
```
┌─────────────────────────────────────┐
│ ✖️  Add New Transaction              │
├─────────────────────────────────────┤
│ 📅 Date: [Sep 20, 2025    ]        │
│ 💰 Amount: [$______]  💸💰          │
│ 🏷️  Category: [Select...  ▼]       │
│ 🏦 Account: [Checking     ▼]        │
│ 📝 Description: [____________]       │
│ 📄 Notes: [_________________]        │
│ 📎 Receipt: [Choose File...]         │
│                                     │
│     [Save Transaction] [Cancel]     │
└─────────────────────────────────────┘
```

**Backend Integration:**
```javascript
// Transactions API
GET /api/v1/transactions?page=1&limit=20&account=all&category=all&month=current
→ Paginated transactions with filters

POST /api/v1/transactions
→ Create new transaction (triggers balance updates)

PUT /api/v1/transactions/:id
→ Update transaction

DELETE /api/v1/transactions/:id
→ Delete transaction (with balance recalculation)

GET /api/v1/transactions/analytics?period=month
→ Transaction analytics and insights
```

---

### 💰 **Budgets Page** (`/budgets`)
```
┌─────────────────────────────────────────────────────────────┐
│ 💰 FinTracker    [🔔] [👤 John D ▼] [Logout]               │
├─────────────────────────────────────────────────────────────┤
│ [Dashboard] [Accounts] [Transactions] [Budgets] [Reports]    │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│ 💰 Monthly Budgets - September 2025   [➕ Create Budget]   │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 🎯 Budget Overview                                      │ │
│ │ Total Budgeted: $2,800 | Spent: $2,100 | Remaining: $700│ │
│ │ ████████████████░░░░ 75% of budget used                │ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 🍕 Food & Dining                       [⚙️] [📊] [✏️] │ │
│ │ Budget: $400 | Spent: $287.50 | Left: $112.50          │ │
│ │ ████████████████░░░░ 72% used                          │ │
│ │ Last: Pizza Palace $15.99 • Grocery $85.50             │ │
│ │ ✅ On track - $18.75 below average                     │ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 🚗 Transportation                      [⚙️] [📊] [✏️] │ │
│ │ Budget: $300 | Spent: $395.00 | Over: $95.00           │ │
│ │ ████████████████████░ 132% used                        │ │
│ │ Last: Gas $45.00 • Car Payment $350.00                 │ │
│ │ ⚠️  Over budget! Consider adjusting                     │ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 💡 Utilities                           [⚙️] [📊] [✏️] │ │
│ │ Budget: $200 | Spent: $125.00 | Left: $75.00           │ │
│ │ ████████████░░░░░░░░ 63% used                          │ │
│ │ Last: Electric Bill $125.00                             │ │
│ │ ✅ Under budget - Great job!                           │ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 🎬 Entertainment                       [⚙️] [📊] [✏️] │ │
│ │ Budget: $150 | Spent: $45.99 | Left: $104.01           │ │
│ │ ██████░░░░░░░░░░░░░░░ 31% used                          │ │
│ │ Last: Netflix $15.99 • Movie $30.00                     │ │
│ │ ✅ Well under budget                                   │ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│        [Budget Settings] [View History] [Export Report]     │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

**Create Budget Modal:**
```
┌─────────────────────────────────────┐
│ ✖️  Create New Budget                │
├─────────────────────────────────────┤
│ 📅 Period: [September 2025 ▼]      │
│ 🏷️  Category: [Food & Dining ▼]     │
│ 💰 Budget Amount: [$400.00]         │
│ 🎯 Goal: [Save money on dining]     │
│ 📊 Base on: [Last 3 months avg]     │
│ 🔔 Alerts: [x] 75% [x] 90% [x] 100%│
│                                     │
│     [Create Budget] [Cancel]        │
└─────────────────────────────────────┘
```

**Backend Integration:**
```javascript
// Budgets API
GET /api/v1/budgets?month=current
→ All budgets for current month with spending progress

POST /api/v1/budgets
→ Create new budget

PUT /api/v1/budgets/:id
→ Update budget

GET /api/v1/budgets/:id/progress
→ Real-time budget progress and alerts

GET /api/v1/budgets/analytics?period=month
→ Budget performance analytics
```

---

### 📊 **Reports & Analytics Page** (`/reports`)
```
┌─────────────────────────────────────────────────────────────┐
│ 💰 FinTracker    [🔔] [👤 John D ▼] [Logout]               │
├─────────────────────────────────────────────────────────────┤
│ [Dashboard] [Accounts] [Transactions] [Budgets] [Reports]    │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│ 📊 Financial Reports & Analytics     📅 [Last 6 Months ▼] │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 📈 Income vs Expenses Trend                             │ │
│ │ ┌─────────────────────────────────────────────────────┐ │ │
│ │ │ $6K ┌─Income─┐                                      │ │ │
│ │ │ $5K │       └─┐                                    │ │ │
│ │ │ $4K │         └──┐                                 │ │ │
│ │ │ $3K │ ┌─Expenses──└─┐                              │ │ │
│ │ │ $2K └─┘            └─┐                            │ │ │
│ │ │ Apr May Jun Jul Aug Sep                           │ │ │
│ │ └─────────────────────────────────────────────────────┘ │ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│ ┌─────────────────────────┐ ┌─────────────────────────────┐ │
│ │ 🥧 Spending by Category │ │ 📊 Net Worth Growth         │ │
│ │ ┌─────────────────────┐ │ │ ┌─────────────────────────┐ │ │
│ │ │  🍕 Food 35%        │ │ │ │  $20K ┌─┐              │ │ │
│ │ │  🚗 Transport 25%   │ │ │ │  $15K │ └─┐            │ │ │
│ │ │  💡 Utilities 15%   │ │ │ │  $10K │   └──┐         │ │ │
│ │ │  🎬 Entertainment10%│ │ │ │  $5K  │      └─┐       │ │ │
│ │ │  🏥 Healthcare 8%   │ │ │ │  $0   └────────┘       │ │ │
│ │ │  Other 7%           │ │ │ │  Apr May Jun Jul Aug Sep│ │ │
│ │ └─────────────────────┘ │ │ └─────────────────────────┘ │ │
│ └─────────────────────────┘ └─────────────────────────────┘ │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 💰 Financial Summary                                    │ │
│ │ Total Income (6 months):     $31,200.00                │ │
│ │ Total Expenses (6 months):   $18,450.00                │ │
│ │ Net Savings:                 $12,750.00                │ │
│ │ Savings Rate:                40.87%                    │ │
│ │ Average Monthly Income:      $5,200.00                 │ │
│ │ Average Monthly Expenses:    $3,075.00                 │ │
│ │ Largest Expense Category:    Food & Dining             │ │
│ │ Budget Adherence Rate:       87%                       │ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│ ┌─────────────────────────────────────────────────────────┐ │
│ │ 🎯 Financial Goals Progress                             │ │
│ │ Emergency Fund (Goal: $10,000)    ████████░░ 89% $8,900│ │
│ │ Vacation Fund (Goal: $3,000)      ████░░░░░░ 40% $1,200│ │
│ │ New Car Fund (Goal: $15,000)      ██░░░░░░░░ 20% $3,000│ │
│ └─────────────────────────────────────────────────────────┘ │
│                                                             │
│     [Export PDF] [Export Excel] [Schedule Email Reports]    │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

**Backend Integration:**
```javascript
// Reports API
GET /api/v1/reports/income-expenses?period=6months
→ Income vs expenses trend data

GET /api/v1/reports/spending-by-category?period=6months
→ Category breakdown for pie chart

GET /api/v1/reports/net-worth-growth?period=6months
→ Net worth progression over time

GET /api/v1/reports/financial-summary?period=6months
→ Complete financial summary metrics

GET /api/v1/reports/export?format=pdf&period=6months
→ Generate and download PDF report
```

---

## 🎨 **Design System & UI Components**

### Color Palette
```css
:root {
  /* Primary Colors */
  --primary-blue: #2563eb;
  --primary-green: #16a34a;
  --primary-red: #dc2626;
  --primary-orange: #ea580c;
  
  /* Neutral Colors */
  --gray-50: #f9fafb;
  --gray-100: #f3f4f6;
  --gray-200: #e5e7eb;
  --gray-600: #4b5563;
  --gray-900: #111827;
  
  /* Success/Warning/Error */
  --success: #10b981;
  --warning: #f59e0b;
  --error: #ef4444;
  
  /* Background */
  --bg-primary: #ffffff;
  --bg-secondary: #f8fafc;
}
```

### Typography
```css
/* Headers */
h1 { font-size: 2.5rem; font-weight: 700; } /* Page titles */
h2 { font-size: 1.875rem; font-weight: 600; } /* Section headers */
h3 { font-size: 1.5rem; font-weight: 600; } /* Card titles */

/* Body Text */
body { font-size: 1rem; line-height: 1.6; font-family: 'Inter', sans-serif; }
.text-sm { font-size: 0.875rem; } /* Small text */
.text-lg { font-size: 1.125rem; } /* Large text */
```

### Component Library
```javascript
// Reusable Components
- Button (Primary, Secondary, Danger, Ghost)
- Card (with header, body, footer)
- Modal (for forms and details)
- DataTable (sortable, filterable)
- Chart (Line, Bar, Pie, Donut)
- Form (Input, Select, DatePicker, FileUpload)
- Alert (Success, Warning, Error, Info)
- Badge (Status indicators)
- Avatar (User profile)
- Navigation (Sidebar, Breadcrumbs, Tabs)
- Loading (Skeleton, Spinner)
```

---

## 🔄 **State Management & Data Flow**

### React Context Structure
```javascript
// Authentication Context
{
  user: { id, username, email, fullName },
  token: "jwt-token",
  isAuthenticated: boolean,
  login: function,
  logout: function,
  register: function
}

// Application Context
{
  accounts: [...],
  transactions: [...],
  budgets: [...],
  categories: [...],
  loading: boolean,
  error: string|null
}

// UI Context
{
  sidebarOpen: boolean,
  activeTab: string,
  notifications: [...],
  theme: 'light'|'dark'
}
```

### API Integration Pattern
```javascript
// Custom Hooks for API calls
useAccounts() → { accounts, loading, error, refetch }
useTransactions(filters) → { transactions, loading, error, addTransaction }
useBudgets(month) → { budgets, loading, error, updateBudget }
useReports(period) → { reports, loading, error, exportReport }

// Error Handling
try {
  const response = await api.get('/accounts');
  setData(response.data);
} catch (error) {
  showNotification('Error loading accounts', 'error');
  console.error(error);
}
```

---

## 🎯 **COMPREHENSIVE PERSONALIZATION LOGIC**

### **🔐 User-Centric Data Security**
```javascript
// Every API call includes JWT token validation
// All database queries filtered by authenticated user's ID
const authenticatedUserId = jwt.decode(token).user_id;

// Example: Getting user's accounts
SELECT a.*, at.type_name 
FROM finance.accounts a
JOIN finance.account_types at ON a.account_type_id = at.type_id
WHERE a.user_id = $1  -- Only THIS user's accounts
ORDER BY a.date_created;
```

### **🎨 Dynamic UI States Based on User Data**

#### **1. Empty State Personalization**
```javascript
// Dashboard adapts based on what user has/doesn't have
const userDataStatus = {
  hasAccounts: accounts.length > 0,
  hasTransactions: transactions.length > 0,
  hasBudgets: budgets.length > 0,
  hasGoals: goals.length > 0
};

// UI Logic
if (!hasAccounts) {
  showComponent('WelcomeSetupFlow');
} else if (!hasTransactions) {
  showComponent('AddFirstTransactionPrompt');  
} else if (!hasBudgets) {
  showComponent('SuggestBudgetSetup');
} else {
  showComponent('FullDashboard');
}
```

#### **2. Content Personalization**
```javascript
// Personalized greetings based on user data
const greeting = generatePersonalizedGreeting({
  firstName: user.firstName,
  timeOfDay: getTimeOfDay(),
  lastLoginDays: daysSinceLastLogin,
  financialTrend: getRecentFinancialTrend(userId)
});

// Examples:
"Welcome back, Sarah! You haven't logged in for 5 days."
"Good morning, Mike! Your savings grew by $234 since yesterday."
"Hey Jessica! You're $150 over budget this month - let's review."
```

#### **3. Smart Recommendations**
```javascript
// AI-powered insights based on user's transaction patterns
GET /api/v1/insights/personalized
→ {
  spendingAlerts: [
    "You spent 23% more on dining this month vs last month",
    "Your grocery spending is trending upward (+$45 vs avg)"
  ],
  savingOpportunities: [
    "You could save $120/month by reducing subscription services",
    "Consider increasing your emergency fund - currently at 3.2 months"
  ],
  budgetSuggestions: [
    {category: "Food", suggested: 380, current: null, reason: "Based on 3-month average"}
  ]
}
```

### **🏠 Personalized Dashboard Components**

#### **New User Experience:**
```jsx
// First-time user dashboard
{!hasAccounts && (
  <WelcomeFlow 
    userName={user.firstName}
    completionSteps={[
      {id: 1, title: "Add Bank Account", completed: false},
      {id: 2, title: "Import Transactions", completed: false},
      {id: 3, title: "Set First Budget", completed: false}
    ]}
  />
)}
```

#### **Returning User Experience:**
```jsx
// Experienced user dashboard  
{hasAccounts && hasTransactions && (
  <PersonalizedDashboard
    netWorth={calculateNetWorth(userAccounts)}
    monthlyTrend={getMonthlyTrend(userTransactions)}
    upcomingBills={getUpcomingBills(userBudgets)}
    savingsGoals={getUserGoals(userId)}
    recentAlerts={getPersonalizedAlerts(userId)}
  />
)}
```

### **💳 Account-Specific Personalization**

```javascript
// Account cards show user's actual data with smart features
const AccountCard = ({ account, userTransactions }) => {
  const recentTransactions = userTransactions
    .filter(t => t.account_id === account.account_id)
    .slice(0, 3);
    
  const monthlyAverage = calculateMonthlyAverage(
    userTransactions, account.account_id
  );
  
  const balanceTrend = getBalanceTrend(account.account_id, 30);
  
  return (
    <Card>
      <AccountName>{account.account_name}</AccountName>
      <Balance trend={balanceTrend}>{account.current_balance}</Balance>
      <PersonalizedInsight>
        {monthlyAverage > account.current_balance 
          ? "Lower than usual balance" 
          : "Healthy balance level"
        }
      </PersonalizedInsight>
      <RecentTransactions transactions={recentTransactions} />
    </Card>
  );
};
```

### **📊 Personalized Analytics**

#### **User-Specific Spending Categories**
```javascript
// Categories auto-populate from user's actual transaction data
GET /api/v1/analytics/user-categories
→ SQL: SELECT DISTINCT category_name, COUNT(*) as frequency
      FROM finance.transactions t
      JOIN finance.accounts a ON t.account_id = a.account_id  
      WHERE a.user_id = $1
      GROUP BY category_name
      ORDER BY frequency DESC;

// Result shows only categories THIS user actually uses:
→ ["Food & Dining", "Transportation", "Utilities", "Entertainment"]
  // Not generic categories, but user's real spending patterns
```

#### **Personalized Budget Suggestions**
```javascript
// Smart budget recommendations based on user's spending history
const suggestBudgets = async (userId) => {
  const spendingHistory = await getSpendingHistory(userId, 90); // 3 months
  
  return spendingHistory.map(category => ({
    category: category.name,
    suggestedBudget: Math.ceil(category.avgMonthly * 1.1), // 10% buffer
    confidence: category.consistency > 0.8 ? 'high' : 'medium',
    reasoning: `Based on your ${category.transactionCount} transactions averaging $${category.avgMonthly}/month`
  }));
};
```

### **🎯 Goal Tracking Personalization**

```javascript
// Goals tied to user's actual account balances
const PersonalizedGoals = ({ userId }) => {
  const [userGoals, setUserGoals] = useState([]);
  const [accounts, setAccounts] = useState([]);
  
  useEffect(() => {
    // Get user's real account data for goal tracking
    Promise.all([
      api.get(`/goals/user/${userId}`),
      api.get(`/accounts/user/${userId}`)
    ]).then(([goalsRes, accountsRes]) => {
      const goalsWithProgress = goalsRes.data.map(goal => ({
        ...goal,
        currentAmount: goal.linkedAccountId 
          ? accountsRes.data.find(a => a.id === goal.linkedAccountId)?.balance 
          : goal.currentAmount,
        progressPercent: (goal.currentAmount / goal.targetAmount) * 100
      }));
      
      setUserGoals(goalsWithProgress);
    });
  }, [userId]);
  
  return (
    <GoalsList>
      {userGoals.map(goal => (
        <GoalCard 
          key={goal.id}
          title={goal.name}
          target={goal.targetAmount}
          current={goal.currentAmount}  // Real account balance
          progress={goal.progressPercent}
          estimatedCompletion={calculateCompletionDate(goal)}
        />
      ))}
    </GoalsList>
  );
};
```

### **🔔 Personalized Notifications**

```javascript
// Smart alerts based on user's financial patterns
const generatePersonalizedAlerts = async (userId) => {
  const userFinancialProfile = await getUserFinancialProfile(userId);
  const alerts = [];
  
  // Budget overspending alert
  if (userFinancialProfile.monthlySpending > userFinancialProfile.monthlyBudget) {
    alerts.push({
      type: 'warning',
      message: `You're $${userFinancialProfile.monthlySpending - userFinancialProfile.monthlyBudget} over budget this month`,
      action: 'Review spending',
      priority: 'high'
    });
  }
  
  // Unusual spending pattern
  if (userFinancialProfile.thisMonthSpending > userFinancialProfile.avgMonthlySpending * 1.2) {
    alerts.push({
      type: 'info', 
      message: `Your spending is 20% higher than usual this month`,
      action: 'View breakdown',
      priority: 'medium'
    });
  }
  
  // Bill due reminder (from user's recurring transactions)
  const upcomingBills = await getUpcomingBills(userId);
  upcomingBills.forEach(bill => {
    alerts.push({
      type: 'reminder',
      message: `${bill.description} payment of $${bill.amount} due in ${bill.daysUntilDue} days`,
      action: 'Pay now',
      priority: bill.daysUntilDue <= 3 ? 'high' : 'low'
    });
  });
  
  return alerts;
};
```

### **📱 Mobile Personalization**

```javascript
// Mobile UI prioritizes user's most important data
const MobileDashboard = ({ user, accounts, transactions }) => {
  // Show user's primary account first (most frequently used)
  const primaryAccount = accounts.sort((a, b) => 
    b.transactionCount - a.transactionCount
  )[0];
  
  // Show categories user actually spends in
  const userCategories = [...new Set(
    transactions.map(t => t.category_name)
  )].slice(0, 5);
  
  return (
    <MobileLayout>
      <QuickBalance account={primaryAccount} />
      <RecentActivity transactions={transactions.slice(0, 3)} />
      <QuickActions categories={userCategories} />
    </MobileLayout>
  );
};
```

This personalization ensures that every user sees a completely tailored experience based on their actual financial data, making the app highly relevant and useful for their specific situation.

---

## 📱 **Responsive Design Strategy**

### Breakpoints
```css
/* Mobile First Approach */
sm: 640px   /* Tablet */
md: 768px   /* Small laptop */
lg: 1024px  /* Desktop */
xl: 1280px  /* Large desktop */
```

### Mobile Adaptations
- **Navigation:** Hamburger menu with slide-out drawer
- **Tables:** Horizontal scroll + card view option
- **Charts:** Simplified charts with touch interactions
- **Forms:** Full-width inputs with larger touch targets
- **Dashboard:** Stack cards vertically, prioritize key metrics

---

## 🚀 **Performance & Optimization**

### Frontend Optimization
- **Code Splitting:** Lazy load pages and components
- **Caching:** React Query for API response caching
- **Images:** WebP format with fallbacks
- **Bundle:** Tree shaking and minification
- **Loading:** Skeleton screens and progressive loading

### Backend Optimization  
- **Database:** Proper indexing on frequently queried columns
- **Caching:** Redis for session and frequently accessed data
- **Pagination:** Limit API responses to reasonable sizes
- **Validation:** Input validation to prevent unnecessary processing
- **Monitoring:** Request logging and performance metrics

---

This comprehensive design provides a professional, user-friendly interface that competitors like Mint or Personal Capital would be proud of. The workflow is intuitive, the features are well-organized, and the backend integration is clearly defined for each component.

Would you like me to start implementing any specific part of this design, or would you prefer to see more detailed wireframes for any particular section?
