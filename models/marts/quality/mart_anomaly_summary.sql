{{ config(materialized='table') }}

-- Витрина качества: одна строка = одно правило аномалии.
-- Поездка с несколькими нарушениями учитывается в нескольких строках,
-- поэтому сумма trip_count здесь больше числа уникальных аномальных поездок.
with anomalies as (
    select
        trip_id,
        unnest(anomaly_reasons) as reason
    from {{ ref('int_trips_rejected') }}
),

reason_counts as (
    select
        reason,
        count(distinct trip_id) as trip_count
    from anomalies
    group by reason
),

totals as (
    select count(*) as total_trips
    from {{ ref('int_trips_enriched') }}
)

select
    reason_counts.reason,
    reason_counts.trip_count,
    cast(reason_counts.trip_count as double) / nullif(totals.total_trips, 0) as share_of_month,
    totals.total_trips
from reason_counts
cross join totals
order by reason_counts.trip_count desc, reason_counts.reason
