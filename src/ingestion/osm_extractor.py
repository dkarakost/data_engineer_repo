# import the libraries 
import osmnx as ox
import os 
from src.storage.db_connection import get_database_engine  # adjust to whatever your file exposes

def main():
    # define the area 
    place_name = "Utrecht, Netherlands"
    output_folder = 'Location_data/raw'

    # configure the OSMnx
    ox.settings.timeout = 180
    ox.settings.overpass_rate_limit = True
    ox.settings.use_cache = True

    #downlaod the road network
    print(f"Downloading the road network for {place_name}..")
    G = ox.graph_from_place(place_name, network_type = "drive")

    # convert the graph into Geodataframe 
    nodes, edges = ox.graph_to_gdfs(G)
    print(edges.crs)

    #download the hospitals 
    print(f"Downloading hospitals for {place_name}..")
    hospitals = ox.features_from_place(place_name, tags={"amenity": "hospital"})
    print(hospitals)

    # prepare for the database
    # u, v, key (edges) and osmid (nodes) are in the index, so move them to columns
    edges = edges.reset_index()
    nodes = nodes.reset_index()
    hospitals = hospitals.reset_index()

    # OSM tags can contain lists, which the database can't store, so turn them into text
    for col in edges.columns:
        if col != "geometry" and edges[col].dtype == "object":
            edges[col] = edges[col].astype(str)

    # keep only useful hospital columns (the ones that exist)
    wanted = ["element", "id", "name", "amenity", "emergency", "healthcare", "geometry"]
    hospitals = hospitals[[c for c in wanted if c in hospitals.columns]]

    # save a local backup (GeoPackage instead of shapefile)
    os.makedirs(output_folder, exist_ok=True)
    edges.to_file(os.path.join(output_folder, "osm_raw.gpkg"), layer="edges", driver="GPKG")
    nodes.to_file(os.path.join(output_folder, "osm_raw.gpkg"), layer="nodes", driver="GPKG")
    hospitals.to_file(os.path.join(output_folder, "osm_raw.gpkg"), layer="hospitals", driver="GPKG")

    # store in the database (raw schema)
    engine = get_database_engine()
    nodes.to_postgis("nodes", engine, schema= "raw", if_exists="replace", index=False)
    edges.to_postgis("edges", engine, schema= "raw", if_exists="replace", index=False)
    hospitals.to_postgis("hospitals",engine,schema="raw",if_exists="replace",index=False)
    print("Done")

if __name__ == "__main__":
    main()
