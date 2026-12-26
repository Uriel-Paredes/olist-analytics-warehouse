SELECT
    CONCAT(oi.order_id, '-', CAST(oi.item_sequence_number AS STRING)) AS order_item_pk,
    oi.order_id,
    oi.item_sequence_number,
    oi.product_id,
    c.customer_unique_id,
    o.order_status,
    o.purchased_at,
    oi.price AS item_price,
    oi.freight_value AS item_freight_value,
    (oi.price + oi.freight_value) AS total_item_amount
FROM {{ ref('stg_order_items') }} oi
INNER JOIN {{ ref('stg_orders') }} o
    ON oi.order_id = o.order_id
LEFT JOIN {{ ref('stg_customers') }} c
    ON o.customer_id = c.customer_id