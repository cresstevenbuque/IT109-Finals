-- ============================================================
-- BasuraTrack — Fix Existing Barangays & Routes for Butuan City
-- Run this in Supabase Dashboard -> SQL Editor -> Run
-- Safe to run on an existing database (preserves profiles, trucks, schedules, logs)
-- ============================================================

BEGIN;

-- 1. Rename/fix existing barangays in `puroks` to real Butuan City barangays
UPDATE puroks
SET name = 'Barangay Libertad',
    description = 'Urban western barangay near Balangay Shrine and Robinsons Place Butuan',
    center_lat = 8.9442,
    center_lng = 125.5019
WHERE (id = 'a1000000-0000-0000-0000-000000000001' OR name IN ('Libertad', 'Purok 1 - Libertad', 'Barangay Libertad'))
  AND NOT EXISTS (SELECT 1 FROM puroks p2 WHERE p2.name = 'Barangay Libertad' AND p2.id <> puroks.id);

UPDATE puroks
SET name = 'Barangay Ampayon',
    description = 'Eastern educational hub home to Caraga State University',
    center_lat = 8.9613,
    center_lng = 125.6025
WHERE (id = 'a1000000-0000-0000-0000-000000000002' OR name IN ('Ampayon', 'Barangay Rizal', 'Barangay Ampayon'))
  AND NOT EXISTS (SELECT 1 FROM puroks p2 WHERE p2.name = 'Barangay Ampayon' AND p2.id <> puroks.id);

UPDATE puroks
SET name = 'Barangay Doongan',
    description = 'Urban administrative center along J. Rosales Avenue and City Hall',
    center_lat = 8.9593,
    center_lng = 125.5237
WHERE (id = 'a1000000-0000-0000-0000-000000000003' OR name IN ('Purok 3 - Mabini', 'Barangay Mabini', 'Barangay Doongan'))
  AND NOT EXISTS (SELECT 1 FROM puroks p2 WHERE p2.name = 'Barangay Doongan' AND p2.id <> puroks.id);

UPDATE puroks
SET name = 'Barangay Tandang Sora',
    description = 'Poblacion Brgy. 12 along T. Calo St, Villanueva St, and Lopez Jaena St',
    center_lat = 8.9481,
    center_lng = 125.5341
WHERE (id = 'a1000000-0000-0000-0000-000000000004' OR name IN ('Purok 4 - Tandang Sora', 'Barangay Bonifacio', 'Barangay Tandang Sora'))
  AND NOT EXISTS (SELECT 1 FROM puroks p2 WHERE p2.name = 'Barangay Tandang Sora' AND p2.id <> puroks.id);

-- 2. Add 4 more real Butuan City barangays (so there are 8 total)
INSERT INTO puroks (id, name, description, center_lat, center_lng) VALUES
  ('a1000000-0000-0000-0000-000000000005', 'Barangay Villa Kananga',
   'Southern residential and commercial barangay along Montilla Boulevard', 8.9296, 125.5379),
  ('a1000000-0000-0000-0000-000000000006', 'Barangay San Vicente',
   'Southern residential barangay in Butuan City', 8.9055, 125.5549),
  ('a1000000-0000-0000-0000-000000000007', 'Barangay Baan KM 3',
   'Eastern commercial corridor along the Butuan National Highway', 8.9492, 125.5783),
  ('a1000000-0000-0000-0000-000000000008', 'Barangay Ambago',
   'Northwestern residential and coastal barangay in Butuan City', 8.9607, 125.5069)
ON CONFLICT (name) DO NOTHING;

-- 3. Fix existing route names so every route matches its Butuan City barangay
UPDATE routes
SET name = 'Libertad Collection Route',
    purok_id = COALESCE((SELECT id FROM puroks WHERE name = 'Barangay Libertad' LIMIT 1), purok_id)
WHERE id = 'c1000000-0000-0000-0000-000000000001'
   OR name = 'Libertad Main Route';

