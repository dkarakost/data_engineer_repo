-- PostGIS extension 
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pgrouting;

-- raw data: data that downloaded from OSM 
CREATE SCHEMA IF NOT EXISTS raw; 

-- clean data: validated and corrected data used ofr the analysis 
CREATE SCHEMA IF NOT EXISTS clean; 

-- results: output of the analysis, read by the web app 
CREATE SCHEMA IF NOT EXISTS results;