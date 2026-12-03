-- ============================================================
-- BasuraTrack — Default Editable Residents per Butuan City Barangay
-- Run this in Supabase Dashboard -> SQL Editor -> Run
-- Creates 2 default residents per barangay (16 total) across all 8 barangays.
-- All residents appear in the Residents page and are fully editable in the UI.
-- ============================================================

BEGIN;

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

DO $$
DECLARE
  r RECORD;
  v_purok_id UUID;
  v_pw TEXT := extensions.crypt('Resident123!', extensions.gen_salt('bf'));
BEGIN
  FOR r IN
    SELECT * FROM (VALUES
      -- Barangay Libertad (2 residents)
      ('e1000000-0000-0000-0000-000000000001'::uuid, 'maria.libertad@basuratrack.test', 'Maria Elena Santos', '09171000001', 'Purok 2, Brgy. Libertad, Butuan City', 'Barangay Libertad', 8.9448, 125.5024),
      ('e1000000-0000-0000-0000-000000000002'::uuid, 'carlo.libertad@basuratrack.test', 'Carlo Mendoza', '09171000002', 'Near Balangay Shrine, Brgy. Libertad, Butuan City', 'Barangay Libertad', 8.9453, 125.5010),

      -- Barangay Ampayon (2 residents)
      ('e1000000-0000-0000-0000-000000000003'::uuid, 'ana.ampayon@basuratrack.test', 'Ana Liza Reyes', '09171000003', 'Purok 1, Brgy. Ampayon, Butuan City', 'Barangay Ampayon', 8.9608, 125.6012),
      ('e1000000-0000-0000-0000-000000000004'::uuid, 'mark.ampayon@basuratrack.test', 'Mark Anthony Villanueva', '09171000004', 'CSU Village, Brgy. Ampayon, Butuan City', 'Barangay Ampayon', 8.9565, 125.5985),

      -- Barangay Doongan (2 residents)
      ('e1000000-0000-0000-0000-000000000005'::uuid, 'grace.doongan@basuratrack.test', 'Grace Ann Navarro', '09171000005', 'J. Rosales Ave, Brgy. Doongan, Butuan City', 'Barangay Doongan', 8.9550, 125.5270),
      ('e1000000-0000-0000-0000-000000000006'::uuid, 'paolo.doongan@basuratrack.test', 'Paolo Miguel Cruz', '09171000006', 'Purok 5, Brgy. Doongan, Butuan City', 'Barangay Doongan', 8.9598, 125.5225),

      -- Barangay Tandang Sora (2 residents inside real Brgy. Tandang Sora)
      ('e1000000-0000-0000-0000-000000000007'::uuid, 'elena.tandangsora@basuratrack.test', 'Elena Mae Bautista', '09171000007', 'West Lopez Jaena St, Brgy. Tandang Sora, Butuan City', 'Barangay Tandang Sora', 8.9486, 125.5320),
      ('e1000000-0000-0000-0000-000000000008'::uuid, 'joseph.tandangsora@basuratrack.test', 'Joseph Allan Ramos', '09171000008', 'West Villanueva St, Brgy. Tandang Sora, Butuan City', 'Barangay Tandang Sora', 8.9502, 125.5348),

      -- Barangay Villa Kananga (2 residents)
      ('e1000000-0000-0000-0000-000000000009'::uuid, 'joyce.villakananga@basuratrack.test', 'Joyce Marie Aquino', '09171000009', 'Purok 3, Brgy. Villa Kananga, Butuan City', 'Barangay Villa Kananga', 8.9302, 125.5382),
      ('e1000000-0000-0000-0000-000000000010'::uuid, 'daniel.villakananga@basuratrack.test', 'Daniel Jay Flores', '09171000010', 'Montilla Blvd South, Brgy. Villa Kananga, Butuan City', 'Barangay Villa Kananga', 8.9288, 125.5372),

      -- Barangay San Vicente (2 residents)
      ('e1000000-0000-0000-0000-000000000011'::uuid, 'rose.sanvicente@basuratrack.test', 'Rosemarie Castillo', '09171000011', 'Purok 4, Brgy. San Vicente, Butuan City', 'Barangay San Vicente', 8.9058, 125.5545),
      ('e1000000-0000-0000-0000-000000000012'::uuid, 'kevin.sanvicente@basuratrack.test', 'Kevin Paul Mercado', '09171000012', 'Main Road, Brgy. San Vicente, Butuan City', 'Barangay San Vicente', 8.9048, 125.5556),

      -- Barangay Baan KM 3 (2 residents)
      ('e1000000-0000-0000-0000-000000000013'::uuid, 'jenny.baankm3@basuratrack.test', 'Jennylyn Torres', '09171000013', 'National Highway, Brgy. Baan KM 3, Butuan City', 'Barangay Baan KM 3', 8.9495, 125.5789),
      ('e1000000-0000-0000-0000-000000000014'::uuid, 'ryan.baankm3@basuratrack.test', 'Ryan Christian Lim', '09171000014', 'Purok 2, Brgy. Baan KM 3, Butuan City', 'Barangay Baan KM 3', 8.9504, 125.5772),

      -- Barangay Ambago (2 residents)
      ('e1000000-0000-0000-0000-000000000015'::uuid, 'claire.ambago@basuratrack.test', 'Claire Anne Morales', '09171000015', 'Purok 1, Brgy. Ambago, Butuan City', 'Barangay Ambago', 8.9610, 125.5074),
      ('e1000000-0000-0000-0000-000000000016'::uuid, 'patrick.ambago@basuratrack.test', 'Patrick John Garcia', '09171000016', 'Coastal Road, Brgy. Ambago, Butuan City', 'Barangay Ambago', 8.9624, 125.5060)
    ) AS t(id, email, full_name, phone, address, barangay_name, lat, lng)
  LOOP
    SELECT id INTO v_purok_id FROM public.puroks WHERE name = r.barangay_name LIMIT 1;

    -- Create auth user if not already present (triggers handle_new_user)
    IF NOT EXISTS (SELECT 1 FROM auth.users WHERE id = r.id OR email = r.email) THEN
      INSERT INTO auth.users (
        instance_id, id, aud, role, email, encrypted_password,
        email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
        created_at, updated_at, confirmation_token, email_change,
        email_change_token_new, recovery_token
      ) VALUES (
        '00000000-0000-0000-0000-000000000000',
        r.id,
        'authenticated',
        'authenticated',
        r.email,
        v_pw,
        NOW(),
        '{"provider":"email","providers":["email"]}'::jsonb,
        jsonb_build_object('full_name', r.full_name, 'role', 'resident'),
        NOW(),
        NOW(),
        '', '', '', ''
      );
    END IF;

    -- Update profile with editable resident details and barangay assignment
    UPDATE public.profiles
    SET full_name = r.full_name,
        role = 'resident',
        phone = r.phone,
        address = r.address,
        purok_id = COALESCE(v_purok_id, purok_id),
        lat = r.lat,
        lng = r.lng
    WHERE id = r.id OR id = (SELECT id FROM auth.users WHERE email = r.email LIMIT 1);
  END LOOP;
END;
$$;

COMMIT;
