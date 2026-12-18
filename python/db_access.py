from pathlib import Path
import pandas as pd
import psycopg


def find_station(conn, station_id):
    # Значение передаём отдельно от текста SQL.
    return conn.execute(
        'SELECT name, starts, finishes, risk FROM station_status WHERE station_id = %s',
        (station_id,)
    ).fetchone()


def change_cost(conn, repair_id, cost):
    try:
        # Демо запускается с autocommit=True. Этот блок явно начинает транзакцию.
        with conn.transaction():
            conn.execute('SET LOCAL ROLE bike_operator')
            result = conn.execute(
                'UPDATE repairs SET cost_usd = %s WHERE repair_id = %s',
                (cost, repair_id)
            )
            if result.rowcount == 0:
                raise ValueError('Такого ремонта нет')
        print('Цена сохранена')
    except (psycopg.Error, ValueError) as error:
        # При исключении выход из transaction() уже выполнил ROLLBACK.
        print('Изменение отменено:', error)


def export_report(conn):
    rows = conn.execute('SELECT station_id, name, starts, finishes FROM station_report ORDER BY station_id')
    df = pd.DataFrame(rows.fetchall(), columns=['station_id', 'name', 'starts', 'finishes'])
    print('Станций:', len(df), 'Пропусков:', df.isna().sum().sum(),
          'Дублей:', df.station_id.duplicated().sum())
    folder = Path(__file__).resolve().parents[1] / 'output'
    folder.mkdir(exist_ok=True)
    df.to_csv(folder / 'stations.csv', index=False, encoding='utf-8-sig')


if __name__ == '__main__':
    with psycopg.connect(autocommit=True) as conn:
        with conn.transaction():
            conn.execute('SET LOCAL ROLE bike_analyst')
            print(find_station(conn, 117))
            export_report(conn)
        change_cost(conn, 1, 16)
        change_cost(conn, 1, -5)  # Контрольная ошибка CHECK. Останется 16.
