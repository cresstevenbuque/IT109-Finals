-- ============================================================
-- BasuraTrack — Seed Data (Butuan City Barangays)
-- Run AFTER schema.sql in Supabase SQL Editor
-- ============================================================
-- NOTE: User accounts must be created via Supabase Auth API or Dashboard.
-- This seed assumes the following users exist in auth.users with these IDs.
-- You can create them via the Auth dashboard or use the app's register page.
--
-- Test Accounts (create these in Supabase Auth → Users → Add User):
--   admin@basuratrack.test      / Admin123!     (then set role to 'admin' in profiles)
--   collector1@basuratrack.test / Collector123!
--   collector2@basuratrack.test / Collector123!
--   resident1@basuratrack.test through resident15@basuratrack.test / Resident123!
--
-- After creating them, run this seed, then update profiles with the correct auth IDs.

-- ============================================================
-- BARANGAYS (8 real barangays in Butuan City)
-- ============================================================
INSERT INTO puroks (id, name, description, center_lat, center_lng) VALUES
  ('a1000000-0000-0000-0000-000000000001', 'Barangay Libertad',
   'Urban western barangay near Balangay Shrine and Robinsons Place Butuan', 8.9442, 125.5019),
  ('a1000000-0000-0000-0000-000000000002', 'Barangay Ampayon',
   'Eastern educational hub home to Caraga State University', 8.9613, 125.6025),
  ('a1000000-0000-0000-0000-000000000003', 'Barangay Doongan',
   'Urban administrative center along J. Rosales Avenue and City Hall', 8.9593, 125.5237),
  ('a1000000-0000-0000-0000-000000000004', 'Barangay Tandang Sora',
   'Poblacion Brgy. 12 along T. Calo St, Villanueva St, and Lopez Jaena St', 8.9481, 125.5341),
  ('a1000000-0000-0000-0000-000000000005', 'Barangay Villa Kananga',
   'Southern residential and commercial barangay along Montilla Boulevard', 8.9296, 125.5379),
  ('a1000000-0000-0000-0000-000000000006', 'Barangay San Vicente',
   'Southern residential barangay in Butuan City', 8.9055, 125.5549),
  ('a1000000-0000-0000-0000-000000000007', 'Barangay Baan KM 3',
   'Eastern commercial corridor along the Butuan National Highway', 8.9492, 125.5783),
  ('a1000000-0000-0000-0000-000000000008', 'Barangay Ambago',
   'Northwestern residential and coastal barangay in Butuan City', 8.9607, 125.5069)
ON CONFLICT DO NOTHING;

-- ============================================================
-- TRUCKS (8 active trucks — 1 dedicated truck per barangay + 1 backup)
-- ============================================================
INSERT INTO trucks (id, plate_no, capacity, status) VALUES
  ('b1000000-0000-0000-0000-000000000001', 'AGN-1234', '6 cubic meters', 'active'),
  ('b1000000-0000-0000-0000-000000000002', 'AGN-5678', '8 cubic meters', 'active'),
  ('b1000000-0000-0000-0000-000000000004', 'AGN-2403', '6 cubic meters', 'active'),
  ('b1000000-0000-0000-0000-000000000005', 'AGN-2404', '6 cubic meters', 'active'),
  ('b1000000-0000-0000-0000-000000000006', 'AGN-2405', '8 cubic meters', 'active'),
  ('b1000000-0000-0000-0000-000000000007', 'AGN-2406', '6 cubic meters', 'active'),
  ('b1000000-0000-0000-0000-000000000008', 'AGN-2407', '8 cubic meters', 'active'),
  ('b1000000-0000-0000-0000-000000000009', 'AGN-2408', '6 cubic meters', 'active'),
  ('b1000000-0000-0000-0000-000000000003', 'AGN-9012', '6 cubic meters', 'maintenance')
ON CONFLICT DO NOTHING;

