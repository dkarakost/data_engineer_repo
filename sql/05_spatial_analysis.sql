ALTER TABLE clean.edges
    ADD COLUMN IF NOT EXISTS highway_main text,
    ADD COLUMN IF NOT EXISTS max_speed_kmh numeric,
    ADD COLUMN IF NOT EXISTS speed_source text, 
    ADD COLUMN IF NOT EXISTS cost_s double precision;

--0. reset so the file can be re-run safely
UPDATE clean.edges SET maxspeed_kmh = NULL, speed_source = NULL; 

-- normalize the road type 
--    "['residential', 'unclassified']" -> residential, "secondary_link" -> secondary
UPDATE clean.edges 
SET highway_main = regexp_replace(substring(highway FROM '[a-z_]+'), '_link$', '');

--2 Use the OSM tag (lowest number if there are several e.g. ['30','50])
UPDATE clean.edges 
SET maxspeed_kmh = (
        SELECT min(m[1]::numeric)
        FROM regexp_matches(maxspeed, '(\d+)', 'g') AS m
    ),
    speed_source = 'osm_tag'
WHERE maxspeed ~ '\d+';

-- Tags like '0' would give a division by zero later, so treat them as missing 
UPDATE clean.edges
SET maxspeed_kmh = NULL, speed_source = NULL
WHERE maxspeed_kmh <= 0;

-- 3. Fill the nulls with the most common tagged speed for that road type
--    (only if at least 5 tagged roads of that type exist)
WITH counts AS (
    SELECT highway_main, maxspeed_kmh, count(*) AS n,
           sum(count(*)) OVER (PARTITION BY highway_main) AS total
    FROM clean.edges
    WHERE speed_source = 'osm_tag'
    GROUP BY highway_main, maxspeed_kmh
),
modes AS (
    SELECT DISTINCT ON (highway_main) highway_main, maxspeed_kmh AS speed
    FROM counts
    WHERE total >= 5
    ORDER BY highway_main, n DESC
)

UPDATE clean.edges e
SET maxspeed_kmh = m.speed,
    speed_source = 'inferred_mode'
FROM modes m
WHERE e.maxspeed_kmh IS NULL
  AND e.highway_main = m.highway_main;


-- 4. Last resort: fixed fallback by road type
UPDATE clean.edges
SET speed_source = 'fallback',
    maxspeed_kmh = CASE highway_main
        WHEN 'motorway'      THEN 100
        WHEN 'trunk'         THEN 80
        WHEN 'primary'       THEN 50
        WHEN 'secondary'     THEN 50
        WHEN 'tertiary'      THEN 30
        WHEN 'unclassified'  THEN 30
        WHEN 'residential'   THEN 30
        WHEN 'living_street' THEN 15
        WHEN 'busway'        THEN 30
        ELSE 30
    END
WHERE maxspeed_kmh IS NULL;

-- 5. Travel time in seconds
UPDATE clean.edges
SET cost_s = length_m / (maxspeed_kmh / 3.6);

CREATE INDEX IF NOT EXISTS idx_clean_edges_source ON clean.edges (source);
CREATE INDEX IF NOT EXISTS idx_clean_edges_target ON clean.edges (target);
ANALYZE clean.edges;