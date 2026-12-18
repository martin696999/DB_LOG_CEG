-- B-tree подходит для поиска строк по точному значению.
CREATE INDEX idx_start ON trips(start_station_id);
CREATE INDEX idx_end ON trips(end_station_id);
CREATE INDEX idx_bike ON trips(bike_id);
