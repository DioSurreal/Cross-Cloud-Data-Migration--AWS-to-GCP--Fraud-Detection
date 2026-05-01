{{ config(materialized='view') }} -- ชั้น Bronze แนะนำให้ทำเป็น View เพื่อประหยัดพื้นที่

with raw_data as (
    select * from {{ source('gcs_external', 'raw_fraud_data_external') }}
)

select
    *
from raw_data