-- ============================================================
-- ROUTES (8 collection routes, 1 dedicated route & truck per barangay)
-- Collector IDs will be updated after user accounts are created
-- ============================================================
INSERT INTO routes (id, name, purok_id, truck_id, collector_id, color) VALUES
  ('c1000000-0000-0000-0000-000000000001', 'Libertad Collection Route',
   'a1000000-0000-0000-0000-000000000001', 'b1000000-0000-0000-0000-000000000001', NULL, '#4CAF50'),
  ('c1000000-0000-0000-0000-000000000002', 'Ampayon Collection Route',
   'a1000000-0000-0000-0000-000000000002', 'b1000000-0000-0000-0000-000000000002', NULL, '#2196F3'),
  ('c1000000-0000-0000-0000-000000000003', 'Doongan Collection Route',
   'a1000000-0000-0000-0000-000000000003', 'b1000000-0000-0000-0000-000000000004', NULL, '#FF9800'),
  ('c1000000-0000-0000-0000-000000000004', 'Tandang Sora Collection Route',
   'a1000000-0000-0000-0000-000000000004', 'b1000000-0000-0000-0000-000000000005', NULL, '#9C27B0'),
  ('c1000000-0000-0000-0000-000000000005', 'Villa Kananga Collection Route',
   'a1000000-0000-0000-0000-000000000005', 'b1000000-0000-0000-0000-000000000006', NULL, '#009688'),
  ('c1000000-0000-0000-0000-000000000006', 'San Vicente Collection Route',
   'a1000000-0000-0000-0000-000000000006', 'b1000000-0000-0000-0000-000000000007', NULL, '#E91E63'),
  ('c1000000-0000-0000-0000-000000000007', 'Baan KM 3 Collection Route',
   'a1000000-0000-0000-0000-000000000007', 'b1000000-0000-0000-0000-000000000008', NULL, '#3F51B5'),
  ('c1000000-0000-0000-0000-000000000008', 'Ambago Collection Route',
   'a1000000-0000-0000-0000-000000000008', 'b1000000-0000-0000-0000-000000000009', NULL, '#795548')
ON CONFLICT DO NOTHING;

