-- ============================================================
-- BasuraTrack — Balanced Everyday (7-Day) Collection Schedule
-- Spreads all 32 barangay schedules evenly across Mon-Sun (4-5 per day)
-- so no day is empty and no day has a long list.
-- Preserves existing collection_logs.
-- Run in Supabase Dashboard -> SQL Editor -> Run
-- ============================================================

BEGIN;

DO $$
DECLARE
  item RECORD;
  v_route_id UUID;
BEGIN
  FOR item IN
    SELECT * FROM (VALUES
      -- Monday (1) — 5 schedules
      ('Libertad Collection Route',     'biodegradable',     1, '06:00'::time, '09:00'::time),
      ('Ampayon Collection Route',      'biodegradable',     1, '06:00'::time, '09:00'::time),
      ('Doongan Collection Route',      'biodegradable',     1, '07:00'::time, '10:00'::time),
      ('Tandang Sora Collection Route', 'biodegradable',     1, '07:00'::time, '10:00'::time),
      ('Villa Kananga Collection Route','recyclable',        1, '08:00'::time, '11:00'::time),

      -- Tuesday (2) — 5 schedules
      ('Villa Kananga Collection Route','biodegradable',     2, '06:00'::time, '09:00'::time),
      ('San Vicente Collection Route',  'biodegradable',     2, '06:00'::time, '09:00'::time),
      ('Baan KM 3 Collection Route',    'biodegradable',     2, '07:00'::time, '10:00'::time),
      ('Ambago Collection Route',       'biodegradable',     2, '07:00'::time, '10:00'::time),
      ('Libertad Collection Route',     'non_biodegradable', 2, '08:00'::time, '11:00'::time),

      -- Wednesday (3) — 5 schedules
      ('Ampayon Collection Route',      'non_biodegradable', 3, '06:00'::time, '09:00'::time),
      ('Doongan Collection Route',      'non_biodegradable', 3, '06:00'::time, '09:00'::time),
      ('Tandang Sora Collection Route', 'non_biodegradable', 3, '07:00'::time, '10:00'::time),
      ('San Vicente Collection Route',  'recyclable',        3, '08:00'::time, '11:00'::time),
      ('Baan KM 3 Collection Route',    'recyclable',        3, '08:00'::time, '11:00'::time),

      -- Thursday (4) — 5 schedules
      ('Villa Kananga Collection Route','non_biodegradable', 4, '06:00'::time, '09:00'::time),
      ('San Vicente Collection Route',  'non_biodegradable', 4, '06:00'::time, '09:00'::time),
      ('Baan KM 3 Collection Route',    'non_biodegradable', 4, '07:00'::time, '10:00'::time),
      ('Ambago Collection Route',       'non_biodegradable', 4, '07:00'::time, '10:00'::time),
      ('Libertad Collection Route',     'recyclable',        4, '08:00'::time, '11:00'::time),

      -- Friday (5) — 4 schedules
      ('Ampayon Collection Route',      'recyclable',        5, '06:00'::time, '09:00'::time),
      ('Doongan Collection Route',      'recyclable',        5, '06:00'::time, '09:00'::time),
      ('Tandang Sora Collection Route', 'recyclable',        5, '07:00'::time, '10:00'::time),
      ('Ambago Collection Route',       'recyclable',        5, '07:00'::time, '10:00'::time),

      -- Saturday (6) — 4 schedules
      ('Libertad Collection Route',     'residual',          6, '06:00'::time, '09:00'::time),
      ('Ampayon Collection Route',      'residual',          6, '06:00'::time, '09:00'::time),
      ('Doongan Collection Route',      'residual',          6, '07:00'::time, '10:00'::time),
      ('Tandang Sora Collection Route', 'residual',          6, '07:00'::time, '10:00'::time),

      -- Sunday (0) — 4 schedules
      ('Villa Kananga Collection Route','residual',          0, '06:00'::time, '09:00'::time),
      ('San Vicente Collection Route',  'residual',          0, '06:00'::time, '09:00'::time),
      ('Baan KM 3 Collection Route',    'residual',          0, '07:00'::time, '10:00'::time),
      ('Ambago Collection Route',       'residual',          0, '07:00'::time, '10:00'::time)
    ) AS t(route_name, waste_type, day_of_week, start_time, end_time)
  LOOP
    SELECT id INTO v_route_id FROM routes WHERE name = item.route_name LIMIT 1;

    IF v_route_id IS NOT NULL THEN
      UPDATE schedules
      SET day_of_week = item.day_of_week,
          start_time = item.start_time,
          end_time = item.end_time,
          active = true
      WHERE route_id = v_route_id
        AND waste_type = item.waste_type;

      IF NOT FOUND THEN
        INSERT INTO schedules (route_id, day_of_week, start_time, end_time, waste_type, active)
        VALUES (v_route_id, item.day_of_week, item.start_time, item.end_time, item.waste_type, true);
      END IF;
    END IF;
  END LOOP;
END;
$$;

COMMIT;
