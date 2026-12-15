SELECT 'orders' AS tabel, COUNT(*) AS baris FROM `uas-dwh-olist-516715.bronze.orders`
UNION ALL SELECT 'customers', COUNT(*) FROM `uas-dwh-olist-516715.bronze.customers`
UNION ALL SELECT 'order_items', COUNT(*) FROM `uas-dwh-olist-516715.bronze.order_items`
UNION ALL SELECT 'order_payments', COUNT(*) FROM `uas-dwh-olist-516715.bronze.order_payments`
UNION ALL SELECT 'order_reviews', COUNT(*) FROM `uas-dwh-olist-516715.bronze.order_reviews`
UNION ALL SELECT 'products', COUNT(*) FROM `uas-dwh-olist-516715.bronze.products`
UNION ALL SELECT 'sellers', COUNT(*) FROM `uas-dwh-olist-516715.bronze.sellers`;