-- ============================================================
-- ROUTE STOPS (wide coverage inside each real Butuan City barangay)
-- ============================================================
INSERT INTO route_stops (route_id, stop_order, label, lat, lng) VALUES
  -- Libertad Collection Route (6 stops across Brgy. Libertad)
  ('c1000000-0000-0000-0000-000000000001', 1, 'Balangay Shrine / West Libertad', 8.9468, 125.4985),
  ('c1000000-0000-0000-0000-000000000001', 2, 'Libertad Barangay Hall', 8.9442, 125.5019),
  ('c1000000-0000-0000-0000-000000000001', 3, 'Libertad Public Market', 8.9435, 125.5065),
  ('c1000000-0000-0000-0000-000000000001', 4, 'Libertad - Capitol Drive', 8.9412, 125.5095),
  ('c1000000-0000-0000-0000-000000000001', 5, 'J.C. Aquino Ave (Libertad East)', 8.9428, 125.5145),
  ('c1000000-0000-0000-0000-000000000001', 6, 'Robinsons Place Butuan Frontage', 8.9432, 125.5185),

  -- Ampayon Collection Route (6 stops across Brgy. Ampayon)
  ('c1000000-0000-0000-0000-000000000002', 1, 'Caraga State University (CSU) Gate', 8.9557, 125.5978),
  ('c1000000-0000-0000-0000-000000000002', 2, 'CSU Village / Ampayon West', 8.9582, 125.5955),
  ('c1000000-0000-0000-0000-000000000002', 3, 'Ampayon Public Market', 8.9604, 125.5998),
  ('c1000000-0000-0000-0000-000000000002', 4, 'Ampayon Barangay Hall', 8.9613, 125.6025),
  ('c1000000-0000-0000-0000-000000000002', 5, 'Ampayon East Highway', 8.9625, 125.6065),
  ('c1000000-0000-0000-0000-000000000002', 6, 'Ampayon North Residential', 8.9645, 125.6015),

  -- Doongan Collection Route (6 stops across Brgy. Doongan)
  ('c1000000-0000-0000-0000-000000000003', 1, 'Doongan West (Salvador Calo St)', 8.9612, 125.5178),
  ('c1000000-0000-0000-0000-000000000003', 2, 'Doongan Residential Zone', 8.9605, 125.5210),
  ('c1000000-0000-0000-0000-000000000003', 3, 'Doongan Barangay Hall', 8.9593, 125.5237),
  ('c1000000-0000-0000-0000-000000000003', 4, 'Doongan Road South', 8.9562, 125.5238),
  ('c1000000-0000-0000-0000-000000000003', 5, 'Butuan City Hall (J. Rosales Ave)', 8.9537, 125.5278),
  ('c1000000-0000-0000-0000-000000000003', 6, 'Doongan Parish Church (J. Rosales Ave)', 8.9555, 125.5275),

  -- Tandang Sora Collection Route (6 stops inside actual Brgy. Tandang Sora)
  ('c1000000-0000-0000-0000-000000000004', 1, 'T. Calo St West (Brgy. Tandang Sora)', 8.9516, 125.5305),
  ('c1000000-0000-0000-0000-000000000004', 2, 'T. Calo St - Montilla Blvd Corner', 8.9515, 125.5365),
  ('c1000000-0000-0000-0000-000000000004', 3, 'West Villanueva St East', 8.9498, 125.5365),
  ('c1000000-0000-0000-0000-000000000004', 4, 'J.C. Aquino Ave - Montilla Blvd', 8.9464, 125.5365),
  ('c1000000-0000-0000-0000-000000000004', 5, 'Jose B. Azote St / J.C. Aquino West', 8.9464, 125.5302),
  ('c1000000-0000-0000-0000-000000000004', 6, 'West Lopez Jaena St (Tandang Sora Center)', 8.9485, 125.5322),

  -- Villa Kananga Collection Route (6 stops across Brgy. Villa Kananga)
  ('c1000000-0000-0000-0000-000000000005', 1, 'Villa Kananga North (Montalban St)', 8.9355, 125.5320),
  ('c1000000-0000-0000-0000-000000000005', 2, 'Villa Kananga West Residential', 8.9330, 125.5305),
  ('c1000000-0000-0000-0000-000000000005', 3, 'Villa Kananga Barangay Hall', 8.9298, 125.5365),
  ('c1000000-0000-0000-0000-000000000005', 4, 'Villa Kananga Interior Road', 8.9275, 125.5345),
  ('c1000000-0000-0000-0000-000000000005', 5, 'Villa Kananga South Highway', 8.9248, 125.5382),
  ('c1000000-0000-0000-0000-000000000005', 6, 'Montilla Blvd South (Villa Kananga East)', 8.9315, 125.5398),

  -- San Vicente Collection Route (6 stops across Brgy. San Vicente)
  ('c1000000-0000-0000-0000-000000000006', 1, 'San Vicente North Entrance', 8.9118, 125.5528),
  ('c1000000-0000-0000-0000-000000000006', 2, 'San Vicente West Residential', 8.9088, 125.5502),
  ('c1000000-0000-0000-0000-000000000006', 3, 'San Vicente Barangay Hall', 8.9058, 125.5545),
  ('c1000000-0000-0000-0000-000000000006', 4, 'San Vicente Covered Court', 8.9045, 125.5525),
  ('c1000000-0000-0000-0000-000000000006', 5, 'San Vicente South Road', 8.9018, 125.5558),
  ('c1000000-0000-0000-0000-000000000006', 6, 'San Vicente East Chapel', 8.9065, 125.5582),

  -- Baan KM 3 Collection Route (6 stops across Brgy. Baan KM 3)
  ('c1000000-0000-0000-0000-000000000007', 1, 'Baan KM 3 West Junction', 8.9472, 125.5689),
  ('c1000000-0000-0000-0000-000000000007', 2, 'Baan Viaduct East Approach', 8.9485, 125.5735),
  ('c1000000-0000-0000-0000-000000000007', 3, 'Baan KM 3 Barangay Hall', 8.9492, 125.5783),
  ('c1000000-0000-0000-0000-000000000007', 4, 'Baan Commercial Strip', 8.9498, 125.5825),
  ('c1000000-0000-0000-0000-000000000007', 5, 'Baan North Residential', 8.9522, 125.5795),
  ('c1000000-0000-0000-0000-000000000007', 6, 'Baan Interior Block', 8.9515, 125.5750),

  -- Ambago Collection Route (6 stops across Brgy. Ambago)
  ('c1000000-0000-0000-0000-000000000008', 1, 'Ambago South Junction', 8.9572, 125.5095),
  ('c1000000-0000-0000-0000-000000000008', 2, 'Ambago Residential East', 8.9595, 125.5112),
  ('c1000000-0000-0000-0000-000000000008', 3, 'Ambago Barangay Hall', 8.9607, 125.5069),
  ('c1000000-0000-0000-0000-000000000008', 4, 'Ambago Elementary School', 8.9618, 125.5082),
  ('c1000000-0000-0000-0000-000000000008', 5, 'Ambago Coastal Road North', 8.9642, 125.5050),
  ('c1000000-0000-0000-0000-000000000008', 6, 'Ambago West Purok Area', 8.9610, 125.5025)
