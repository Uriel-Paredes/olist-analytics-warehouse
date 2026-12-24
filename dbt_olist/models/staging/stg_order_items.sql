SELECT
    order_id,
    order_item_id AS item_sequence_number,
    product_id,
    seller_id,
    SAFE_CAST(price AS NUMERIC) AS price,
    SAFE_CAST(freight_value AS NUMERIC) AS freight_value
FROM {{ source('raw_olist', 'order_items') }}
