{{ config(materialized='table') }}

with date_spine as (
    select cast(day_value as date) as pickup_date
    from generate_series(
        cast('{{ var("period_start") }}' as date),
        cast('{{ var("period_end") }}' as date) - interval 1 day,
        interval 1 day
    ) as dates(day_value)
),

valid_trips as (
    select
        pickup_date,
        total_amount,
        tip_amount,
        fare_amount
    from {{ ref('int_trips_enriched') }}
    where not is_anomaly
      and pickup_date >= cast('{{ var("period_start") }}' as date)
      and pickup_date < cast('{{ var("period_end") }}' as date)
),

daily as (
    select
        pickup_date,
        count(*) as trip_count,
        sum(total_amount) as total_revenue,
        sum(tip_amount) as total_tips,
        avg(total_amount) as avg_total_amount
    from valid_trips
    group by pickup_date
)

select
    date_spine.pickup_date,
    coalesce(daily.trip_count, 0) as trip_count,
    coalesce(daily.total_revenue, 0) as total_revenue,
    coalesce(daily.total_tips, 0) as total_tips,
    daily.avg_total_amount
from date_spine
left join daily
    on date_spine.pickup_date = daily.pickup_date
order by date_spine.pickup_date
