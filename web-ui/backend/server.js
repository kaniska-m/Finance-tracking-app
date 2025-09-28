const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const rateLimit = require('express-rate-limit');
require('dotenv').config();

const { pool, healthCheck } = require('./config/database');
const authRoutes = require('./routes/auth');
const dashboardRoutes = require('./routes/dashboard');
const userRoutes = require('./routes/users');
const accountRoutes = require('./routes/accounts');
const transactionRoutes = require('./routes/transactions');
const transferRoutes = require('./routes/transfers');
const budgetRoutes = require('./routes/budgets');
const reportRoutes = require('./routes/reports');
const { authenticateToken } = require('./middleware/auth');
const { errorHandler } = require('./middleware/errorHandler');

const app = express();
const PORT = process.env.PORT || 5000;

// Security middleware - relaxed for development
app.use(helmet({
    contentSecurityPolicy: {
        directives: {
            defaultSrc: ["'self'"],
            scriptSrc: ["'self'", "'unsafe-inline'"], // Allow inline scripts for development
            styleSrc: ["'self'", "'unsafe-inline'"]   // Allow inline styles
        }
    }
}));

// CORS configuration - Allow multiple origins for development
app.use(cors({
    origin: [
        'http://localhost:3000',
        'http://localhost:3001', 
        'http://127.0.0.1:3000',
        'http://127.0.0.1:3001',
        null // Allow file:// protocol (when opening HTML files directly)
    ],
    credentials: true
}));

// Rate limiting
const limiter = rateLimit({
    windowMs: parseInt(process.env.RATE_LIMIT_WINDOW_MS) || 15 * 60 * 1000, // 15 minutes
    max: parseInt(process.env.RATE_LIMIT_REQUESTS) || 100, // limit each IP to 100 requests per windowMs
    message: 'Too many requests from this IP, please try again later.',
    standardHeaders: true,
    legacyHeaders: false,
});
app.use(limiter);

// Body parsing middleware
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true, limit: '10mb' }));

// Logging middleware
if (process.env.NODE_ENV !== 'test') {
    app.use(morgan('combined'));
}

// Health check endpoint
app.get('/health', async (req, res) => {
    try {
        // Check database connection
        const client = await pool.connect();
        await client.query('SELECT 1');
        client.release();
        
        res.json({
            status: 'healthy',
            database: 'connected',
            timestamp: new Date().toISOString(),
            version: process.env.npm_package_version || '1.0.0'
        });
    } catch (error) {
        console.error('Health check failed:', error);
        res.status(503).json({
            status: 'unhealthy',
            database: 'disconnected',
            error: error.message,
            timestamp: new Date().toISOString()
        });
    }
});

// API routes
const apiPrefix = process.env.API_PREFIX || '/api/v1';

// API info endpoint - must come BEFORE specific routes
app.get(`${apiPrefix}`, (req, res) => {
    res.json({
        message: 'Personal Finance Tracker API v1',
        version: '1.0.0',
        endpoints: {
            auth: {
                register: 'POST /api/v1/auth/register',
                login: 'POST /api/v1/auth/login'
            },
            dashboard: {
                summary: 'GET /api/v1/dashboard/personalized-summary (authenticated)',
                accounts: 'GET /api/v1/dashboard/user-accounts (authenticated)',
                transactions: 'GET /api/v1/dashboard/user-transactions (authenticated)',
                categories: 'GET /api/v1/dashboard/user-categories (authenticated)'
            },
            users: 'GET /api/v1/users (authenticated)',
            accounts: 'GET /api/v1/accounts (authenticated)',
            transactions: 'GET /api/v1/transactions (authenticated)',
            budgets: 'GET /api/v1/budgets (authenticated)',
            reports: 'GET /api/v1/reports (authenticated)'
        },
        status: 'operational'
    });
});

app.use(`${apiPrefix}/auth`, authRoutes);
app.use(`${apiPrefix}/dashboard`, dashboardRoutes);  // Dashboard routes include auth middleware internally
app.use(`${apiPrefix}/users`, authenticateToken, userRoutes);
app.use(`${apiPrefix}/accounts`, authenticateToken, accountRoutes);
app.use(`${apiPrefix}/transactions`, authenticateToken, transactionRoutes);
app.use(`${apiPrefix}/transfers`, authenticateToken, transferRoutes);
app.use(`${apiPrefix}/budgets`, authenticateToken, budgetRoutes);
app.use(`${apiPrefix}/reports`, authenticateToken, reportRoutes);

// Serve test HTML pages
app.get('/test', (req, res) => {
    res.sendFile(__dirname + '/test_registration.html');
});

app.get('/test-login', (req, res) => {
    res.sendFile(__dirname + '/test_dashboard.html');
});

app.get('/test_dashboard.html', (req, res) => {
    res.sendFile(__dirname + '/test_dashboard.html');
});

// Welcome endpoint
app.get('/', (req, res) => {
    res.json({
        message: 'Personal Finance Tracker API',
        version: '1.0.0',
        docs: '/api/v1/docs',
        health: '/health',
        test: '/test'
    });
});

// Error handling middleware (must be last)
app.use(errorHandler);

// 404 handler
app.use('*', (req, res) => {
    res.status(404).json({
        success: false,
        message: 'Route not found',
        path: req.originalUrl
    });
});

// Graceful shutdown
process.on('SIGTERM', async () => {
    console.log('SIGTERM received, shutting down gracefully');
    await pool.end();
    process.exit(0);
});

process.on('SIGINT', async () => {
    console.log('SIGINT received, shutting down gracefully');
    await pool.end();
    process.exit(0);
});

// Start server
if (process.env.NODE_ENV !== 'test') {
    app.listen(PORT, () => {
        console.log(`🚀 Personal Finance Tracker API running on port ${PORT}`);
        console.log(`📊 Environment: ${process.env.NODE_ENV}`);
        console.log(`🔗 Health check: http://localhost:${PORT}/health`);
        console.log(`📖 API Base URL: http://localhost:${PORT}${apiPrefix}`);
    });
}

module.exports = app;