CREATE INDEX IF NOT EXISTS idx_raw_edges_geom     ON raw.edges     USING GIST (geometry);
CREATE INDEX IF NOT EXISTS idx_raw_nodes_geom     ON raw.nodes     USING GIST (geometry);
CREATE INDEX IF NOT EXISTS idx_raw_hospitals_geom ON raw.hospitals USING GIST (geometry);

CREATE INDEX IF NOT EXISTS idx_raw_edges_u    ON raw.edges (u);
CREATE INDEX IF NOT EXISTS idx_raw_edges_v    ON raw.edges (v);
CREATE INDEX IF NOT EXISTS idx_raw_nodes_osmid ON raw.nodes (osmid);

ANALYZE raw.edges; ANALYZE raw.nodes; ANALYZE raw.hospitals;