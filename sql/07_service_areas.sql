DROP TABLE IF EXISTS results.access_bands;
CREATE TABLE results.access_bands AS
SELECT CASE
         WHEN travel_time_min <= 5  THEN '0-5 min'
         WHEN travel_time_min <= 8  THEN '5-8 min'
         WHEN travel_time_min <= 10 THEN '8-10 min'
         ELSE '10+ min'
       END AS band,
       count(*) AS nodes,
       round(100.0 * count(*) / sum(count(*)) OVER (), 1) AS pct
FROM results.node_nearest_hospital
GROUP BY 1
ORDER BY min(travel_time_min);

--add the band and hospital name to each node 
ALTER TABLE results.node_nearest_hospital
    ADD COLUMN IF NOT EXISTS band text,
    ADD COLUMN IF NOT EXISTS hospital_name text;

UPDATE results.node_nearest_hospital r
SET band = CASE WHEN travel_time_min <= 5  THEN '0-5'
                WHEN travel_time_min <= 8  THEN '5-8'
                WHEN travel_time_min <= 10 THEN '8-10'
                ELSE '10+' END,
    hospital_name = (SELECT min(h.name) FROM clean.hospital_nodes h
                     WHERE h.node_id = r.hospital_node);

--Service area polygons per hospital 

DROP TABLE IF EXISTS results.service_areas;
CREATE TABLE results.service_areas AS
SELECT hospital_name, t.minutes,
       ST_ConcaveHull(ST_Collect(geom), 0.8) AS geom
FROM results.node_nearest_hospital
CROSS JOIN (VALUES (5), (8), (10)) AS t(minutes)
WHERE travel_time_min <= t.minutes
GROUP BY hospital_name, t.minutes;

CREATE INDEX ON results.service_areas USING GIST (geom);

--find the underserved zones 
CREATE OR REPLACE VIEW results.underserved_nodes AS
SELECT * FROM results.node_nearest_hospital WHERE travel_time_min > 8; 