-- Q1. Пять станций с наибольшим числом выдач в выборке и их баланс.
WITH top_stations AS (
    SELECT station_id, starts, finishes
    FROM station_report ORDER BY starts DESC, station_id LIMIT 5
)
SELECT s.name, t.starts, t.finishes, t.finishes - t.starts AS balance
FROM top_stations t JOIN stations s ON s.station_id = t.station_id
ORDER BY t.starts DESC, s.station_id;

-- Q2. На каких станциях возвраты составляют меньше 80% выдач?
SELECT name, starts, finishes, round(ratio * 100, 1) AS percent_returned, risk
FROM (
    SELECT *, finishes::numeric / nullif(starts, 0) AS ratio FROM station_status
) AS shares
WHERE ratio < 0.8 ORDER BY starts DESC, station_id;

-- Q3. Какие категории чаще берут велосипед на станции 117?
SELECT r.name, count(*) AS rides
FROM trip_stats t JOIN rider_types r ON r.type_id = t.type_id
WHERE t.start_station_id = 117
GROUP BY r.name ORDER BY rides DESC, r.name;

-- Q4. В какие дни старта было больше всего поездок с финишем на станции 497?
SELECT ride_day, count(*) AS rides
FROM trip_stats WHERE end_station_id = 497
GROUP BY ride_day ORDER BY rides DESC, ride_day LIMIT 5;

-- Q5. Как часто использовали велосипед 3591 и сколько поездки длились в среднем?
SELECT count(*) AS rides, avg(duration) AS mean_duration
FROM trip_stats WHERE bike_id = 3591;

-- Q6. Рейтинг часов выдачи на станции 117. Одинаковому спросу присваиваем одно место.
SELECT ride_hour, count(*) AS rides,
       dense_rank() OVER (ORDER BY count(*) DESC) AS place
FROM trip_stats WHERE start_station_id = 117
GROUP BY ride_hour ORDER BY place, ride_hour;

-- Q7. Откуда чаще всего приезжали на станцию 497?
SELECT s.name, count(*) AS rides
FROM trip_stats t JOIN stations s ON s.station_id = t.start_station_id
WHERE t.end_station_id = 497
GROUP BY s.station_id, s.name ORDER BY rides DESC, s.station_id LIMIT 5;

-- Q8. Сколько стоили ремонты каждого вида? Запускает администратор.
SELECT t.name, count(*) AS jobs, sum(r.cost_usd) AS total_usd
FROM repairs r JOIN repair_types t ON t.repair_type_id = r.repair_type_id
GROUP BY t.name ORDER BY total_usd DESC, t.name;
