"""Проверки на учебном сервере. Тестовые записи откатываем."""
from pathlib import Path
import psycopg


def expect_error(conn, query, code):
    try:
        # Внутри внешней транзакции psycopg создаёт точку сохранения.
        with conn.transaction():
            conn.execute(query)
    except psycopg.Error as error:
        if error.sqlstate != code:
            raise
        print('OK', code, error.diag.message_primary)
    else:
        raise AssertionError('Ожидался отказ для ' + query)


with psycopg.connect() as conn:
    count = conn.execute('SELECT count(*) FROM trips').fetchone()[0]
    totals = conn.execute('SELECT sum(starts), sum(finishes) FROM station_report').fetchone()
    assert count == 1640718 and totals == (count, count)
    print('OK. Поездок, выдач и возвратов поровну:', count)
    print('Первая поездка:', conn.execute('SELECT * FROM trips WHERE trip_id = 23479388').fetchone())
    conn.execute('SET LOCAL ROLE bike_analyst')
    queries = Path(__file__).resolve().parents[1] / 'sql' / 'queries.sql'
    for query in queries.read_text(encoding='utf-8').split(';')[:7]:
        result = conn.execute(query).fetchall()
        print(query.strip().splitlines()[0], 'Первая строка:', result[0])
    expect_error(conn, 'SELECT email FROM mechanics', '42501')
    expect_error(conn, 'SELECT * FROM trips', '42501')
    expect_error(conn, 'DELETE FROM repairs', '42501')
    conn.execute('SET LOCAL ROLE bike_admin')
    expect_error(conn, 'UPDATE trips SET ended_at = started_at WHERE trip_id = 23479388', 'P0001')
    expect_error(conn, 'UPDATE trips SET bike_id = -1 WHERE trip_id = 23479388', '23503')
    expect_error(conn, 'UPDATE repairs SET cost_usd = -1 WHERE repair_id = 1', '23514')
    expect_error(conn, 'DELETE FROM audit_log', '42501')
    conn.execute('SET LOCAL ROLE bike_operator')
    expect_error(conn, 'SELECT * FROM audit_log', '42501')
    conn.execute('SELECT mechanic_id, workshop_id FROM mechanics')
    key = conn.execute("""INSERT INTO repairs(bike_id, mechanic_id, repair_type_id, repaired_on, cost_usd)
                          VALUES (3591,1,1,'2019-12-10',10) RETURNING repair_id""").fetchone()[0]
    conn.execute('UPDATE repairs SET cost_usd = 12 WHERE repair_id = %s', (key,))
    conn.execute('SET LOCAL ROLE bike_admin')
    conn.execute('DELETE FROM repairs WHERE repair_id = %s', (key,))
    conn.execute('SET LOCAL ROLE bike_auditor')
    logs = conn.execute("""
        SELECT operation, old_data->>'cost_usd', new_data->>'cost_usd'
        FROM audit_log WHERE table_name = 'repairs'
        AND coalesce(old_data, new_data)->>'repair_id' = %s ORDER BY log_id
    """, (str(key),)).fetchall()
    assert logs == [('INSERT', None, '10.00'), ('UPDATE', '10.00', '12.00'), ('DELETE', '12.00', None)]
    print('OK. Аудит:', logs)
    conn.rollback()
    print('Тестовые изменения отменены')
