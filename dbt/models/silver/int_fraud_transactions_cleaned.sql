{{ config(materialized='table') }}

with source as (
    select * from {{ ref('stg_fraud_data') }}
),

deduplicated as (
    select *,
        row_number() over (
            partition by transaction_id
            order by timestamp desc 
        ) as row_num
    from source
)

select
    CAST(transaction_id AS STRING) as transaction_id,
    CAST(account_id AS STRING) as account_id,
    CAST(amount AS FLOAT64) as amount, 
    CAST(currency AS STRING) as currency,
    CAST(transaction_type AS STRING) as transaction_type,
    CAST(timestamp AS TIMESTAMP) as transaction_at,
    CAST(device_id AS STRING) as device_id,
    CAST(location AS STRING) as location,
    CAST(is_fraud AS BOOL) as is_fraud, 
    CURRENT_TIMESTAMP() as processed_at 
from deduplicated
where row_num = 1