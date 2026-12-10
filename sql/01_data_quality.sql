-- Uber Trips: data-quality checks (SQLite dialect). Tables: trips, locations
-- Duration in minutes = (julianday(Drop_Off_Time) - julianday(Pickup_Time)) * 1440

-- 1. Grain: one row per trip
SELECT COUNT(*) AS rows, COUNT(DISTINCT Trip_ID) AS distinct_trips FROM trips;

-- 2. Drop-off at or before pickup (impossible)
SELECT Trip_ID, Pickup_Time, Drop_Off_Time FROM trips WHERE Drop_Off_Time <= Pickup_Time;

-- 3. Orphan location keys (expect 0)
SELECT COUNT(*) AS bad_pickup  FROM trips WHERE PULocationID NOT IN (SELECT LocationID FROM locations);
SELECT COUNT(*) AS bad_dropoff FROM trips WHERE DOLocationID NOT IN (SELECT LocationID FROM locations);

-- 4. Distance outliers (> 50 miles in a city dataset whose mean is ~3.4 miles)
SELECT Trip_ID, trip_distance, fare_amount, Surge_Fee,
       ROUND((julianday(Drop_Off_Time) - julianday(Pickup_Time)) * 24, 1) AS hours
FROM trips WHERE trip_distance > 50 ORDER BY trip_distance DESC;

-- 5. Very long trips (> 3 hours)
SELECT COUNT(*) AS trips_over_3h FROM trips WHERE (julianday(Drop_Off_Time) - julianday(Pickup_Time)) * 24 > 3;

-- 6. Locations with no city (unmapped zones)
SELECT COUNT(*) AS zones_without_city FROM locations WHERE City IS NULL OR City = 'N/A';
