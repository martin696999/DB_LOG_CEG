"""Запускать только на своей учебной копии. Перезапускает БД и перестраивает три индекса."""
from pathlib import Path
import subprocess
import sys
import time

local = '--local' in sys.argv
psql = ['psql'] if local else ['docker','compose','exec','-T','db','psql','-U','postgres','-d','bikes']


def sql(query):
    return subprocess.check_output(psql + ['-XAt', '-v', 'ON_ERROR_STOP=1', '-c', query],
                                   encoding='utf-8')


def restart():
    if local:
        subprocess.run(['pg_ctl', 'restart', '-l', '../benchmark.log'], check=True)
    else:
        subprocess.run(['docker', 'compose', 'restart', 'db'], check=True)
        for _ in range(60):
            if subprocess.run(psql + ['-c', 'SELECT 1'], capture_output=True).returncode == 0:
                return
            time.sleep(1)
        raise TimeoutError('Нет ответа PostgreSQL')


queries = Path('sql/queries.sql').read_text(encoding='utf-8').split(';')
indexes = Path('sql/indexes.sql').read_text(encoding='utf-8')
folder = Path('output/plans')
folder.mkdir(parents=True, exist_ok=True)
sql('ANALYZE trips')
sql('DROP INDEX idx_start, idx_end, idx_bike')
try:
    for stage in ['before', 'after']:
        if stage == 'after':
            sql(indexes)
        for number in range(3, 8):
            restart()  # Очищает shared_buffers PostgreSQL, кэш ОС может сохраниться.
            plan = sql('EXPLAIN (ANALYZE, BUFFERS) ' + queries[number - 1])
            (folder / f'q{number}_{stage}.txt').write_text(plan, encoding='utf-8')
            print(number, stage, plan.splitlines()[-1])
finally:
    # Восстанавливаем индексы даже при обычной ошибке в запросе.
    if not sql("SELECT to_regclass('idx_start')").strip():
        sql(indexes)
