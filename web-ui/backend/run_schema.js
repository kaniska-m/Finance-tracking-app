require('dotenv').config();
const { pool } = require('./config/database');
const fs = require('fs');
const path = require('path');

async function runSchemaFiles() {
    try {
        console.log('🚀 Starting database schema creation...\n');
        
        const schemaDir = 'C:\\DBMS\\project\\sql\\schema';
        
        // Files to run in order
        const schemaFiles = [
            '02_create_tables.sql',
            '03_create_indexes.sql', 
            '04_create_constraints.sql'
        ];
        
        for (const fileName of schemaFiles) {
            const filePath = path.join(schemaDir, fileName);
            
            if (fs.existsSync(filePath)) {
                console.log(`📁 Running ${fileName}...`);
                const sqlContent = fs.readFileSync(filePath, 'utf8');
                
                try {
                    await pool.query(sqlContent);
                    console.log(`✅ ${fileName} executed successfully`);
                } catch (error) {
                    console.log(`❌ Error in ${fileName}:`, error.message);
                    // Continue with other files even if one fails
                }
            } else {
                console.log(`⚠️  ${fileName} not found, skipping...`);
            }
            
            console.log(''); // Add blank line
        }
        
        // Verify tables were created
        console.log('🔍 Checking created tables...');
        const tablesResult = await pool.query(`
            SELECT table_name, table_schema
            FROM information_schema.tables 
            WHERE table_schema IN ('public', 'finance')
            ORDER BY table_schema, table_name
        `);
        
        console.log('\n📊 Created tables:');
        tablesResult.rows.forEach(row => {
            console.log(`- ${row.table_schema}.${row.table_name}`);
        });
        
        process.exit(0);
    } catch (error) {
        console.error('❌ Fatal error:', error.message);
        process.exit(1);
    }
}

runSchemaFiles();