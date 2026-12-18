-- По частоте. calls показывает число выполнений нормализованного запроса.
SELECT left(query, 100) AS sql_text, calls, mean_exec_time
FROM pg_stat_statements WHERE dbid = (SELECT oid FROM pg_database WHERE datname = current_database())
ORDER BY calls DESC LIMIT 10;

-- По суммарному времени в миллисекундах. Сравним с количеством прочитанных блоков.
SELECT left(query, 100) AS sql_text, calls, total_exec_time, shared_blks_read, shared_blks_hit
FROM pg_stat_statements WHERE dbid = (SELECT oid FROM pg_database WHERE datname = current_database())
ORDER BY total_exec_time DESC LIMIT 10;

-- Сколько раз начинали полное и индексное сканирование таблицы.
SELECT relname, seq_scan, idx_scan, n_live_tup FROM pg_stat_user_tables
ORDER BY seq_scan DESC;

-- Число сканирований конкретного индекса и его размер.
SELECT indexrelname, idx_scan, idx_tup_read, pg_size_pretty(pg_relation_size(indexrelid)) AS size
FROM pg_stat_user_indexes WHERE relname = 'trips' ORDER BY idx_scan DESC;

-- Размер самой таблицы и общий размер с индексами и TOAST.
SELECT relname, pg_size_pretty(pg_relation_size(relid)) AS main_size,
       pg_size_pretty(pg_total_relation_size(relid)) AS total_size
FROM pg_stat_user_tables ORDER BY pg_total_relation_size(relid) DESC;
