USE olist_ecommerce;

-- PART 1: SHRINK EACH TABLE TO ONE ROW PER ORDER
--  1.1  Can order_items be summarised to ONE row per order?
--      Method: GROUP BY order_id, then add up price, freight, count items
--      Expected: both numbers 98,666 (775 orders have no items at all)
WITH items AS (
SELECT order_id,
SUM(price) AS total_price
FROM order_items
GROUP BY order_id
)
SELECT COUNT(*),
COUNT(DISTINCT order_id)
FROM items;

-- 1.2  Can payments be summarised to ONE row per order?
--      An order can be paid in several parts (payment_sequential).
--      Method: GROUP BY order_id, SUM the value, MAX the installments
--      Expected: both numbers 99,440 (one order has no payment record)
WITH payment_totals AS (
SELECT order_id,
SUM(payment_value) AS total_paid,
MAX(payment_installments) AS highest_installments
FROM payments
GROUP BY order_id
)
SELECT COUNT(*),
COUNT(DISTINCT order_id)
FROM payment_summary;

-- 1.3  Which payment type is the MAIN one for each order?
--      Method: ROW_NUMBER() ranks the payments inside each order
--      (biggest value first, payment_sequential breaks ties)
--      then rn = 1 keeps only the top-ranked payment.
--      Expected: both numbers 99,440
WITH main_payment AS (
SELECT order_id,
payment_type
FROM (
SELECT order_id, 
payment_type,
ROW_NUMBER() OVER(PARTITION BY order_id ORDER BY payment_value DESC, payment_sequential) AS rn
FROM payments
) AS ranked
WHERE rn = 1
)
SELECT COUNT(*),
COUNT(DISTINCT order_id) 
FROM main_payment;

-- 1.4  Which single review should count when an order has several?
--      (547 orders have more than one review)
--      Method: ROW_NUMBER() ranks reviews inside each order, newest first
--      (row_id breaks ties), then rn = 1 keeps the latest one.
--      Expected: both numbers about 98,671 (some orders have no review)
WITH latest_review AS (
SELECT order_id, 
review_score
FROM (
SELECT order_id, 
review_score,
ROW_NUMBER() OVER(PARTITION BY order_id ORDER BY review_answer_timestamp DESC, row_id DESC) AS rn
FROM reviews
) AS ranked
WHERE rn = 1
)
SELECT COUNT(*), 
COUNT(DISTINCT order_id) 
FROM latest_review;

-- PART 2: JOIN THE FOUR SMALL TABLES ONTO ORDERS
-- 2.1  Do I still have exactly one row per order after joining?
--      Method: start from orders (every order must survive) and
--      LEFT JOIN customers plus the four one-row-per-order tables.
--      LEFT JOIN keeps orders that have no items or no review.
--      Expected: both numbers 99,441
WITH items AS (
SELECT order_id,
COUNT(*) AS item_count,
SUM(price) AS item_value,
SUM(freight_value) AS freight_value
FROM order_items
GROUP BY order_id
), 
payment_totals AS (
SELECT order_id,
SUM(payment_value) AS payment_value,
MAX(payment_installments) AS max_installments
FROM payments
GROUP BY order_id
),
main_payment AS (
SELECT order_id, payment_type
FROM (
SELECT order_id, payment_type,
ROW_NUMBER() OVER(PARTITION BY order_id ORDER BY payment_value DESC, payment_sequential) AS rn
FROM payments
) AS ranked
  WHERE rn=1
),
latest_review AS (
SELECT order_id, review_score
FROM (
SELECT order_id, review_score,
ROW_NUMBER() OVER(PARTITION BY order_id ORDER BY review_answer_timestamp DESC, row_id DESC) AS rn
FROM reviews
) AS ranked
WHERE rn=1
),
combined AS (
SELECT o.order_id, 
c.customer_unique_id,
c.customer_state,
o.order_status,
i.item_count,
i.item_value,
i.freight_value,
pt.payment_value,
pt.max_installments,
mp.payment_type,
lr.review_score
FROM orders AS o
LEFT JOIN customers AS c ON c.customer_id = o.customer_id
LEFT JOIN items as i On i.order_id = o.order_id
LEFT JOIN payment_totals AS pt ON pt.order_id = o.order_id
LEFT JOIN main_payment AS mp ON mp.order_id = o.order_id
LEFT JOIN latest_review AS lr ON lr.order_id = o.order_id
)
SELECT COUNT(*), 
COUNT(DISTINCT order_id)
FROM combined;

-- PART 3: ADD THE BUSINESS FLAGS AND SAVE AS A VIEW
-- 3.1  Save the finished one-row-per-order table as v_order_summary.
--      Same query as Part 2, plus date columns, delivery_days, and
--      four flags: is_late, is_canceled, is_refund_risk, is_low_review.
--      is_late and delivery_days are NULL for orders not delivered,
--      and is_low_review is NULL for orders without a review.

DROP VIEW IF EXISTS v_order_summary;