ON CONFLICT DO NOTHING;

-- ============================================================
-- SCHEDULES (uniform 1 waste type per day, 4 routes per day)
-- day_of_week: 0=Sunday, 1=Monday ... 6=Saturday
-- ============================================================
INSERT INTO schedules (id, route_id, day_of_week, start_time, end_time, waste_type, active) VALUES
  -- Monday (1): Biodegradable ONLY (Group A)
  ('d1000000-0000-0000-0000-000000000001', 'c1000000-0000-0000-0000-000000000001', 1, '06:00', '09:00', 'biodegradable', true),
  ('d1000000-0000-0000-0000-000000000002', 'c1000000-0000-0000-0000-000000000002', 1, '06:00', '09:00', 'biodegradable', true),
  ('d1000000-0000-0000-0000-000000000003', 'c1000000-0000-0000-0000-000000000003', 1, '07:00', '10:00', 'biodegradable', true),
  ('d1000000-0000-0000-0000-000000000004', 'c1000000-0000-0000-0000-000000000004', 1, '07:00', '10:00', 'biodegradable', true),

  -- Tuesday (2): Non-Biodegradable ONLY (Group A)
  ('d1000000-0000-0000-0000-000000000005', 'c1000000-0000-0000-0000-000000000001', 2, '06:00', '09:00', 'non_biodegradable', true),
  ('d1000000-0000-0000-0000-000000000006', 'c1000000-0000-0000-0000-000000000002', 2, '06:00', '09:00', 'non_biodegradable', true),
  ('d1000000-0000-0000-0000-000000000007', 'c1000000-0000-0000-0000-000000000003', 2, '07:00', '10:00', 'non_biodegradable', true),
  ('d1000000-0000-0000-0000-000000000008', 'c1000000-0000-0000-0000-000000000004', 2, '07:00', '10:00', 'non_biodegradable', true),

  -- Wednesday (3): Recyclable ONLY (Group A)
  ('d1000000-0000-0000-0000-000000000009', 'c1000000-0000-0000-0000-000000000001', 3, '06:00', '09:00', 'recyclable', true),
  ('d1000000-0000-0000-0000-000000000010', 'c1000000-0000-0000-0000-000000000002', 3, '06:00', '09:00', 'recyclable', true),
  ('d1000000-0000-0000-0000-000000000011', 'c1000000-0000-0000-0000-000000000003', 3, '07:00', '10:00', 'recyclable', true),
  ('d1000000-0000-0000-0000-000000000012', 'c1000000-0000-0000-0000-000000000004', 3, '07:00', '10:00', 'recyclable', true),

  -- Thursday (4): Residual ONLY (Group A)
  ('d1000000-0000-0000-0000-000000000013', 'c1000000-0000-0000-0000-000000000001', 4, '06:00', '09:00', 'residual', true),
  ('d1000000-0000-0000-0000-000000000014', 'c1000000-0000-0000-0000-000000000002', 4, '06:00', '09:00', 'residual', true),
  ('d1000000-0000-0000-0000-000000000015', 'c1000000-0000-0000-0000-000000000003', 4, '07:00', '10:00', 'residual', true),
  ('d1000000-0000-0000-0000-000000000016', 'c1000000-0000-0000-0000-000000000004', 4, '07:00', '10:00', 'residual', true),

  -- Friday (5): Biodegradable ONLY (Group B)
  ('d1000000-0000-0000-0000-000000000017', 'c1000000-0000-0000-0000-000000000005', 5, '06:00', '09:00', 'biodegradable', true),
  ('d1000000-0000-0000-0000-000000000018', 'c1000000-0000-0000-0000-000000000006', 5, '06:00', '09:00', 'biodegradable', true),
  ('d1000000-0000-0000-0000-000000000019', 'c1000000-0000-0000-0000-000000000007', 5, '07:00', '10:00', 'biodegradable', true),
  ('d1000000-0000-0000-0000-000000000020', 'c1000000-0000-0000-0000-000000000008', 5, '07:00', '10:00', 'biodegradable', true),

  -- Saturday (6): Non-Biodegradable ONLY (Group B)
  ('d1000000-0000-0000-0000-000000000021', 'c1000000-0000-0000-0000-000000000005', 6, '06:00', '09:00', 'non_biodegradable', true),
  ('d1000000-0000-0000-0000-000000000022', 'c1000000-0000-0000-0000-000000000006', 6, '06:00', '09:00', 'non_biodegradable', true),
  ('d1000000-0000-0000-0000-000000000023', 'c1000000-0000-0000-0000-000000000007', 6, '07:00', '10:00', 'non_biodegradable', true),
  ('d1000000-0000-0000-0000-000000000024', 'c1000000-0000-0000-0000-000000000008', 6, '07:00', '10:00', 'non_biodegradable', true),

  -- Sunday (0): Recyclable ONLY (Group B)
  ('d1000000-0000-0000-0000-000000000025', 'c1000000-0000-0000-0000-000000000005', 0, '06:00', '09:00', 'recyclable', true),
  ('d1000000-0000-0000-0000-000000000026', 'c1000000-0000-0000-0000-000000000006', 0, '06:00', '09:00', 'recyclable', true),
  ('d1000000-0000-0000-0000-000000000027', 'c1000000-0000-0000-0000-000000000007', 0, '07:00', '10:00', 'recyclable', true),
  ('d1000000-0000-0000-0000-000000000028', 'c1000000-0000-0000-0000-000000000008', 0, '07:00', '10:00', 'recyclable', true)
