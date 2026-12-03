-- ============================================================
-- BasuraTrack — Updated All-in-One Database Script
-- Run this in Supabase Dashboard -> SQL Editor -> Run
--
-- Applies:
--   1. admin_create_resident() RPC for "+ Add Resident"
--   2. Cleaner Doongan route stop order (so OSRM road line flows cleanly)
--   3. Uniform daily schedules (1 waste type per day, 4 routes per day)
--   4. Fresh collection logs for the past 6 days + today (PHT)
--   5. Updated announcements matching the uniform Butuan schedule
-- ============================================================

BEGIN;

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

-- 0. Upgrade handle_new_user() so self-registered residents save full name, phone, address, barangay & map pin permanently
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, role, phone, address, purok_id, lat, lng)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', ''),
    COALESCE(NEW.raw_user_meta_data->>'role', 'resident'),
    NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'phone', '')), ''),
    NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'address', '')), ''),
    CASE
      WHEN NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'purok_id', '')), '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
      THEN (NEW.raw_user_meta_data->>'purok_id')::uuid
      ELSE NULL
    END,
    CASE
      WHEN NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'lat', '')), '') ~ '^-?[0-9]+(\.[0-9]+)?$'
      THEN (NEW.raw_user_meta_data->>'lat')::double precision
      ELSE NULL
    END,
    CASE
      WHEN NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'lng', '')), '') ~ '^-?[0-9]+(\.[0-9]+)?$'
      THEN (NEW.raw_user_meta_data->>'lng')::double precision
      ELSE NULL
    END
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Assign unassigned residents to Barangay Libertad and move old downtown placeholder pins into real Libertad
UPDATE public.profiles
SET purok_id = COALESCE(purok_id, (SELECT id FROM public.puroks WHERE name = 'Barangay Libertad' LIMIT 1)),
    address = COALESCE(NULLIF(address, ''), 'Near Balangay Shrine, Brgy. Libertad, Butuan City'),
    lat = CASE
      WHEN lat IS NULL OR lng > 125.525 THEN 8.9448
      ELSE lat
    END,
    lng = CASE
      WHEN lng IS NULL OR lng > 125.525 THEN 125.5024
      ELSE lng
    END
WHERE role = 'resident'
  AND (
    purok_id IS NULL
    OR (purok_id = (SELECT id FROM public.puroks WHERE name = 'Barangay Libertad' LIMIT 1) AND (lat IS NULL OR lng IS NULL OR lng > 125.525))
  );

-- 1. Ensure admin_create_resident RPC exists
CREATE OR REPLACE FUNCTION public.admin_create_resident(
  p_full_name TEXT,
  p_email TEXT DEFAULT NULL,
  p_phone TEXT DEFAULT NULL,
  p_address TEXT DEFAULT NULL,
  p_purok_id UUID DEFAULT NULL,
  p_lat DOUBLE PRECISION DEFAULT NULL,
  p_lng DOUBLE PRECISION DEFAULT NULL
)
RETURNS public.profiles AS $$
DECLARE
  v_user_id UUID := uuid_generate_v4();
  v_email TEXT;
  v_profile public.profiles;
BEGIN
  IF public.current_user_role() <> 'admin' THEN
    RAISE EXCEPTION 'Only admins can add residents';
  END IF;

  v_email := COALESCE(
    NULLIF(TRIM(p_email), ''),
    'resident_' || REPLACE(v_user_id::text, '-', '') || '@basuratrack.test'
  );

  IF EXISTS (SELECT 1 FROM auth.users WHERE email = LOWER(v_email)) THEN
    RAISE EXCEPTION 'A user with email % already exists', v_email;
  END IF;

  INSERT INTO auth.users (
    instance_id, id, aud, role, email, encrypted_password,
    email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at, confirmation_token, email_change,
    email_change_token_new, recovery_token
  ) VALUES (
    '00000000-0000-0000-0000-000000000000',
    v_user_id,
    'authenticated',
    'authenticated',
    LOWER(v_email),
    extensions.crypt('Resident123!', extensions.gen_salt('bf')),
    NOW(),
    '{"provider":"email","providers":["email"]}'::jsonb,
    jsonb_build_object('full_name', TRIM(p_full_name), 'role', 'resident'),
    NOW(),
    NOW(),
    '', '', '', ''
  );

  UPDATE public.profiles
  SET full_name = TRIM(p_full_name),
      role = 'resident',
      phone = NULLIF(TRIM(COALESCE(p_phone, '')), ''),
      address = NULLIF(TRIM(COALESCE(p_address, '')), ''),
      purok_id = p_purok_id,
      lat = p_lat,
      lng = p_lng
  WHERE id = v_user_id
  RETURNING * INTO v_profile;

  RETURN v_profile;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, auth, extensions;

