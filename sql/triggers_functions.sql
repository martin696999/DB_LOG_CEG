-- Отсекаем поездки с неверным порядком дат до записи.
CREATE FUNCTION check_trip_time() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.ended_at <= NEW.started_at THEN
        RAISE EXCEPTION 'Возврат должен быть позже выдачи';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trip_time
BEFORE INSERT OR UPDATE ON trips
FOR EACH ROW EXECUTE FUNCTION check_trip_time();

-- Писать в журнал может функция владельца. Оператору доступ к журналу не нужен.
CREATE FUNCTION write_audit() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
BEGIN
    INSERT INTO public.audit_log(actor, table_name, operation, old_data, new_data)
    VALUES (session_user, TG_TABLE_NAME, TG_OP, to_jsonb(OLD), to_jsonb(NEW));
    RETURN NULL; -- AFTER уже не меняет строку.
END;
$$;

CREATE TRIGGER audit_mechanics
AFTER INSERT OR UPDATE OR DELETE ON mechanics
FOR EACH ROW EXECUTE FUNCTION write_audit();

CREATE TRIGGER audit_repairs
AFTER INSERT OR UPDATE OR DELETE ON repairs
FOR EACH ROW EXECUTE FUNCTION write_audit();

-- Оценка по последнему снимку. Пороги выбраны для учебного примера.
CREATE FUNCTION station_risk(p_id integer) RETURNS text
LANGUAGE plpgsql STABLE AS $$
DECLARE
    issued bigint;
    returned bigint;
BEGIN
    SELECT starts, finishes INTO issued, returned
    FROM public.station_report WHERE station_id = p_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Станция % не найдена', p_id;
    END IF;
    IF issued = 0 THEN RETURN 'NO_DATA'; END IF;
    IF returned < issued * 0.8 THEN RETURN 'HIGH'; END IF;
    IF returned < issued THEN RETURN 'MEDIUM'; END IF;
    RETURN 'LOW';
END;
$$;

