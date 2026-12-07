-- ===============================
-- STEP 2. Data Understanding 
-- ===============================
-- 2.1 Total number of transactions 
select count(*) 
from transactions; 
-- 2.2 Preview the dataset 
select * 
from transactions 
limit 10; 
-- 2.3 check column names and data types 
select column_name, data_type 
from information_schema. columns 
where table_name = 'transactions'; 
-- 2.4 Understand Column Meanings 