GRANT EXECUTE ON FUNCTION public.admin_create_resident(TEXT, TEXT, TEXT, TEXT, UUID, DOUBLE PRECISION, DOUBLE PRECISION) TO authenticated;

-- Fix Barangay Tandang Sora center & residents so pins are inside real Brgy. Tandang Sora (not Urduja/Guingona Park)
UPDATE public.puroks
SET description = 'Poblacion Brgy. 12 along T. Calo St, Villanueva St, and Lopez Jaena St',
    center_lat = 8.9481,
    center_lng = 125.5341
WHERE name = 'Barangay Tandang Sora';

UPDATE public.profiles
SET address = CASE
      WHEN full_name ILIKE '%Elena%' THEN 'West Lopez Jaena St, Brgy. Tandang Sora, Butuan City'
      ELSE 'West Villanueva St, Brgy. Tandang Sora, Butuan City'
    END,
    lat = CASE WHEN full_name ILIKE '%Elena%' THEN 8.9486 ELSE 8.9502 END,
    lng = CASE WHEN full_name ILIKE '%Elena%' THEN 125.5320 ELSE 125.5348 END
WHERE role = 'resident'
  AND purok_id = (SELECT id FROM public.puroks WHERE name = 'Barangay Tandang Sora' LIMIT 1)
  AND (lat IS NULL OR lng IS NULL OR lng > 125.538);

