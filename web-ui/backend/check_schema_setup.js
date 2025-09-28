require('dotenv').config();
const { pool } = require('./config/database');

async function checkSchemaSetup() {
    try {
        // Check current search path
        const searchPathResult = await pool.query('SHOW search_path');
        console.log('Current search_path:', searchPathResult.rows[0].search_path);
        
        // Check what schemas exist
        const schemasResult = await pool.query(`
            SELECT schema_name 
            FROM information_schema.schemata 
            WHERE schema_name IN ('public', 'finance')
            ORDER BY schema_name
        `);
        
        console.log('\nAvailable schemas:');
        schemasResult.rows.forEach(row => {
            console.log(`- ${row.schema_name}`);
        });
        
        // Check if budgets table exists in finance schema
        const budgetTableResult = await pool.query(`
            SELECT table_schema, table_name 
            FROM information_schema.tables 
            WHERE table_name = 'budgets'
        `);
        
        console.log('\nBudgets table location:');
        budgetTableResult.rows.forEach(row => {
            console.log(`- ${row.table_schema}.${row.table_name}`);
        });
        
        // Try to query budgets table with schema prefix
        try {
            const budgetsResult = await pool.query(`
                SELECT COUNT(*) as budget_count
                FROM finance.budgets
            `);
            console.log(`\n✅ finance.budgets table accessible - contains ${budgetsResult.rows[0].budget_count} records`);
        } catch (error) {
            console.log(`\n❌ Cannot access finance.budgets:`, error.message);
        }
        
        // Set search path to include finance schema and test
        await pool.query('SET search_path TO finance, public');
        console.log('\n🔧 Updated search_path to "finance, public"');
        
        // Test if we can now access budgets without schema prefix
        try {
            const budgetsResult2 = await pool.query(`
                SELECT COUNT(*) as budget_count
                FROM budgets
            `);
            console.log(`✅ budgets table now accessible without schema prefix - contains ${budgetsResult2.rows[0].budget_count} records`);
        } catch (error) {
            console.log(`❌ Still cannot access budgets without prefix:`, error.message);
        }
        
        process.exit(0);
    } catch (error) {
        console.error('Error:', error.message);
        process.exit(1);
    }
}

checkSchemaSetup();