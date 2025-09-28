require('dotenv').config();
const { Pool } = require('pg');

// Use postgres user to create the function
const adminPool = new Pool({
    host: 'localhost',
    port: 5432,
    database: 'personal_finance_tracker',
    user: 'postgres',
    password: 'Mkaniska@123'  // Using the admin password
});

async function createFunctionAsAdmin() {
    console.log('🔧 Creating missing function with admin privileges...');
    
    const client = await adminPool.connect();
    
    try {
        // Set the schema and create the function
        await client.query('SET search_path TO finance, public');
        
        const functionSQL = `
        CREATE OR REPLACE FUNCTION refresh_budget_category_spent_amount(p_budget_category_id INTEGER)
        RETURNS DECIMAL(15,2) AS $$
        DECLARE
            v_spent_amount DECIMAL(15,2);
            v_allocation_record RECORD;
        BEGIN
            -- Get budget category and budget info
            SELECT bc.*, b.user_id, b.start_date, b.end_date INTO v_allocation_record
            FROM budget_categories bc
            JOIN budgets b ON bc.budget_id = b.budget_id
            WHERE bc.budget_category_id = p_budget_category_id;
            
            IF NOT FOUND THEN
                RAISE EXCEPTION 'Budget category allocation not found';
            END IF;
            
            -- Calculate spent amount
            SELECT COALESCE(SUM(t.amount), 0) INTO v_spent_amount
            FROM transactions t
            JOIN accounts a ON t.account_id = a.account_id
            WHERE a.user_id = v_allocation_record.user_id
            AND t.category_id = v_allocation_record.category_id
            AND t.transaction_type = 'EXPENSE'
            AND t.transaction_date >= v_allocation_record.start_date
            AND t.transaction_date <= v_allocation_record.end_date;
            
            -- Update spent amount
            UPDATE budget_categories 
            SET spent_amount = v_spent_amount
            WHERE budget_category_id = p_budget_category_id;
            
            RETURN v_spent_amount;
        END;
        $$ LANGUAGE plpgsql;
        `;
        
        await client.query(functionSQL);
        console.log('✅ Function created successfully!');
        
        // Grant permissions to finance_user
        await client.query('GRANT EXECUTE ON FUNCTION refresh_budget_category_spent_amount(INTEGER) TO finance_user');
        console.log('✅ Permissions granted to finance_user');
        
        // Verify the function exists
        const checkResult = await client.query(`
            SELECT proname FROM pg_proc 
            WHERE proname = 'refresh_budget_category_spent_amount'
        `);
        
        console.log('✅ Function verification:', checkResult.rows.length > 0 ? 'EXISTS' : 'STILL MISSING');
        
    } catch (error) {
        console.log('❌ Error:', error.message);
        console.log('Code:', error.code);
    } finally {
        client.release();
        await adminPool.end();
    }
}

createFunctionAsAdmin().then(() => {
    console.log('\n🎉 Function creation process completed!');
    process.exit(0);
}).catch(error => {
    console.log('❌ Admin function creation failed:', error.message);
    process.exit(1);
});