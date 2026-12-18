-- raw_trips существует только до конца транзакции загрузки.
-- UNION удаляет повторы и учитывает станции, где были только возвраты.
INSERT INTO stations
SELECT from_station_id, from_station_name FROM raw_trips
UNION
SELECT to_station_id, to_station_name FROM raw_trips;

INSERT INTO bikes SELECT DISTINCT bikeid FROM raw_trips;
INSERT INTO rider_types VALUES (1, 'Subscriber'), (2, 'Customer');

INSERT INTO trips
SELECT r.trip_id, r.bikeid, r.from_station_id, r.to_station_id,
       t.type_id, r.start_time, r.end_time
FROM raw_trips r
JOIN rider_types t ON t.name = r.usertype;

-- Мастерские, контакты и суммы придуманы для проверки доступа и аудита.
INSERT INTO workshops VALUES (1, 'Север'), (2, 'Центр');
INSERT INTO mechanics VALUES
    (1, 'Мастер Первый', 'first@example.org', 1),
    (2, 'Мастер Второй', 'second@example.org', 2);
INSERT INTO repair_types VALUES
    (1, 'Шины'), (2, 'Тормоза'), (3, 'Цепь');
INSERT INTO repairs(bike_id, mechanic_id, repair_type_id, repaired_on, cost_usd) VALUES
    (3591, 1, 1, '2019-12-01', 15.00),
    (5353, 2, 2, '2019-12-02', 20.00),
    (6180, 1, 3, '2019-12-03', 12.50);

ANALYZE trips;
