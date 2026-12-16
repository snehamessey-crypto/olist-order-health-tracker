CREATE DATABASE IF NOT EXISTS olist_ecommerce;
USE olist_ecommerce;

DROP TABLE IF EXISTS customers;
CREATE TABLE customers (
    customer_id              VARCHAR(32) PRIMARY KEY,  
    customer_unique_id       VARCHAR(32) NOT NULL,     
    customer_zip_code_prefix VARCHAR(10),
    customer_city            VARCHAR(100),
    customer_state           CHAR(2)
);

USE olist_ecommerce;
LOAD DATA LOCAL INFILE 'C:/Users/Hp/OneDrive/Desktop/E-Commerce Dataset/Customers_Dataset.csv'
INTO TABLE customers
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state);

SELECT COUNT(*) FROM customers;

USE olist_ecommerce;
DROP TABLE IF EXISTS sellers;
CREATE TABLE sellers (
    seller_id              VARCHAR(32) PRIMARY KEY,
    seller_zip_code_prefix VARCHAR(10),
    seller_city            VARCHAR(100),
    seller_state           CHAR(2)
);

USE olist_ecommerce;
LOAD DATA LOCAL INFILE 'C:/Users/Hp/OneDrive/Desktop/E-Commerce Dataset/Sellers_Dataset.csv'
INTO TABLE sellers
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(seller_id, seller_zip_code_prefix, seller_city, seller_state);

SELECT COUNT(*) FROM sellers;
SELECT * FROM sellers LIMIT 5;

USE olist_ecommerce;
DROP TABLE IF EXISTS products;
CREATE TABLE products (
    product_id                 VARCHAR(32) PRIMARY KEY,
    product_category_name      VARCHAR(100),
    product_name_length        INT,   
    product_description_length INT,
    product_photos_qty         INT,
    product_weight_g           INT,
    product_length_cm          INT,
    product_height_cm          INT,
    product_width_cm           INT
);

USE olist_ecommerce;
LOAD DATA LOCAL INFILE 'C:/Users/Hp/OneDrive/Desktop/E-Commerce Dataset/Products_Dataset.csv'
INTO TABLE products
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(product_id, @cat, @name_len, @desc_len, @photos, @weight, @len, @height, @width)
SET product_category_name      = NULLIF(@cat, ''),
    product_name_length        = NULLIF(@name_len, ''),
    product_description_length = NULLIF(@desc_len, ''),
    product_photos_qty         = NULLIF(@photos, ''),
    product_weight_g           = NULLIF(@weight, ''),
    product_length_cm          = NULLIF(@len, ''),
    product_height_cm          = NULLIF(@height, ''),
    product_width_cm           = NULLIF(TRIM(TRAILING '\r' FROM @width), '');

    
SELECT COUNT(*) FROM products WHERE product_category_name IS NULL;   -- 610
SELECT COUNT(*) FROM products WHERE product_category_name = '';      -- 0
SELECT COUNT(*) FROM products WHERE product_weight_g IS NULL;        -- 2

SHOW WARNINGS;

SELECT COUNT(*) FROM products WHERE product_width_cm IS NULL;   -- should be 2    

SELECT COUNT(*) FROM products;
SELECT * FROM products LIMIT 5;

TRUNCATE TABLE products;

USE olist_ecommerce;
DROP TABLE IF EXISTS category;
CREATE TABLE category (
    product_category_name         VARCHAR(100) PRIMARY KEY,
    product_category_name_english VARCHAR(100)
);

USE olist_ecommerce;
LOAD DATA LOCAL INFILE 'C:/Users/Hp/OneDrive/Desktop/E-Commerce Dataset/Category_Dataset.csv'
INTO TABLE category
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(product_category_name, product_category_name_english);

TRUNCATE TABLE category;

SELECT COUNT(*) FROM category;
SELECT * FROM category LIMIT 5;

USE olist_ecommerce;
DROP TABLE IF EXISTS orders;
CREATE TABLE orders (
    order_id                      VARCHAR(32) PRIMARY KEY,
    customer_id                   VARCHAR(32) NOT NULL,
    order_status                  VARCHAR(20),
    order_purchase_timestamp      DATETIME,
    order_approved_at             DATETIME NULL,
    order_delivered_carrier_date  DATETIME NULL,
    order_delivered_customer_date DATETIME NULL,
    order_estimated_delivery_date DATETIME NULL
);

