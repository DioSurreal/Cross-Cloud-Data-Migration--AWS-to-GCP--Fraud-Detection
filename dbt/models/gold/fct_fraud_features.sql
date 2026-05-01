{{ config(materialized='table') }}

with silver as (
    select * from {{ ref('int_fraud_transactions_cleaned') }}
),

features as (
    select
        *, 
        avg(amount) over (
            partition by account_id 
            order by transaction_at 
            rows between 10 preceding and 1 preceding
        ) as avg_amount_last_10,

        sum(amount) over (
            partition by account_id 
            order by transaction_at 
            rows between 20 preceding and 1 preceding
        ) as total_spent_last_20,

        count(*) over (
            partition by account_id, device_id
            order by transaction_at
            rows between 5 preceding and 1 preceding
        ) as device_usage_count_last_5

    from silver
)

select * from features