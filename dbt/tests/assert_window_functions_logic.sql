with features as (
    select * from {{ ref('fct_fraud_features') }}
)

select
    transaction_id,
    account_id,
    amount,
    avg_amount_last_10,
    total_spent_last_20,
    device_usage_count_last_5
from features
where 
    (total_spent_last_20 > 0 and avg_amount_last_10 is null)
    or 
    (avg_amount_last_10 > total_spent_last_20)
    or 
    (device_usage_count_last_5 > 5)
    or 
    (avg_amount_last_10 < 0 or total_spent_last_20 < 0)