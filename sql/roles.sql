-- Для отдельного учебного кластера. Вход пользователю дают через членство в роли.
CREATE ROLE bike_analyst NOLOGIN;
CREATE ROLE bike_operator NOLOGIN;
CREATE ROLE bike_auditor NOLOGIN;
CREATE ROLE bike_admin NOLOGIN;

REVOKE ALL ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION station_risk(integer), write_audit(), check_trip_time() FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO bike_analyst, bike_operator, bike_auditor, bike_admin;

GRANT SELECT ON stations, bikes, rider_types, trip_stats, station_report, station_status
TO bike_analyst;
GRANT EXECUTE ON FUNCTION station_risk(integer) TO bike_analyst, bike_admin;

GRANT SELECT ON stations, bikes, rider_types, repair_types, workshops TO bike_operator;
GRANT SELECT (mechanic_id, workshop_id) ON mechanics TO bike_operator;
GRANT SELECT, INSERT, UPDATE ON repairs TO bike_operator;
GRANT SELECT ON audit_log TO bike_auditor;

GRANT SELECT, INSERT, UPDATE, DELETE ON stations, bikes, rider_types, trips,
    workshops, mechanics, repair_types, repairs TO bike_admin;
GRANT SELECT ON audit_log, trip_stats, station_report, station_status TO bike_admin;