USE olist_ecommerce;
LOAD DATA LOCAL INFILE 'C:/Users/Hp/OneDrive/Desktop/E-Commerce Dataset/Orders_Dataset.csv'
INTO TABLE orders
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES 
(order_id, customer_id, order_status, @purchase_ts, @approved_at, @carrier_date, @customer_date, @estimated_date)
SET 
order_purchase_timestamp      = STR_TO_DATE(NULLIF(@purchase_ts, ''), '%d-%m-%Y %H:%i'),
order_approved_at             = STR_TO_DATE(NULLIF(@approved_at, ''), '%d-%m-%Y %H:%i'),
order_delivered_carrier_date  = STR_TO_DATE(NULLIF(@carrier_date, ''), '%d-%m-%Y %H:%i'),
order_delivered_customer_date = STR_TO_DATE(NULLIF(@customer_date, ''), '%d-%m-%Y %H:%i'),
order_estimated_delivery_date = STR_TO_DATE(NULLIF(@estimated_date, ''), '%d-%m-%Y %H:%i');


SELECT COUNT(*) FROM orders;
SELECT * FROM orders LIMIT 5;

TRUNCATE TABLE orders;

USE olist_ecommerce;
DROP TABLE IF EXISTS order_items;
CREATE TABLE order_items (
    order_id            VARCHAR(32) NOT NULL,
    order_item_id       INT NOT NULL,         
    product_id          VARCHAR(32),
    seller_id           VARCHAR(32),
    shipping_limit_date DATETIME,
    price               DECIMAL(10,2),
    freight_value       DECIMAL(10,2),
    PRIMARY KEY (order_id, order_item_id)
);

USE olist_ecommerce;
LOAD DATA LOCAL INFILE 'C:/Users/Hp/OneDrive/Desktop/E-Commerce Dataset/Orders_item_Dataset.csv'
INTO TABLE order_items
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, order_item_id, product_id, seller_id, @shipping_ld, price, freight_value)
SET shipping_limit_date = STR_TO_DATE(NULLIF(@shipping_ld, ''), '%d-%m-%Y %H:%i');

SELECT COUNT(*) FROM order_items;
SELECT * FROM order_items LIMIT 5;

TRUNCATE TABLE order_items;

USE olist_ecommerce;
DROP TABLE IF EXISTS payments;
CREATE TABLE payments (
    order_id             VARCHAR(32) NOT NULL,
    payment_sequential   INT NOT NULL,
    payment_type         VARCHAR(20),
    payment_installments INT,
    payment_value        DECIMAL(10,2),
    PRIMARY KEY (order_id, payment_sequential)
);

USE olist_ecommerce;
LOAD DATA LOCAL INFILE 'C:/Users/Hp/OneDrive/Desktop/E-Commerce Dataset/Payments_Dataset.csv'
INTO TABLE payments 
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES 
(order_id, payment_sequential, payment_type, payment_installments, payment_value);

SELECT COUNT(*) FROM payments;
SELECT * FROM payments LIMIT 5;

USE olist_ecommerce;
DROP TABLE IF EXISTS reviews;
CREATE TABLE reviews (
    row_id                  INT AUTO_INCREMENT PRIMARY KEY, 
    review_id               VARCHAR(32),
    order_id                VARCHAR(32),
    review_score            TINYINT,
    review_comment_title    VARCHAR(255),
    review_comment_message  TEXT,
    review_creation_date    DATETIME,
    review_answer_timestamp DATETIME
);

USE olist_ecommerce;
LOAD DATA LOCAL INFILE 'C:/Users/Hp/OneDrive/Desktop/E-Commerce Dataset/Reviews_Dataset.csv'
INTO TABLE reviews
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES 
(review_id, order_id, review_score, @title, @message, @creation_d, @answer_ts)
SET
review_comment_title    = NULLIF(@title, ''),
review_comment_message  = NULLIF(@message, ''),
review_creation_date    = STR_TO_DATE(NULLIF(@creation_d, ''), '%d-%m-%Y %H:%i'),
review_answer_timestamp = STR_TO_DATE(NULLIF(@answer_ts, ''), '%d-%m-%Y %H:%i');

SELECT COUNT(*) FROM reviews;
SELECT * FROM reviews LIMIT 10;

SHOW WARNINGS;
TRUNCATE TABLE reviews;

SELECT COUNT(*) FROM reviews WHERE review_score NOT BETWEEN 1 AND 5;
SELECT COUNT(*) FROM reviews WHERE review_creation_date IS NULL;
SELECT * FROM reviews ORDER BY row_id DESC LIMIT 5;

SELECT COUNT(*) FROM products AS p
JOIN category AS c
ON p.product_category_name = c.product_category_name;
