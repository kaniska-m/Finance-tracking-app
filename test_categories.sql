-- Test script to check if categories exist
SET search_path TO finance, public;

-- Check if categories table exists and has data
SELECT 'Categories count: ' || COUNT(*) as result FROM categories;

-- List all system categories  
SELECT category_id, category_name, category_type, is_system 
FROM categories 
WHERE is_system = TRUE
ORDER BY category_type, category_name;