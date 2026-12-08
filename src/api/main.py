from fastapi import FastAPI, Query
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text 

from src.storage.db_connection import get_database_engine 

app = FastAPI(title="Utrecht Emergency Access API", version="0.1.0")

# Lets the Maplibre page (served from the origin ) call the API 

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["GET"],
    allow_headers=["*"]
)

engine = get_database_engine()

def feature_collection(inner_sql: str, **params) -> dict: 
    "Wrap a query that returns one GeoJSON Feature per row into a FeatureCollection"
    sql = text(f"""
        SELECT json_build_object(
            'type', 'FeatureCollection',
            'features', COALESCE(json_agg(feature), '[]'::json)
        )
        FROM ({inner_sql}) q
    """)
    with engine.connect() as conn:
        return conn.execute(sql, params).scalar()

@app.get("/health")
def health():
    with engine.connect() as conn:
        conn.execute(text("SELECT 1"))
    return {"status": "ok"}

@app.get("/nodes")
def nodes(
    min_time: float= Query(0, ge=0, description = "minimum travel time (min)"),
    max_time: float = Query(60, ge=0, description= "maximum travel time (min)")
): 
    "Road nodes with travel time to the nearest ER hospital"
    return feature_collection(
         """
        SELECT json_build_object(
            'type', 'Feature',
            'geometry', ST_AsGeoJSON(ST_Transform(geom, 4326))::json,
            'properties', json_build_object(
                'osm_id', osm_id,
                'travel_time_min', round(travel_time_min::numeric, 2),
                'band', band,
                'hospital', hospital_name
            )
        ) AS feature
        FROM results.node_nearest_hospital
        WHERE travel_time_min >= :min_time AND travel_time_min <= :max_time
        """,
        min_time=min_time, max_time=max_time,
    )

@app.get("/hospitals")
def hospitals():
    """Hospitals with an emergency department."""
    return feature_collection(
        """
        SELECT json_build_object(
            'type', 'Feature',
            'geometry', ST_AsGeoJSON(ST_Transform(geom, 4326))::json,
            'properties', json_build_object('id', id, 'name', name)
        ) AS feature
        FROM clean.hospitals
        WHERE has_er
        """

    )

@app.get("/service-areas")
def service_areas(minutes: int | None = Query(None,description="5, 8, or 10")):
    """Indicative catchment polygons per hospital"""
    return feature_collection(
        """
        SELECT json_build_object(
            'type', 'Feature',
            'geometry', ST_AsGeoJSON(ST_Transform(geom, 4326))::json,
            'properties', json_build_object('hospital', hospital_name, 'minutes', minutes)
        ) AS feature
        FROM results.service_areas
        WHERE (CAST(:minutes AS int) IS NULL OR minutes = CAST(:minutes AS int))
        """,
        minutes=minutes,
    )


@app.get("/stats")
def stats(threshold: float = Query(8, ge=0, description= "slow-access threshold (min)")):
    """Summary numbers for the dashboard."""
    sql = text("""
        SELECT count(*)                                         AS nodes_reached,
               round(avg(travel_time_min)::numeric, 2)          AS avg_min,
               round(max(travel_time_min)::numeric, 2)          AS max_min,
               count(*) FILTER (WHERE travel_time_min > :t)     AS over_threshold,
               round(100.0 * count(*) FILTER (WHERE travel_time_min > :t)
                     / count(*), 1)                             AS pct_over_threshold
        FROM results.node_nearest_hospital
    """)
    with engine.connect() as conn:
        row = conn.execute(sql, {"t": threshold}).mappings().one()
    return {"threshold_min": threshold, **{k: float(v) for k, v in row.items()}}

@app.get("/bands")
def bands():
    """Share of nodes per time band."""
    with engine.connect() as conn:
        rows = conn.execute(text("SELECT band, nodes, pct FROM results.access_bands")).mappings().all()
    return [{"band": r["band"], "nodes": r["nodes"], "pct": float(r["pct"])} for r in rows]