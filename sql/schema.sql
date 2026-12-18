-- Каждая станция встречается в двух ролях, на старте и на финише.
CREATE TABLE stations (
    station_id integer PRIMARY KEY,
    name text NOT NULL CHECK (name <> '')
);

CREATE TABLE bikes (
    bike_id integer PRIMARY KEY CHECK (bike_id > 0)
);

CREATE TABLE rider_types (
    type_id smallint PRIMARY KEY,
    name text NOT NULL UNIQUE
);

-- Время местное, как в исходном CSV. Длительность вычисляем по двум датам.
CREATE TABLE trips (
    trip_id integer PRIMARY KEY,
    bike_id integer NOT NULL REFERENCES bikes,
    start_station_id integer NOT NULL REFERENCES stations,
    end_station_id integer NOT NULL REFERENCES stations,
    type_id smallint NOT NULL REFERENCES rider_types,
    started_at timestamp NOT NULL,
    ended_at timestamp NOT NULL
);

-- Учебный пример обслуживания парка.
CREATE TABLE workshops (
    workshop_id integer PRIMARY KEY,
    name text NOT NULL UNIQUE
);

CREATE TABLE mechanics (
    mechanic_id integer PRIMARY KEY,
    full_name text NOT NULL,
    email text NOT NULL UNIQUE,
    workshop_id integer NOT NULL REFERENCES workshops
);

CREATE TABLE repair_types (
    repair_type_id integer PRIMARY KEY,
    name text NOT NULL UNIQUE
);

CREATE TABLE repairs (
    repair_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    bike_id integer NOT NULL REFERENCES bikes,
    mechanic_id integer NOT NULL REFERENCES mechanics,
    repair_type_id integer NOT NULL REFERENCES repair_types,
    repaired_on date NOT NULL,
    cost_usd numeric(9,2) NOT NULL CHECK (cost_usd >= 0)
);

CREATE TABLE audit_log (
    log_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    changed_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    actor text NOT NULL,
    table_name text NOT NULL,
    operation text NOT NULL,
    old_data jsonb,
    new_data jsonb
);

-- Индексы по внешним ключам поездок вынесены в indexes.sql для замеров.
