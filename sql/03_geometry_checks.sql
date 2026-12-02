-- confirm the data loading
SELECT 'nodes' AS t, count(*) FROM raw.nodes
UNION ALL SELECT 'edges', count(*) FROM raw.edges
UNION ALL SELECT 'hospitals', count(*) FROM raw.hospitals;

-- confirm that they have the same crs
SELECT 'edges' AS t, Find_SRID('raw', 'edges', 'geometry') AS srid
UNION ALL SELECT 'nodes', Find_SRID('raw', 'nodes', 'geometry')
UNION ALL SELECT 'hospitals', Find_SRID('raw', 'hospitals', 'geometry');

SELECT count(*) AS total,
       count(*) FILTER (WHERE NOT ST_IsValid(geometry))     AS invalid_geom,
       count(*) FILTER (WHERE ST_IsEmpty(geometry))         AS empty_geom,
       count(*) FILTER (WHERE geometry IS NULL)             AS null_geom,
       count(*) FILTER (WHERE length IS NULL OR length <= 0) AS bad_length,
       count(*) FILTER (WHERE u = v)                        AS self_loops
FROM raw.edges;

-- duplicate edges
SELECT u, v, key, count(*) FROM raw.edges GROUP BY u, v, key HAVING count(*) > 1;

-- edges pointing to nodes that don't exist
SELECT count(*) AS orphan_edges
FROM raw.edges e
WHERE NOT EXISTS (SELECT 1 FROM raw.nodes n WHERE n.osmid = e.u)
   OR NOT EXISTS (SELECT 1 FROM raw.nodes n WHERE n.osmid = e.v);

-- stored length vs. real geometry length (in metres, via geography)
SELECT count(*) FILTER (WHERE abs(length - ST_Length(geometry::geography)) > 5) AS length_mismatch
FROM raw.edges;