UPDATE routes
SET name = 'Ampayon Collection Route',
    purok_id = COALESCE((SELECT id FROM puroks WHERE name = 'Barangay Ampayon' LIMIT 1), purok_id)
WHERE id = 'c1000000-0000-0000-0000-000000000002'
   OR name = 'Rizal Loop Route';

UPDATE routes
SET name = 'Doongan Collection Route',
    purok_id = COALESCE((SELECT id FROM puroks WHERE name = 'Barangay Doongan' LIMIT 1), purok_id)
WHERE id = 'c1000000-0000-0000-0000-000000000003'
   OR name = 'Mabini Circuit Route';

UPDATE routes
SET name = 'Tandang Sora Collection Route',
    purok_id = COALESCE((SELECT id FROM puroks WHERE name = 'Barangay Tandang Sora' LIMIT 1), purok_id)
WHERE id = 'c1000000-0000-0000-0000-000000000004'
   OR name = 'Bonifacio River Route';

-- 4. Create collection routes for the remaining Butuan City barangays (and any barangay without a route)
INSERT INTO routes (name, purok_id, truck_id, color)
SELECT
  REPLACE(p.name, 'Barangay ', '') || ' Collection Route',
  p.id,
  CASE p.name
    WHEN 'Barangay Villa Kananga' THEN (SELECT id FROM trucks WHERE status = 'active' ORDER BY plate_no LIMIT 1)
    WHEN 'Barangay Baan KM 3' THEN (SELECT id FROM trucks WHERE status = 'active' ORDER BY plate_no LIMIT 1)
    ELSE (SELECT id FROM trucks WHERE status = 'active' ORDER BY plate_no DESC LIMIT 1)
  END,
  CASE p.name
    WHEN 'Barangay Libertad' THEN '#4CAF50'
    WHEN 'Barangay Ampayon' THEN '#2196F3'
    WHEN 'Barangay Doongan' THEN '#FF9800'
    WHEN 'Barangay Tandang Sora' THEN '#9C27B0'
    WHEN 'Barangay Villa Kananga' THEN '#009688'
    WHEN 'Barangay San Vicente' THEN '#E91E63'
    WHEN 'Barangay Baan KM 3' THEN '#3F51B5'
    WHEN 'Barangay Ambago' THEN '#795548'
    ELSE '#607D8B'
  END
FROM puroks p
WHERE NOT EXISTS (
  SELECT 1 FROM routes r WHERE r.purok_id = p.id
);

-- 5. Refresh route_stops so every route has real Butuan City landmarks & coordinates
DELETE FROM route_stops
WHERE route_id IN (
  SELECT id FROM routes WHERE name IN (
    'Libertad Collection Route',
    'Ampayon Collection Route',
    'Doongan Collection Route',
    'Tandang Sora Collection Route',
    'Villa Kananga Collection Route',
    'San Vicente Collection Route',
    'Baan KM 3 Collection Route',
    'Ambago Collection Route'
  )
);

