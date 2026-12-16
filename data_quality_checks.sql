-- Q1. Orders per month.
-- Which months have very few orders?
USE olist_ecommerce;
SELECT DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS order_month,
COUNT(order_id) AS order_count
FROM orders
GROUP BY order_month
ORDER BY order_month;

-- Q2. Show the count and percentage for share of orders in each status?
USE olist_ecommerce;
SELECT order_status,
COUNT(*) AS orders,
ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_orders
FROM orders
GROUP BY order_status
ORDER BY orders DESC;

-- Q3. Delivered orders with no delivery date?
USE olist_ecommerce;
SELECT * FROM orders
WHERE order_status = 'delivered'
AND order_delivered_customer_date IS NULL;

-- Q4. delivered before purchased?
USE olist_ecommerce;
SELECT COUNT(*) FROM orders
WHERE order_status = 'delivered'
AND order_delivered_customer_date < order_purchase_timestamp;

-- Q5. Orders with no items?
USE olist_ecommerce;
SELECT o.order_status, COUNT(*) AS orders_without_items
FROM orders o
LEFT JOIN order_items oi ON oi.order_id = o.order_id
WHERE oi.order_id IS NULL
GROUP BY o.order_status;

-- Q6. Orders with more than one review?
USE olist_ecommerce;
SELECT order_id,
COUNT(*) AS review_count
FROM reviews
GROUP BY order_id
HAVING COUNT(*) > 1;

-- Q7. Products with no category?
USE olist_ecommerce;
SELECT COUNT(*) AS products_without_category
FROM products
WHERE product_category_name IS NULL;

SELECT COUNT(*) FROM products WHERE product_category_name = '';

-- Q8. Categories with no english translation?
USE olist_ecommerce;
SELECT DISTINCT p.product_category_name AS untranslated_category
FROM products AS p
LEFT JOIN category AS c
       ON c.product_category_name = p.product_category_name
WHERE p.product_category_name IS NOT NULL
  AND c.product_category_name IS NULL;

-- Q9. Count distinct value of customer_id and customer_unique_id?
USE olist_ecommerce;
SELECT 
COUNT(DISTINCT customer_id) AS cust_ids,
COUNT(DISTINCT customer_unique_id) AS real_customers
FROM customers;

SELECT product_category_name, LENGTH(product_category_name) AS len
FROM category
WHERE product_category_name IN ('casa_construcao', 'agro_industria_e_comercio',
      'livros_tecnicos', 'instrumentos_musicais', 'moveis_colchao_e_estofado');
      
SELECT c.product_category_name, c.product_category_name_english
FROM category AS c
LEFT JOIN (SELECT DISTINCT product_category_name FROM products) AS p
       ON p.product_category_name = c.product_category_name
WHERE p.product_category_name IS NULL;
