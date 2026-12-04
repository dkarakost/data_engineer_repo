DROP TABLE IF EXISTS clean.edges; 

-- create new table for the edges 
CREATE TABLE clean.edges AS
SELECT
    row_number() OVER ()                        AS id,
    u::bigint                                   AS source,
    v::bigint                                   AS target,
    key, osmid, name, highway, oneway, maxspeed,
    ST_Length(ST_Transform(geometry, 28992))    AS length_m,
    ST_Transform(ST_MakeValid(geometry), 28992) AS geom
FROM raw.edges

--create new table for the nodes 
DROP TABLE IF EXISTS clean.nodes;
CREATE TABLE clean.nodes AS
SELECT osmid::bigint AS osm_id,
       ST_Transform(geometry, 28992) AS geom
FROM raw.nodes;

--create a new table for the hospitals 
DROP TABLE IF EXISTS clean.hospitals;
CREATE TABLE clean.hospitals AS 
SELECT row_number() OVER () AS id, name, 
       ST_TRANSFORM(ST_PointOnSurface(geometry), 28992) AS geom
FROM raw.hospitals; 

--create indices 
CREATE INDEX ON clean.edges     USING GIST (geom);
CREATE INDEX ON clean.nodes     USING GIST (geom);
CREATE INDEX ON clean.hospitals USING GIST (geom);
ANALYZE clean.edges; ANALYZE clean.nodes; ANALYZE clean.hospitals;

ALTER TABLE clean.hospitals ADD COLUMN IF NOT EXISTS has_er boolean DEFAULT false;
UPDATE clean.hospitals SET has_er = false;
UPDATE clean.hospitals SET has_er = true
WHERE name IN ('Universitair Medisch Centrum Utrecht',
               'Diakonessenhuis',
               'Sint Antonius Ziekenhuis Utrecht');