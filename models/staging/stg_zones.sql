-- Staging справочника зон: seed уже лежит в репозитории,
-- поэтому модель только переименовывает поля и убирает лишние пробелы.
with source as (
    select
        LocationID,
        Borough,
        Zone,
        service_zone
    from {{ ref('taxi_zone_lookup') }}
)

select
    cast(LocationID as integer) as location_id,
    trim(cast(Borough as varchar)) as borough,
    trim(cast(Zone as varchar)) as zone,
    trim(cast(service_zone as varchar)) as service_zone
from source
