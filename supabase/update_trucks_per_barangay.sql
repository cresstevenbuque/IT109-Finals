-- ============================================================
-- BasuraTrack — 1 Dedicated Truck per Butuan City Barangay
-- Run this in Supabase Dashboard -> SQL Editor -> Run
-- Safe to run on an existing database.
-- ============================================================

BEGIN;

-- 1. Add active trucks so every barangay has its own dedicated truck (+1 backup)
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
ON CONFLICT (plate_no) DO NOTHING;

-- 2. Assign 1 dedicated truck to each barangay route
UPDATE routes SET truck_id = (SELECT id FROM trucks WHERE plate_no = 'AGN-1234' LIMIT 1)
WHERE name = 'Libertad Collection Route';

UPDATE routes SET truck_id = (SELECT id FROM trucks WHERE plate_no = 'AGN-5678' LIMIT 1)
WHERE name = 'Ampayon Collection Route';

UPDATE routes SET truck_id = (SELECT id FROM trucks WHERE plate_no = 'AGN-2403' LIMIT 1)
WHERE name = 'Doongan Collection Route';

UPDATE routes SET truck_id = (SELECT id FROM trucks WHERE plate_no = 'AGN-2404' LIMIT 1)
WHERE name = 'Tandang Sora Collection Route';

UPDATE routes SET truck_id = (SELECT id FROM trucks WHERE plate_no = 'AGN-2405' LIMIT 1)
WHERE name = 'Villa Kananga Collection Route';

UPDATE routes SET truck_id = (SELECT id FROM trucks WHERE plate_no = 'AGN-2406' LIMIT 1)
WHERE name = 'San Vicente Collection Route';

UPDATE routes SET truck_id = (SELECT id FROM trucks WHERE plate_no = 'AGN-2407' LIMIT 1)
WHERE name = 'Baan KM 3 Collection Route';

UPDATE routes SET truck_id = (SELECT id FROM trucks WHERE plate_no = 'AGN-2408' LIMIT 1)
WHERE name = 'Ambago Collection Route';

COMMIT;
