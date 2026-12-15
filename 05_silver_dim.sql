-- 3.2a silver.customers
CREATE OR REPLACE TABLE `uas-dwh-olist-516715.silver.customers` AS
SELECT
  customer_id,
  customer_unique_id,
  LPAD(CAST(customer_zip_code_prefix AS STRING), 5, '0') AS zip_prefix,
  INITCAP(TRIM(customer_city)) AS city,
  UPPER(TRIM(customer_state))  AS state
FROM `uas-dwh-olist-516715.bronze.customers`;

-- 3.2b silver.sellers
CREATE OR REPLACE TABLE `uas-dwh-olist-516715.silver.sellers` AS
SELECT
  seller_id,
  LPAD(CAST(seller_zip_code_prefix AS STRING), 5, '0') AS zip_prefix,
  INITCAP(TRIM(seller_city)) AS city,
  UPPER(TRIM(seller_state))  AS state
FROM `uas-dwh-olist-516715.bronze.sellers`;

-- 3.2c silver.products
-- Catatan: category_translation memakai nama kolom string_field_0 (Portugis)
-- dan string_field_1 (Inggris) karena header CSV tidak terbaca saat upload.
CREATE OR REPLACE TABLE `uas-dwh-olist-516715.silver.products` AS
SELECT
  p.product_id,
  COALESCE(t.string_field_1, p.product_category_name, 'unknown') AS category,
  p.product_photos_qty AS photos_qty,
  p.product_weight_g   AS weight_g
FROM `uas-dwh-olist-516715.bronze.products` p
LEFT JOIN `uas-dwh-olist-516715.bronze.category_translation` t
  ON p.product_category_name = t.string_field_0;