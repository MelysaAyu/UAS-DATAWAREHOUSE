-- 4.1 Cek isi bronze.analyst_users (data asli, sebelum masking)
SELECT * FROM `uas-dwh-olist-516715.bronze.analyst_users`;

-- 4.2 Buat view masking gold.v_analyst_users_masked
CREATE OR REPLACE VIEW `uas-dwh-olist-516715.gold.v_analyst_users_masked` AS
SELECT
  user_id,
  nama,
  CONCAT(SUBSTR(email, 1, 2), '***@***.', REGEXP_EXTRACT(email, r'\.([^.]+)$')) AS email,
  CONCAT(REPEAT('*', LENGTH(CAST(no_hp AS STRING)) - 4), RIGHT(CAST(no_hp AS STRING), 4)) AS no_hp,
  role
FROM `uas-dwh-olist-516715.bronze.analyst_users`;

-- 4.3 Hasil view masking (sesudah)
SELECT * FROM `uas-dwh-olist-516715.gold.v_analyst_users_masked`;