ON CONFLICT DO NOTHING;

-- ============================================================
-- SAMPLE COLLECTION LOGS (recent 7 days across all 8 barangay routes)
-- ============================================================
INSERT INTO collection_logs (schedule_id, collection_date, status, notes) VALUES
  -- Libertad, Ampayon, Doongan, Tandang Sora, Villa Kananga
  ('d1000000-0000-0000-0000-000000000001', CURRENT_DATE - INTERVAL '6 days', 'completed', 'Collected 4 cubic meters'),
  ('d1000000-0000-0000-0000-000000000002', CURRENT_DATE - INTERVAL '6 days', 'completed', 'Smooth collection'),
  ('d1000000-0000-0000-0000-000000000003', CURRENT_DATE - INTERVAL '6 days', 'delayed', 'Minor traffic delay along J. Rosales Ave'),
  ('d1000000-0000-0000-0000-000000000004', CURRENT_DATE - INTERVAL '6 days', 'completed', 'Completed on schedule'),
  ('d1000000-0000-0000-0000-000000000025', CURRENT_DATE - INTERVAL '6 days', 'completed', 'Recyclables sorted'),

  -- Villa Kananga, San Vicente, Baan KM 3, Ambago, Libertad
  ('d1000000-0000-0000-0000-000000000017', CURRENT_DATE - INTERVAL '5 days', 'completed', 'Completed on schedule'),
  ('d1000000-0000-0000-0000-000000000018', CURRENT_DATE - INTERVAL '5 days', 'completed', NULL),
  ('d1000000-0000-0000-0000-000000000019', CURRENT_DATE - INTERVAL '5 days', 'delayed', 'Heavy morning traffic on highway'),
  ('d1000000-0000-0000-0000-000000000020', CURRENT_DATE - INTERVAL '5 days', 'completed', NULL),
  ('d1000000-0000-0000-0000-000000000005', CURRENT_DATE - INTERVAL '5 days', 'completed', NULL),

  -- Recent mid-week collections across all 8 barangays
  ('d1000000-0000-0000-0000-000000000006', CURRENT_DATE - INTERVAL '3 days', 'completed', 'Heavy load today'),
  ('d1000000-0000-0000-0000-000000000007', CURRENT_DATE - INTERVAL '3 days', 'skipped', 'Heavy rain, side street flooded'),
  ('d1000000-0000-0000-0000-000000000008', CURRENT_DATE - INTERVAL '3 days', 'completed', NULL),
  ('d1000000-0000-0000-0000-000000000026', CURRENT_DATE - INTERVAL '3 days', 'completed', NULL),
  ('d1000000-0000-0000-0000-000000000027', CURRENT_DATE - INTERVAL '3 days', 'completed', 'Lots of recyclables today'),
  ('d1000000-0000-0000-0000-000000000021', CURRENT_DATE - INTERVAL '2 days', 'completed', NULL),
  ('d1000000-0000-0000-0000-000000000022', CURRENT_DATE - INTERVAL '2 days', 'completed', NULL),
  ('d1000000-0000-0000-0000-000000000023', CURRENT_DATE - INTERVAL '2 days', 'completed', NULL),
  ('d1000000-0000-0000-0000-000000000024', CURRENT_DATE - INTERVAL '2 days', 'delayed', 'Started 30 minutes late'),
  ('d1000000-0000-0000-0000-000000000009', CURRENT_DATE - INTERVAL '2 days', 'completed', NULL)
