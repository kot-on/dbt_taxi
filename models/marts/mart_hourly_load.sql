{{ config(materialized='table') }}

with valid_trips as (
    select
        pickup_day_of_week,
        pickup_day_name,
        pickup_hour,
        total_amount
    from {{ ref('int_trips_enriched') }}
    where not is_anomaly
),

by_hour as (
    select
        pickup_day_of_week,
        pickup_day_name,
        pickup_hour,
        count(*) as trip_count,
        sum(total_amount) as total_revenue,
        avg(total_amount) as avg_total_amount
    from valid_trips
    group by
        pickup_day_of_week,
        pickup_day_name,
        pickup_hour
)

select
    pickup_day_of_week,
    pickup_day_name,
    pickup_hour,
    trip_count,
    total_revenue,
    avg_total_amount
from by_hour
order by
    pickup_day_of_week,
    pickup_hour
