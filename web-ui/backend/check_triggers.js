require('dotenv').config();
const { pool } = require('./config/database');

async function checkTriggers() {
    try {
        console.log('🔍 Checking triggers on budget_categories table...');
        
        const result = await pool.query(`
            SELECT trigger_name, event_manipulation, action_statement 
            FROM information_schema.triggers 
            WHERE event_object_table = 'budget_categories'
        `);
        
        console.log('Triggers found:', result.rows.length);
        result.rows.forEach(row => {
            console.log(`- ${row.trigger_name}: ${row.event_manipulation} -> ${row.action_statement}`);
        });
        
        if (result.rows.length === 0) {
            console.log('No triggers found on budget_categories table');
        }
        
    } catch (error) {
        console.log('Error:', error.message);
    }
}

checkTriggers().then(() => process.exit(0));