-- 2. Replace route_stops across ALL 8 barangay routes with wider 6-stop loops inside each real Butuan City barangay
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
  -- Libertad Collection Route (6 stops across Brgy. Libertad)
  ('Libertad Collection Route', 1, 'Balangay Shrine / West Libertad', 8.9468, 125.4985),
  ('Libertad Collection Route', 2, 'Libertad Barangay Hall', 8.9442, 125.5019),
  ('Libertad Collection Route', 3, 'Libertad Public Market', 8.9435, 125.5065),
  ('Libertad Collection Route', 4, 'Libertad - Capitol Drive', 8.9412, 125.5095),
  ('Libertad Collection Route', 5, 'J.C. Aquino Ave (Libertad East)', 8.9428, 125.5145),
  ('Libertad Collection Route', 6, 'Robinsons Place Butuan Frontage', 8.9432, 125.5185),

  -- Ampayon Collection Route (6 stops across Brgy. Ampayon)
  ('Ampayon Collection Route', 1, 'Caraga State University (CSU) Gate', 8.9557, 125.5978),
  ('Ampayon Collection Route', 2, 'CSU Village / Ampayon West', 8.9582, 125.5955),
  ('Ampayon Collection Route', 3, 'Ampayon Public Market', 8.9604, 125.5998),
  ('Ampayon Collection Route', 4, 'Ampayon Barangay Hall', 8.9613, 125.6025),
  ('Ampayon Collection Route', 5, 'Ampayon East Highway', 8.9625, 125.6065),
  ('Ampayon Collection Route', 6, 'Ampayon North Residential', 8.9645, 125.6015),

  -- Doongan Collection Route (6 stops across Brgy. Doongan)
  ('Doongan Collection Route', 1, 'Doongan West (Salvador Calo St)', 8.9612, 125.5178),
  ('Doongan Collection Route', 2, 'Doongan Residential Zone', 8.9605, 125.5210),
  ('Doongan Collection Route', 3, 'Doongan Barangay Hall', 8.9593, 125.5237),
  ('Doongan Collection Route', 4, 'Doongan Road South', 8.9562, 125.5238),
  ('Doongan Collection Route', 5, 'Butuan City Hall (J. Rosales Ave)', 8.9537, 125.5278),
  ('Doongan Collection Route', 6, 'Doongan Parish Church (J. Rosales Ave)', 8.9555, 125.5275),

  -- Tandang Sora Collection Route (6 stops inside actual Brgy. Tandang Sora)
  ('Tandang Sora Collection Route', 1, 'T. Calo St West (Brgy. Tandang Sora)', 8.9516, 125.5305),
  ('Tandang Sora Collection Route', 2, 'T. Calo St - Montilla Blvd Corner', 8.9515, 125.5365),
  ('Tandang Sora Collection Route', 3, 'West Villanueva St East', 8.9498, 125.5365),
  ('Tandang Sora Collection Route', 4, 'J.C. Aquino Ave - Montilla Blvd', 8.9464, 125.5365),
  ('Tandang Sora Collection Route', 5, 'Jose B. Azote St / J.C. Aquino West', 8.9464, 125.5302),
  ('Tandang Sora Collection Route', 6, 'West Lopez Jaena St (Tandang Sora Center)', 8.9485, 125.5322),

  -- Villa Kananga Collection Route (6 stops across Brgy. Villa Kananga)
  ('Villa Kananga Collection Route', 1, 'Villa Kananga North (Montalban St)', 8.9355, 125.5320),
  ('Villa Kananga Collection Route', 2, 'Villa Kananga West Residential', 8.9330, 125.5305),
  ('Villa Kananga Collection Route', 3, 'Villa Kananga Barangay Hall', 8.9298, 125.5365),
  ('Villa Kananga Collection Route', 4, 'Villa Kananga Interior Road', 8.9275, 125.5345),
  ('Villa Kananga Collection Route', 5, 'Villa Kananga South Highway', 8.9248, 125.5382),
  ('Villa Kananga Collection Route', 6, 'Montilla Blvd South (Villa Kananga East)', 8.9315, 125.5398),

  -- San Vicente Collection Route (6 stops across Brgy. San Vicente)
  ('San Vicente Collection Route', 1, 'San Vicente North Entrance', 8.9118, 125.5528),
  ('San Vicente Collection Route', 2, 'San Vicente West Residential', 8.9088, 125.5502),
  ('San Vicente Collection Route', 3, 'San Vicente Barangay Hall', 8.9058, 125.5545),
  ('San Vicente Collection Route', 4, 'San Vicente Covered Court', 8.9045, 125.5525),
  ('San Vicente Collection Route', 5, 'San Vicente South Road', 8.9018, 125.5558),
  ('San Vicente Collection Route', 6, 'San Vicente East Chapel', 8.9065, 125.5582),

  -- Baan KM 3 Collection Route (6 stops across Brgy. Baan KM 3)
  ('Baan KM 3 Collection Route', 1, 'Baan KM 3 West Junction', 8.9472, 125.5689),
  ('Baan KM 3 Collection Route', 2, 'Baan Viaduct East Approach', 8.9485, 125.5735),
  ('Baan KM 3 Collection Route', 3, 'Baan KM 3 Barangay Hall', 8.9492, 125.5783),
  ('Baan KM 3 Collection Route', 4, 'Baan Commercial Strip', 8.9498, 125.5825),
  ('Baan KM 3 Collection Route', 5, 'Baan North Residential', 8.9522, 125.5795),
  ('Baan KM 3 Collection Route', 6, 'Baan Interior Block', 8.9515, 125.5750),

  -- Ambago Collection Route (6 stops across Brgy. Ambago)
  ('Ambago Collection Route', 1, 'Ambago South Junction', 8.9572, 125.5095),
  ('Ambago Collection Route', 2, 'Ambago Residential East', 8.9595, 125.5112),
  ('Ambago Collection Route', 3, 'Ambago Barangay Hall', 8.9607, 125.5069),
  ('Ambago Collection Route', 4, 'Ambago Elementary School', 8.9618, 125.5082),
  ('Ambago Collection Route', 5, 'Ambago Coastal Road North', 8.9642, 125.5050),
  ('Ambago Collection Route', 6, 'Ambago West Purok Area', 8.9610, 125.5025)
) AS s(route_name, stop_order, label, lat, lng)
  ON r.name = s.route_name;