ON CONFLICT (schedule_id, collection_date) DO NOTHING;

-- ============================================================
-- SAMPLE ANNOUNCEMENTS
-- ============================================================
INSERT INTO announcements (title, body, purok_id, sms_sent) VALUES
  ('Uniform Weekly Waste Collection Schedule',
   'Please follow Butuan City''s uniform daily waste schedule: MONDAY & FRIDAY — Biodegradable (Green), TUESDAY & SATURDAY — Non-Biodegradable (Orange), WEDNESDAY & SUNDAY — Recyclable (Blue), THURSDAY — Residual Waste (Red). Please set bins out before 6:00 AM.',
   NULL, true),
  ('Weather Advisory: Light Rain Forecast',
   'Due to forecasted rainfall across Butuan City, collection trucks may experience minor delays on low-lying streets. Please tie garbage bags securely and keep bins covered.',
   NULL, false),
  ('Barangay Libertad Special Bulky Waste Pickup',
   'There will be a special bulky waste collection in Barangay Libertad near Balangay Shrine and Libertad Public Market this Saturday from 7:00 AM to 11:00 AM.',
   'a1000000-0000-0000-0000-000000000001', false),
  ('Doongan & City Hall Segregation Reminder',
   'Residents and offices along J. Rosales Avenue in Barangay Doongan are reminded to place properly segregated waste at designated route stops before 6:00 AM.',
   'a1000000-0000-0000-0000-000000000003', true)
ON CONFLICT DO NOTHING;

-- ============================================================
-- SAMPLE INTEGRATION LOGS (for demo purposes)
-- ============================================================
INSERT INTO integration_logs (service, action, request_payload, response_payload, status) VALUES
  ('semaphore', 'send_sms',
   '{"to": "09171234567", "message": "BasuraTrack: Tomorrow, Monday 6:00 AM, collection for biodegradable in Barangay Libertad."}'::jsonb,
   '{"message_id": "sem_123456", "status": "sent"}'::jsonb,
   'success'),
  ('nominatim', 'geocode',
   '{"address": "J.C. Aquino Avenue, Butuan City"}'::jsonb,
   '{"lat": 8.9512, "lng": 125.5350, "display_name": "J.C. Aquino Avenue, Butuan City, Agusan del Norte"}'::jsonb,
   'success'),
  ('openweather', 'forecast',
   '{"lat": 8.9475, "lng": 125.5406}'::jsonb,
   '{"temp": 28, "description": "light rain", "rain_probability": 0.7}'::jsonb,
   'success'),
  ('semaphore', 'send_sms',
   '{"to": "09181234567", "message": "BasuraTrack: Your missed pickup report has been resolved."}'::jsonb,
   '{"error": "insufficient_credits"}'::jsonb,
   'error')
ON CONFLICT DO NOTHING;
