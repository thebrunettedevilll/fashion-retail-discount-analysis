INSERT INTO products(product_id,category,sub_category,production_cost) VALUES (1,'A','B',5);
INSERT INTO stores(store_id,country) VALUES (1,'United States'),(2,'Other');
INSERT INTO discounts VALUES ('2023-12-19','2023-12-24',.5,'Winter',NULL,NULL),('2024-01-05','2024-01-06',.4,'January','A','B');
INSERT INTO transactions_source(product_id,store_id,quantity,unit_price,transaction_date,discount,line_total,currency,transaction_type) VALUES
(1,1,1,20,'2023-12-05',0,20,'USD','Sale'),
(1,1,1,20,'2023-12-14',0,20,'USD','Sale'),
(1,1,2,20,'2023-12-20',.5,20,'USD','Sale'),
(1,1,1,20,'2023-12-30',0,-20,'USD','Return'),
(1,1,1,20,'2023-12-30',0,-20,'USD','Return'),
(1,1,1,15,'2024-01-05',.4,9,'USD','Sale'),
(1,1,1,15,'2024-01-09',0,15,'USD','Sale'),
(1,2,1,15,'2024-02-01',0,15,'EUR','Sale');
