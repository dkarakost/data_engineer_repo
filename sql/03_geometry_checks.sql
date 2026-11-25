-- Count missing geometries
SELECT COUNT(*) AS missing_geometries
FROM public.utrecht_roads
WHERE geometry IS NULL;

-- Count empty geometries
SELECT COUNT(*) AS empty_geometries
FROM public.utrecht_roads
WHERE ST_IsEmpty(geometry);

-- Count invalid geometries
SELECT COUNT(*) AS invalid_geometries
FROM public.utrecht_roads
WHERE NOT ST_IsValid(geometry);

-- Inspect geometry types
SELECT GeometryType(geometry), COUNT(*)
FROM public.utrecht_roads
GROUP BY GeometryType(geometry);

-- Inspect coordinate reference systems
SELECT ST_SRID(geometry), COUNT(*)
FROM public.utrecht_roads
GROUP BY ST_SRID(geometry);