-- 3. Replace schedules with uniform 1-waste-type-per-day schedule (4 routes per day)
--    Mon: Biodegradable | Tue: Non-Biodegradable | Wed: Recyclable | Thu: Residual
--    Fri: Biodegradable | Sat: Non-Biodegradable | Sun: Recyclable
DELETE FROM schedules;

INSERT INTO schedules (route_id, day_of_week, start_time, end_time, waste_type, active)
SELECT r.id, s.day_of_week, s.start_time, s.end_time, s.waste_type, true
FROM (VALUES
  -- Monday (1): Biodegradable ONLY
  ('Libertad Collection Route',      1, '06:00'::time, '09:00'::time, 'biodegradable'),
  ('Ampayon Collection Route',       1, '06:00'::time, '09:00'::time, 'biodegradable'),
  ('Doongan Collection Route',       1, '07:00'::time, '10:00'::time, 'biodegradable'),
  ('Tandang Sora Collection Route',  1, '07:00'::time, '10:00'::time, 'biodegradable'),

  -- Tuesday (2): Non-Biodegradable ONLY
  ('Libertad Collection Route',      2, '06:00'::time, '09:00'::time, 'non_biodegradable'),
  ('Ampayon Collection Route',       2, '06:00'::time, '09:00'::time, 'non_biodegradable'),
  ('Doongan Collection Route',       2, '07:00'::time, '10:00'::time, 'non_biodegradable'),
  ('Tandang Sora Collection Route',  2, '07:00'::time, '10:00'::time, 'non_biodegradable'),

  -- Wednesday (3): Recyclable ONLY
  ('Libertad Collection Route',      3, '06:00'::time, '09:00'::time, 'recyclable'),
  ('Ampayon Collection Route',       3, '06:00'::time, '09:00'::time, 'recyclable'),
  ('Doongan Collection Route',       3, '07:00'::time, '10:00'::time, 'recyclable'),
  ('Tandang Sora Collection Route',  3, '07:00'::time, '10:00'::time, 'recyclable'),

  -- Thursday (4): Residual ONLY
  ('Libertad Collection Route',      4, '06:00'::time, '09:00'::time, 'residual'),
  ('Ampayon Collection Route',       4, '06:00'::time, '09:00'::time, 'residual'),
  ('Doongan Collection Route',       4, '07:00'::time, '10:00'::time, 'residual'),
  ('Tandang Sora Collection Route',  4, '07:00'::time, '10:00'::time, 'residual'),

  -- Friday (5): Biodegradable ONLY
  ('Villa Kananga Collection Route', 5, '06:00'::time, '09:00'::time, 'biodegradable'),
  ('San Vicente Collection Route',   5, '06:00'::time, '09:00'::time, 'biodegradable'),
  ('Baan KM 3 Collection Route',     5, '07:00'::time, '10:00'::time, 'biodegradable'),
  ('Ambago Collection Route',        5, '07:00'::time, '10:00'::time, 'biodegradable'),

  -- Saturday (6): Non-Biodegradable ONLY
  ('Villa Kananga Collection Route', 6, '06:00'::time, '09:00'::time, 'non_biodegradable'),
  ('San Vicente Collection Route',   6, '06:00'::time, '09:00'::time, 'non_biodegradable'),
  ('Baan KM 3 Collection Route',     6, '07:00'::time, '10:00'::time, 'non_biodegradable'),
  ('Ambago Collection Route',        6, '07:00'::time, '10:00'::time, 'non_biodegradable'),

  -- Sunday (0): Recyclable ONLY
  ('Villa Kananga Collection Route', 0, '06:00'::time, '09:00'::time, 'recyclable'),
  ('San Vicente Collection Route',   0, '06:00'::time, '09:00'::time, 'recyclable'),
  ('Baan KM 3 Collection Route',     0, '07:00'::time, '10:00'::time, 'recyclable'),
  ('Ambago Collection Route',        0, '07:00'::time, '10:00'::time, 'recyclable')
) AS s(route_name, day_of_week, start_time, end_time, waste_type)
JOIN routes r ON r.name = s.route_name;

