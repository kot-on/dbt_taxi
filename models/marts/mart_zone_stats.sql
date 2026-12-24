{{ config(materialized='table') }}

with valid_trips as (
    select
        pickup_location_id,
        total_amount,
        tip_amount,
        tip_share
    from {{ ref('int_trips_enriched') }}
    where not is_anomaly
),

by_zone as (
    select
        pickup_location_id,
        count(*) as trip_count,
        sum(total_amount) as total_revenue,
        avg(total_amount) as avg_total_amount,
        avg(tip_amount) as avg_tip_amount,
        avg(tip_share) as avg_tip_share
    from valid_trips
    group by pickup_location_id
)

select
    zones.location_id as pickup_location_id,
    zones.borough as pickup_borough,
    zones.zone as pickup_zone,
    zones.service_zone as pickup_service_zone,
    by_zone.trip_count,
    by_zone.total_revenue,
    by_zone.avg_total_amount,
    by_zone.avg_tip_amount,
    by_zone.avg_tip_share
from by_zone
inner join {{ ref('stg_zones') }} as zones
    on by_zone.pickup_location_id = zones.location_id
order by by_zone.trip_count desc