INSERT INTO route_stops (route_id, stop_order, label, lat, lng)
SELECT r.id, s.stop_order, s.label, s.lat, s.lng
FROM routes r
JOIN (VALUES
  ('Libertad Collection Route', 1, 'Libertad Barangay Hall', 8.9442, 125.5019),
  ('Libertad Collection Route', 2, 'Balangay Shrine Area', 8.9455, 125.5005),
  ('Libertad Collection Route', 3, 'Libertad Public Market', 8.9435, 125.5060),
  ('Libertad Collection Route', 4, 'Robinsons Place Butuan Frontage', 8.9430, 125.5180),

  ('Ampayon Collection Route', 1, 'Ampayon Barangay Hall', 8.9613, 125.6025),
  ('Ampayon Collection Route', 2, 'Caraga State University Gate', 8.9557, 125.5978),
  ('Ampayon Collection Route', 3, 'Ampayon Public Market', 8.9602, 125.5995),
  ('Ampayon Collection Route', 4, 'Ampayon Highway Junction', 8.9620, 125.6050),

  ('Doongan Collection Route', 1, 'Doongan Barangay Hall', 8.9593, 125.5237),
  ('Doongan Collection Route', 2, 'Butuan City Hall (J. Rosales Ave)', 8.9537, 125.5278),
  ('Doongan Collection Route', 3, 'Doongan Parish Church', 8.9555, 125.5275),
  ('Doongan Collection Route', 4, 'Doongan Residential Zone', 8.9605, 125.5210),

  ('Tandang Sora Collection Route', 1, 'T. Calo St West (Brgy. Tandang Sora)', 8.9516, 125.5305),
  ('Tandang Sora Collection Route', 2, 'T. Calo St - Montilla Blvd Corner', 8.9515, 125.5365),
  ('Tandang Sora Collection Route', 3, 'West Villanueva St East', 8.9498, 125.5365),
  ('Tandang Sora Collection Route', 4, 'J.C. Aquino Ave - Montilla Blvd', 8.9464, 125.5365),
  ('Tandang Sora Collection Route', 5, 'Jose B. Azote St / J.C. Aquino West', 8.9464, 125.5302),
  ('Tandang Sora Collection Route', 6, 'West Lopez Jaena St (Tandang Sora Center)', 8.9485, 125.5322),

  ('Villa Kananga Collection Route', 1, 'Villa Kananga Barangay Hall', 8.9296, 125.5379),
  ('Villa Kananga Collection Route', 2, 'Montilla Blvd South Entry', 8.9320, 125.5390),
  ('Villa Kananga Collection Route', 3, 'Villa Kananga School Zone', 8.9285, 125.5365),
  ('Villa Kananga Collection Route', 4, 'Villa Kananga Subdivision', 8.9270, 125.5385),

  ('San Vicente Collection Route', 1, 'San Vicente Barangay Hall', 8.9055, 125.5549),
  ('San Vicente Collection Route', 2, 'San Vicente Covered Court', 8.9065, 125.5535),
  ('San Vicente Collection Route', 3, 'San Vicente Main Road', 8.9045, 125.5560),
  ('San Vicente Collection Route', 4, 'San Vicente Chapel', 8.9038, 125.5540),

  ('Baan KM 3 Collection Route', 1, 'Baan KM 3 Barangay Hall', 8.9492, 125.5783),
  ('Baan KM 3 Collection Route', 2, 'Baan Viaduct Approach', 8.9485, 125.5735),
  ('Baan KM 3 Collection Route', 3, 'Baan Commercial Strip', 8.9498, 125.5800),
  ('Baan KM 3 Collection Route', 4, 'Baan Residential Block', 8.9510, 125.5775),

  ('Ambago Collection Route', 1, 'Ambago Barangay Hall', 8.9607, 125.5069),
  ('Ambago Collection Route', 2, 'Ambago Elementary School', 8.9615, 125.5082),
  ('Ambago Collection Route', 3, 'Ambago Coastal Road', 8.9630, 125.5055),
  ('Ambago Collection Route', 4, 'Ambago Residential Area', 8.9592, 125.5090)
) AS s(route_name, stop_order, label, lat, lng)
  ON r.name = s.route_name;

-- 6. Ensure every barangay route has weekly collection schedules
INSERT INTO schedules (route_id, day_of_week, start_time, end_time, waste_type, active)
SELECT r.id, w.day_of_week, w.start_time, w.end_time, w.waste_type, true
FROM routes r
CROSS JOIN (VALUES
  (1, '06:00'::time, '09:00'::time, 'biodegradable'),
  (3, '06:00'::time, '09:00'::time, 'non_biodegradable'),
  (5, '06:00'::time, '09:00'::time, 'recyclable'),
  (6, '06:00'::time, '09:00'::time, 'residual')
) AS w(day_of_week, start_time, end_time, waste_type)
WHERE NOT EXISTS (
  SELECT 1 FROM schedules sc WHERE sc.route_id = r.id
);

COMMIT;