-- 4. Seed fresh collection logs for the past 6 days + today (PHT)
DO $$
DECLARE
  d INT;
  v_today DATE := (NOW() AT TIME ZONE 'Asia/Manila')::date;
  v_date DATE;
  v_logger_id UUID;
  sc RECORD;
BEGIN
  SELECT id INTO v_logger_id
  FROM public.profiles
  WHERE role IN ('collector', 'admin')
  ORDER BY (role = 'collector') DESC, created_at ASC
  LIMIT 1;

  FOR d IN 1..6 LOOP
    v_date := v_today - d;
    FOR sc IN
      SELECT id, ROW_NUMBER() OVER (ORDER BY start_time, id) AS rn
      FROM schedules
      WHERE day_of_week = EXTRACT(DOW FROM v_date)::int
        AND active = true
    LOOP
      INSERT INTO collection_logs (schedule_id, collection_date, status, notes, logged_by)
      VALUES (
        sc.id,
        v_date,
        CASE
          WHEN (sc.rn + d) % 7 = 0 THEN 'skipped'
          WHEN (sc.rn + d) % 5 = 0 THEN 'delayed'
          ELSE 'completed'
        END,
        CASE
          WHEN (sc.rn + d) % 7 = 0 THEN 'Heavy rain, side street inaccessible'
          WHEN (sc.rn + d) % 5 = 0 THEN 'Minor traffic delay along main road'
          ELSE 'Completed on schedule'
        END,
        v_logger_id
      )
      ON CONFLICT (schedule_id, collection_date) DO NOTHING;
    END LOOP;
  END LOOP;

  -- Mark first 2 of today's scheduled routes as completed (leaving others Pending for live demo)
  FOR sc IN
    SELECT id, ROW_NUMBER() OVER (ORDER BY start_time, id) AS rn
    FROM schedules
    WHERE day_of_week = EXTRACT(DOW FROM v_today)::int
      AND active = true
  LOOP
    IF sc.rn <= 2 THEN
      INSERT INTO collection_logs (schedule_id, collection_date, status, notes, logged_by)
      VALUES (sc.id, v_today, 'completed', 'Morning collection completed', v_logger_id)
      ON CONFLICT (schedule_id, collection_date) DO NOTHING;
    END IF;
  END LOOP;
END;
$$;

-- 5. Update announcements to match the uniform Butuan City schedule & current operations
DELETE FROM announcements;

INSERT INTO announcements (title, body, purok_id, sms_sent, created_by)
VALUES
  (
    'Uniform Weekly Waste Collection Schedule',
    'Please follow Butuan City''s uniform daily waste schedule: MONDAY & FRIDAY — Biodegradable (Green), TUESDAY & SATURDAY — Non-Biodegradable (Orange), WEDNESDAY & SUNDAY — Recyclable (Blue), THURSDAY — Residual Waste (Red). Please set bins out before 6:00 AM.',
    NULL,
    true,
    (SELECT id FROM profiles WHERE role = 'admin' LIMIT 1)
  ),
  (
    'Weather Advisory: Light Rain Forecast',
    'Due to forecasted rainfall across Butuan City, collection trucks may experience minor delays on low-lying streets. Please tie garbage bags securely and keep bins covered.',
    NULL,
    false,
    (SELECT id FROM profiles WHERE role = 'admin' LIMIT 1)
  ),
  (
    'Barangay Libertad Special Bulky Waste Pickup',
    'There will be a special bulky waste collection in Barangay Libertad near Balangay Shrine and Libertad Public Market this Saturday from 7:00 AM to 11:00 AM.',
    (SELECT id FROM puroks WHERE name = 'Barangay Libertad' LIMIT 1),
    false,
    (SELECT id FROM profiles WHERE role = 'admin' LIMIT 1)
  ),
  (
    'Doongan & City Hall Segregation Reminder',
    'Residents and offices along J. Rosales Avenue in Barangay Doongan are reminded to place properly segregated waste at designated route stops before 6:00 AM.',
    (SELECT id FROM puroks WHERE name = 'Barangay Doongan' LIMIT 1),
    true,
    (SELECT id FROM profiles WHERE role = 'admin' LIMIT 1)
  );

COMMIT;
