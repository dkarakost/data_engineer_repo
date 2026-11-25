CREATE INDEX IF NOT EXISTS idx_utrecht_roads_geometry
ON public.utrecht_roads 
USING GIST (geometry);

ANALYZE public.utrecht_roads; 