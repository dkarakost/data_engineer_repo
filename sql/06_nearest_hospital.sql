-- Travel time from every road node to its nearest hospital (in seconds / minutes)
--1 Snap each hospital to its nearest road mode 
DROP TABLE IF EXISTS clean.hospital_nodes; 
CREATE TABLE clean.hospital_nodes AS
SELECT h.id        AS hospital_id,
       h.name,
       n.osm_id    AS node_id,
       ST_Distance(h.geom, n.geom) AS snap_dist_m
FROM clean.hospitals h
CROSS JOIN LATERAL (
    SELECT osm_id, geom
    FROM clean.nodes
    ORDER BY geom <-> h.geom
    LIMIT 1
) n;

--2 Travel time from every node TO the hospital nodes 
--    (many-to-many Dijkstra, directed, so one-way streets are respected)
DROP TABLE IF EXISTS results.node_nearest_hospital;
CREATE TABLE results.node_nearest_hospital AS
WITH costs AS (
    SELECT *
    FROM pgr_dijkstraCost(
        'SELECT id, source, target, cost_s AS cost FROM clean.edges',
        (SELECT array_agg(osm_id) FROM clean.nodes),
        (SELECT array_agg(DISTINCT node_id) FROM clean.hospital_nodes),
        true
    )
),
ranked AS (
    SELECT start_vid, end_vid, agg_cost,
           row_number() OVER (PARTITION BY start_vid ORDER BY agg_cost) AS rn
    FROM costs
),
best AS (
    SELECT start_vid, end_vid, agg_cost FROM ranked WHERE rn = 1
    UNION ALL
    -- the hospital nodes themselves: pgRouting skips start = end, so add them with cost 0
    SELECT DISTINCT node_id, node_id, 0::float FROM clean.hospital_nodes
)
SELECT n.osm_id,
       b.end_vid          AS hospital_node,
       b.agg_cost         AS travel_time_s,
       b.agg_cost / 60.0  AS travel_time_min,
       n.geom
FROM best b
JOIN clean.nodes n ON n.osm_id = b.start_vid;


-- 3. Index and statistics
CREATE INDEX idx_nnh_geom ON results.node_nearest_hospital USING GIST (geom);
CREATE INDEX idx_nnh_time ON results.node_nearest_hospital (travel_time_min);
ANALYZE results.node_nearest_hospital;
