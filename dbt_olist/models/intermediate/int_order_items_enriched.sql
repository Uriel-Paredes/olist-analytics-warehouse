SELECT
    order_id,
    COUNT(item_sequence_number) AS total_items_count,
    COUNT(DISTINCT product_id) AS distinct_products_count,
    SUM(price) AS total_products_value,
    SUM(freight_value) AS total_freight_value,
    SUM(price + freight_value) AS total_order_item_value
FROM {{ ref('stg_order_items') }}
GROUP BY 1
