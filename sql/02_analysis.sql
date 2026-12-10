-- Uber Trips: business questions (SQLite dialect). Booking value = fare_amount + Surge_Fee

-- Q1. Headline KPIs
SELECT COUNT(*) AS trips,
       ROUND(SUM(fare_amount + Surge_Fee)) AS booking_value,
       ROUND(AVG(fare_amount + Surge_Fee), 2) AS avg_value,
       ROUND(SUM(trip_distance)) AS miles,
       ROUND(AVG((julianday(Drop_Off_Time) - julianday(Pickup_Time)) * 1440), 1) AS avg_minutes
FROM trips;

-- Q2. Vehicle mix: volume share vs price per trip
SELECT Vehicle, COUNT(*) AS trips,
       ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM trips), 1) AS pct_trips,
       ROUND(AVG(fare_amount + Surge_Fee), 2) AS avg_value
FROM trips GROUP BY Vehicle ORDER BY trips DESC;

-- Q3. Hour-of-day demand
SELECT CAST(strftime('%H', Pickup_Time) AS INT) AS hour, COUNT(*) AS trips
FROM trips GROUP BY hour ORDER BY hour;

-- Q4. Day-of-week demand per day (June 2024 has five Saturdays and five Sundays, so totals mislead)
SELECT CASE strftime('%w', Pickup_Time) WHEN '0' THEN 'Sun' WHEN '1' THEN 'Mon' WHEN '2' THEN 'Tue' WHEN '3' THEN 'Wed'
                                        WHEN '4' THEN 'Thu' WHEN '5' THEN 'Fri' ELSE 'Sat' END AS dow,
       COUNT(*) AS trips, COUNT(DISTINCT date(Pickup_Time)) AS days,
       ROUND(1.0 * COUNT(*) / COUNT(DISTINCT date(Pickup_Time))) AS trips_per_day
FROM trips GROUP BY dow ORDER BY trips_per_day DESC;

-- Q5. Top pickup zones and borough share
SELECT l.Location, COUNT(*) AS pickups FROM trips t JOIN locations l ON l.LocationID = t.PULocationID
GROUP BY l.Location ORDER BY pickups DESC LIMIT 10;

SELECT l.City, COUNT(*) AS pickups, ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM trips), 1) AS pct
FROM trips t JOIN locations l ON l.LocationID = t.PULocationID GROUP BY l.City ORDER BY pickups DESC;

-- Q6. Payment mix
SELECT Payment_type, COUNT(*) AS trips, ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM trips), 1) AS pct
FROM trips GROUP BY Payment_type ORDER BY trips DESC;

-- Q7. Surge: how often, and how much of revenue
SELECT ROUND(100.0 * AVG(Surge_Fee > 0), 1) AS pct_trips_with_surge,
       ROUND(100.0 * SUM(Surge_Fee) / SUM(fare_amount + Surge_Fee), 1) AS pct_value_from_surge
FROM trips;

-- Q8. Busiest pickup zone per hour window using a window function
WITH z AS (
  SELECT CAST(strftime('%H', Pickup_Time) AS INT) AS hour, l.Location, COUNT(*) AS trips
  FROM trips t JOIN locations l ON l.LocationID = t.PULocationID GROUP BY hour, l.Location),
r AS (SELECT *, ROW_NUMBER() OVER (PARTITION BY hour ORDER BY trips DESC) AS rn FROM z)
SELECT hour, Location, trips FROM r WHERE rn = 1 ORDER BY hour;
