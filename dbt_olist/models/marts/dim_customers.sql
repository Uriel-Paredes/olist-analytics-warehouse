WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        ANY_VALUE(c.customer_city) AS customer_city,
        ANY_VALUE(c.customer_state) AS customer_state,
        MIN(o.purchased_at) AS first_order_at,
        MAX(o.purchased_at) AS last_order_at,
        COUNT(DISTINCT o.order_id) AS lifetime_orders,
        COALESCE(SUM(p.total_payment_value), 0) AS lifetime_spend
    FROM {{ ref('stg_customers') }} c
    LEFT JOIN {{ ref('stg_orders') }} o ON c.customer_id = o.customer_id
    LEFT JOIN {{ ref('int_orders_payments_pivoted') }} p ON o.order_id = p.order_id
    GROUP BY 1
)
SELECT
    *,
    CASE WHEN lifetime_orders > 1 THEN TRUE ELSE FALSE END AS is_repeat_customer
FROM customer_orders
