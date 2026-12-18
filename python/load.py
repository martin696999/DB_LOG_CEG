"""Первичная загрузка в пустую учебную базу."""
from pathlib import Path
from urllib.request import urlretrieve
from zipfile import ZipFile
from hashlib import sha256
import pandas as pd
import psycopg

root = Path(__file__).resolve().parents[1]
archive = root / 'data' / 'Divvy_Trips_2019_Q3.zip'
url = 'https://divvy-tripdata.s3.amazonaws.com/Divvy_Trips_2019_Q3.zip'
checksum = '5f4423f41ec7f4c004c55e05b9d510baaed25db63554c7df3da0879677f8f3da'
columns = ['trip_id', 'start_time', 'end_time', 'bikeid', 'from_station_id',
           'from_station_name', 'to_station_id', 'to_station_name', 'usertype']


def run_sql(conn, name):
    text = (root / 'sql' / name).read_text(encoding='utf-8')
    conn.execute(text)


def load_trips(conn):
    archive.parent.mkdir(exist_ok=True)
    if not archive.exists():
        print('Скачиваем архив поездок...')
        urlretrieve(url, archive)
    if sha256(archive.read_bytes()).hexdigest() != checksum:
        raise ValueError('Проверьте архив Divvy за III квартал 2019 года')

    # Промежуточная таблица исчезнет после фиксации транзакции.
    conn.execute("""
        CREATE TEMP TABLE raw_trips (
            trip_id int, start_time timestamp, end_time timestamp, bikeid int,
            from_station_id int, from_station_name text, to_station_id int,
            to_station_name text, usertype text
        ) ON COMMIT DROP
    """)
    with ZipFile(archive) as z, z.open('Divvy_Trips_2019_Q3.csv') as file:
        with conn.cursor().copy('COPY raw_trips FROM STDIN WITH (FORMAT CSV)') as copy:
            for batch in pd.read_csv(file, usecols=columns, chunksize=100000):
                if batch.isna().any().any():
                    raise ValueError('Пропуски в обязательных полях')
                copy.write(batch[columns].to_csv(index=False, header=False, lineterminator='\n'))

    total, unique = conn.execute('SELECT count(*), count(DISTINCT trip_id) FROM raw_trips').fetchone()
    print('Строк:', total, 'Дублей:', total - unique)
    if total != unique or total < 1000000:
        raise ValueError('Нарушена уникальность или недостаточно данных')
    run_sql(conn, 'seed.sql')
    if conn.execute('SELECT count(*) FROM trips').fetchone()[0] != total:
        raise ValueError('При переносе потеряны поездки')


if __name__ == '__main__':
    # Параметры подключения psycopg берёт из переменных PGHOST, PGUSER и других PG*.
    with psycopg.connect() as conn:
        if conn.execute("SELECT to_regclass('public.trips')").fetchone()[0] is None:
            conn.execute('CREATE EXTENSION IF NOT EXISTS pg_stat_statements')
            run_sql(conn, 'schema.sql')
            run_sql(conn, 'triggers_functions.sql')
            load_trips(conn)
            run_sql(conn, 'views.sql')
            run_sql(conn, 'roles.sql')
            run_sql(conn, 'indexes.sql')
            print('Загрузка завершена')
        else:
            print('Таблица trips уже существует. Загрузка пропущена.')
