-- Do late deliveries get worse reviews?
-- Finding: late 2.27 stars vs on-time 4.29. 62.4% vs 9.3% low reviews.
SELECT 
	CASE WHEN is_late = 1 THEN 'late' Else 'On-time' END     AS delivery_status,
    COUNT(*)                                                 AS delivered_orders,
    ROUND(AVG(review_score), 2)                              AS avg_review_score,
    ROUND(100 * SUM(is_low_review) / COUNT(review_score), 1) AS pct_bad
FROM v_order_summary
WHERE is_delivered = 1
GROUP BY delivery_status;

-- How late?
SELECT 
    CASE WHEN DATEDIFF(delivered_date, estimated_date) <= 0 THEN '0. On-time'
         WHEN DATEDIFF(delivered_date, estimated_date) <= 3 THEN '1. 1-3 days over'
         WHEN DATEDIFF(delivered_date, estimated_date) <= 7 THEN '2. 4-7 days over'
         ELSE                                                    '3. 8+ days over' END AS lateness_bucket,
	COUNT(*)                                                                           AS delivered_orders,
    ROUND(AVG(review_score), 2)                                                        AS avg_review_score,
    ROUND(100 * SUM(is_low_review) / COUNT(review_score), 1)                           AS pct_1_or_2_star
FROM v_order_summary
WHERE is_delivered = 1
GROUP BY lateness_bucket
ORDER BY lateness_bucket;

-- Which state have the worst delivery experience?
SELECT customer_state,
	   COUNT(*) AS delivered_orders,
	   ROUND(100 * SUM(is_late) / COUNT(*), 1) AS late_rate_pct
FROM v_order_summary
WHERE is_delivered = 1
GROUP BY customer_state
HAVING COUNT(*) >= 500
ORDER BY late_rate_pct DESC;

-- How is the business growing?
-- Monthly orders, revenue (sum of item prices) and average order value
SELECT DATE_FORMAT(purchase_date, '%Y-%m') AS order_month,
	   COUNT(*)                            AS total_orders,
       ROUND(SUM(items_value), 0)           AS revenue
FROM v_order_summary
WHERE purchase_date BETWEEN '2017-01-01' AND '2018-08-31'
GROUP BY order_month
ORDER BY order_month;

-- How much money is at risk from orders canceled after payment?
SELECT COUNT(*)                  AS refund_risk_orders,
       ROUND(SUM(payment_value)) AS refund_risk_value
FROM v_order_summary
WHERE is_refund_risk = 1;
         
SELECT SUM(payment_value) FROM v_order_summary;

-- Write month-by-month version?
SELECT DATE_FORMAT(purchase_date, '%Y-%m')                             AS order_month,
       COUNT(*)                                                        AS total_orders,
       SUM(is_refund_risk)                                             AS refund_risk_orders,
       ROUND(100 * SUM(is_refund_risk) / COUNT(*), 2)                  AS refund_risk_pct,
       SUM(CASE WHEN is_refund_risk = 1 THEN payment_value ELSE 0 END) AS refund_risk_value
FROM v_order_summary
WHERE purchase_date BETWEEN '2017-01-01' AND '2018-08-31'
GROUP BY order_month
ORDER BY order_month;
    
