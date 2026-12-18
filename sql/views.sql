-- Аналитику доступны день и час без точного времени и номера поездки.
CREATE VIEW trip_stats AS
SELECT bike_id, start_station_id, end_station_id, type_id,
       started_at::date AS ride_day,
       extract(hour FROM started_at) AS ride_hour,
       ended_at - started_at AS duration
FROM trips;

-- Для каждой станции считаем выдачи и возвраты отдельно.
-- Иначе соединение сырых поездок умножило бы количество строк.
CREATE MATERIALIZED VIEW station_report AS
WITH departures AS (
    SELECT start_station_id AS station_id, count(*) AS starts
    FROM trips GROUP BY start_station_id
), arrivals AS (
    SELECT end_station_id AS station_id, count(*) AS finishes
    FROM trips GROUP BY end_station_id
)
SELECT s.station_id, s.name, coalesce(d.starts, 0) AS starts,
       coalesce(a.finishes, 0) AS finishes
FROM stations s
LEFT JOIN departures d ON d.station_id = s.station_id
LEFT JOIN arrivals a ON a.station_id = s.station_id;

CREATE VIEW station_status AS
SELECT *, station_risk(station_id) AS risk FROM station_report;

-- После новых поездок владелец выполняет команду из refresh.sql.