CREATE VIEW v_order_summary AS
WITH items AS (
    SELECT order_id,
           COUNT(*)           AS items_count,
           SUM(price)         AS items_value,
           SUM(freight_value) AS freight_value
    FROM order_items
    GROUP BY order_id
),
payment_totals AS (
    SELECT order_id,
           SUM(payment_value)        AS payment_value,
           MAX(payment_installments) AS max_installments
    FROM payments
    GROUP BY order_id
),
main_payment AS (
    SELECT order_id, payment_type
    FROM (
        SELECT order_id, payment_type,
               ROW_NUMBER() OVER (PARTITION BY order_id
                                  ORDER BY payment_value DESC,
                                           payment_sequential) AS rn
        FROM payments
    ) AS ranked
    WHERE rn = 1
),
latest_review AS (
    SELECT order_id, review_score
    FROM (
        SELECT order_id, review_score,
               ROW_NUMBER() OVER (PARTITION BY order_id
                                  ORDER BY review_answer_timestamp DESC,
                                           row_id DESC) AS rn
        FROM reviews
    ) AS ranked
    WHERE rn = 1
),
combined AS (
    SELECT o.order_id,
           c.customer_unique_id,
           c.customer_state,
           o.order_status,
           i.items_count,
           i.items_value,
           i.freight_value,
           pt.payment_value,
           pt.max_installments,
           mp.payment_type,
           lr.review_score,
           o.order_purchase_timestamp AS purchase_ts,
           DATE(o.order_purchase_timestamp) AS purchase_date,
           o.order_approved_at AS approved_ts,
           DATE(o.order_delivered_customer_date) AS delivered_date,
           DATE(o.order_estimated_delivery_date) AS estimated_date,
           CASE WHEN o.order_status = 'delivered'
                 AND o.order_delivered_customer_date IS NOT NULL
                THEN 1 ELSE 0 END AS is_delivered,
           CASE WHEN o.order_status = 'delivered'
                 AND o.order_delivered_customer_date IS NOT NULL
                THEN DATEDIFF(o.order_delivered_customer_date,
                              o.order_purchase_timestamp)
           END AS delivery_days,
           CASE WHEN o.order_status = 'delivered'
                 AND o.order_delivered_customer_date IS NOT NULL
                THEN CASE WHEN DATE(o.order_delivered_customer_date)
                               > DATE(o.order_estimated_delivery_date)
                          THEN 1 ELSE 0 END
           END AS is_late,
           CASE WHEN o.order_status IN ('canceled', 'unavailable')
                THEN 1 ELSE 0 END AS is_canceled,
           CASE WHEN o.order_status IN ('canceled', 'unavailable')
                 AND o.order_approved_at IS NOT NULL
                THEN 1 ELSE 0 END AS is_refund_risk,
           CASE WHEN lr.review_score IS NULL THEN NULL
                WHEN lr.review_score <= 2 THEN 1
                ELSE 0 END AS is_low_review
    FROM orders AS o
    LEFT JOIN customers      AS c  ON c.customer_id = o.customer_id
    LEFT JOIN items          AS i  ON i.order_id    = o.order_id
    LEFT JOIN payment_totals AS pt ON pt.order_id   = o.order_id
    LEFT JOIN main_payment   AS mp ON mp.order_id   = o.order_id
    LEFT JOIN latest_review  AS lr ON lr.order_id   = o.order_id
)
SELECT * FROM combined;

-- PART 4: CHECK THE FINISHED VIEW

  SELECT COUNT(*), COUNT(DISTINCT order_id) FROM v_order_summary;   

-- 4.2  Do the headline rates look sensible?
--      late_rate_pct about 6.77 (dates compared)
--      cancel_rate_pct about 1.24
--      refund_risk_orders 1,093
SELECT ROUND(100 * SUM(is_late) / SUM(is_delivered), 2) AS late_rate_pct,
       ROUND(100 * SUM(is_canceled) / COUNT(*), 2)      AS cancel_rate_pct,
       SUM(is_refund_risk)                              AS refund_risk_orders
FROM v_order_summary;

-- 4.3  Eyeball a few rows: do the values look right?  
SELECT * FROM v_order_summary LIMIT 5;

-- VIEW 2: v_order_items_detail (one row per item)
-- Used for "which CATEGORY / SELLER has the most problems?"

CREATE OR REPLACE VIEW v_order_items_detail AS
SELECT
    oi.order_id,
    oi.order_item_id,
    oi.product_id,
    COALESCE(c.product_category_name_english,
             p.product_category_name,
             'unknown')                   AS category,
    oi.seller_id,
    s.seller_city,
    s.seller_state,
    oi.price,
    oi.freight_value
FROM order_items oi
LEFT JOIN products p ON p.product_id = oi.product_id
LEFT JOIN category c ON c.product_category_name = p.product_category_name
LEFT JOIN sellers  s ON s.seller_id = oi.seller_id;

SELECT COUNT(*) FROM v_order_items_detail;

DROP VIEW v_order_items_detail;