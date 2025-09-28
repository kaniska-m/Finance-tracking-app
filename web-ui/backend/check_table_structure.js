require('dotenv').config();
const { pool } = require('./config/database');

(async () => {
  try {
    const client = await pool.connect();
    await client.query('SET search_path TO finance, public');
    
    console.log('🔍 Checking categories table structure...');
    const structure = await client.query(`
      SELECT column_name, data_type, is_nullable 
      FROM information_schema.columns 
      WHERE table_name = 'categories' AND table_schema = 'finance'
      ORDER BY ordinal_position
    `);
    
    console.log('\n📋 Categories table columns:');
    structure.rows.forEach(row => {
      console.log(`  ${row.column_name} (${row.data_type}) - Nullable: ${row.is_nullable}`);
    });
    
    console.log('\n🔍 Sample category data...');
    const data = await client.query('SELECT * FROM categories WHERE category_id <= 3');
    console.log('Sample data:', JSON.stringify(data.rows, null, 2));
    
    client.release();
    console.log('\n✅ Structure check complete');
    process.exit(0);
  } catch (e) {
    console.log('❌ Error:', e.message);
    process.exit(1);
  }
})();