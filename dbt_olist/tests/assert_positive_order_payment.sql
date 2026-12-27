SELECT
    order_id,
    total_payment_value
FROM {{ ref('fct_orders') }}
WHERE total_payment_value < 0
