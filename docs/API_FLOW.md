# BasuraTrack — API Flow Documentation

> Accurate, presentation-ready guide to every API and integration in BasuraTrack.
> Matches the actual source code in `src/` and `supabase/` for your **IT 109** presentation.

---

## Quick Reality Check (What Was Fixed)

- **OpenWeather** is called directly from the frontend service (`src/services/weatherService.js`), **not** via an Edge Function.
- **Nominatim Geocoding** is used in **both** the Resident form (`ResidentFormDialog.vue`) and the Barangay form (`PurokFormDialog.vue`).
- **OSRM Road Routing** (`fetchRoadPath` in `src/services/routeService.js`) was added so route lines snap to real Butuan City roads instead of straight lines.
- **Vue Components call Service files directly** (`Component → Service → Supabase/API`); Pinia is used specifically for Auth state (`src/stores/auth.js`).
- **Integration Logs (`/integrations`)** displays stored audit records from the `integration_logs` table (seeded sample logs + server-side Edge Function logs).
- **Semaphore SMS, Resend Email, and Cron Reminders** live in `supabase/functions/` as optional server-side extensions (not required for the 2-integration demo).

---

## Table of Contents

1. [Overall System Architecture Flowchart](#1-overall-system-architecture-flowchart)
2. [OpenWeather API (Primary Integration #1)](#2-openweather-api-primary-integration-1)
3. [Nominatim Geocoding API (Primary Integration #2)](#3-nominatim-geocoding-api-primary-integration-2)
4. [Map Display & Road Routing — Leaflet + OpenStreetMap + OSRM](#4-map-display--road-routing--leaflet--openstreetmap--osrm)
5. [Supabase Auth & Role-Based Access](#5-supabase-auth--role-based-access)
6. [Supabase Database CRUD, RPC & Dashboard Sync](#6-supabase-database-crud-rpc--dashboard-sync)
7. [Photo Upload — Supabase Storage](#7-photo-upload--supabase-storage)
8. [Integration Logs — Audit Viewer](#8-integration-logs--audit-viewer)
9. [Optional Server-Side Edge Functions (SMS, Email, Cron)](#9-optional-server-side-edge-functions-sms-email-cron)

---

## 1. Overall System Architecture Flowchart

*(Paste this into `mermaid.ai` to show how the whole system works during your presentation.)*

```mermaid
flowchart TB
    subgraph Users["1. Users (Role-Based Access)"]
        A["Admin (Barangay Official)"]
        C["Collector (Truck Driver)"]
        R["Resident"]
    end

    subgraph Frontend["2. Vue 3 + Vuetify Frontend (src/views/)"]
        DASH["DashboardView.vue<br/>(Weather Banner, Stats, Chart, Today's Status)"]
        MGT["Management Views<br/>(Barangays, Trucks, Routes, Schedules, Residents)"]
        OPS["Operations Views<br/>(Today's Routes, Collection Logs, Missed Pickups, Announcements)"]
        MAP["Interactive Leaflet.js Maps"]
    end

    subgraph Services["3. Service Layer (src/services/)"]
        WS["weatherService.js<br/>checkWeather()"]
        GS["geocodingService.js<br/>geocodeAddress() + Cache + 1.1s Rate Limit"]
        RS["routeService.js<br/>fetchRoadPath() + Route CRUD"]
        CL["collectionLogService.js<br/>upsertCollectionLog() + getLocalTodayDate()"]
        SB["supabaseClient.js + Auth Store (Pinia)"]
    end

    subgraph Backend["4. Supabase Backend"]
        AUTH["Supabase Auth (JWT)"]
        DB["PostgreSQL (10 Tables + RLS + admin_create_resident RPC)"]
        ST["Supabase Storage (report-photos)"]
    end

    subgraph External["5. External APIs"]
        OW["OpenWeather API<br/>(24h Forecast / Rain Check)"]
        NOM["Nominatim API<br/>(Address/Barangay to Lat/Lng)"]
        OSM["OpenStreetMap Tiles + OSRM<br/>(Map Display & Road Routing)"]
    end

    A --> DASH
    A --> MGT
    A --> OPS
    C --> OPS
    R --> OPS

    DASH --> WS
    DASH --> CL
    MGT --> GS
    MGT --> RS
    MGT --> MAP
    OPS --> CL
    OPS --> SB

    WS -->|"GET 24h Forecast"| OW
    OW -->|"JSON (temp, pop > 0.5)"| WS
    WS -->|"Rain Warning / Info Banner"| DASH

    GS -->|"GET /search (countrycodes=ph)"| NOM
    NOM -->|"JSON (lat, lng, display_name)"| GS
    GS -->|"Pin Coordinates"| MAP

    RS -->|"GET /route/v1/driving"| OSM
    MAP -->|"GET Map Tiles"| OSM

    RS --> SB
    CL --> SB
    SB --> AUTH
    SB --> DB
    SB --> ST
```

**How to explain this in 15 seconds:**
> *"Users log in as Admin, Collector, or Resident. Every Vue page talks to a dedicated JavaScript file in `src/services/` — never directly to the database. Those services connect to Supabase (for Auth, PostgreSQL with Row Level Security, and photo storage) and to our external REST APIs: OpenWeather for rain warnings, Nominatim for geocoding addresses, and OpenStreetMap/OSRM for interactive road-following maps."*

---

## 2. OpenWeather API (Primary Integration #1)

```mermaid
sequenceDiagram
    participant A as Admin (Browser)
    participant D as DashboardView.vue
    participant W as weatherService.js
    participant OW as OpenWeather API

    A->>D: Open Admin Dashboard (/)
    D->>W: checkWeather()
    W->>W: Read VITE_OPENWEATHER_API_KEY & Butuan coords (8.9475, 125.5406)
    W->>OW: GET /data/2.5/forecast?lat=8.9475&lon=125.5406&appid=KEY&units=metric&cnt=8
    OW-->>W: JSON list of 8 forecast entries (next 24h, 3-hr intervals)
    W->>W: Loop entries: check pop > 0.5 or weather.main includes "rain"
    W-->>D: { rain_expected, rain_probability, current_temp, banner_message, draft_announcement }
    alt rain_expected == true
        D->>A: Show warning banner ("⚠️ Rain expected...")
    else clear weather
        D->>A: Show blue info banner ("🌤️ Current weather in Butuan City...")
    end
```

**How it works (and how to explain it):**
- Runs automatically whenever the Admin opens the Dashboard (`onMounted` in `src/views/Dashboard/DashboardView.vue`).
- Requests 8 forecast intervals (`cnt=8` = 24 hours) for Butuan City (`8.9475, 125.5406`) in metric units (`°C`).
- Checks `pop` (Probability of Precipitation, `0.0` to `1.0`) and weather conditions. If `pop > 0.5` or `"rain"` appears, it flags `rain_expected = true`.
- Wrapped in `try/catch` — if the API key is missing or the weather server is unreachable, the rest of the dashboard still loads normally.

**File:** `src/services/weatherService.js`

---

## 3. Nominatim Geocoding API (Primary Integration #2)

```mermaid
sequenceDiagram
    participant U as Admin
    participant V as ResidentFormDialog.vue / PurokFormDialog.vue
    participant G as geocodingService.js
    participant N as Nominatim API (OpenStreetMap)

    U->>V: Enter address or barangay name
    U->>V: Click "Geocode Address" / "Locate Barangay on Map"
    V->>G: geocodeAddress(query)
    G->>G: Check in-memory Map cache
    alt cache miss
        G->>G: Wait up to 1.1s (respect 1 req/sec rate limit)
        G->>N: GET https://nominatim.openstreetmap.org/search?q=...&format=json&limit=1&countrycodes=ph
        Note over G,N: Header: User-Agent: BasuraTrack/1.0 (barangay-garbage-scheduler)
        N-->>G: [{ lat, lon, display_name }]
        G->>G: Save result in cache
    end
    G-->>V: { lat, lng, display_name }
    V->>V: Move Leaflet marker + update lat/lng inputs
    U->>V: Click Update / Create -> saved to Supabase
```

**How it works (and how to explain it):**
- Used in **two places**:
  1. **Residents (`ResidentFormDialog.vue`):** Converts a resident's street address into GPS coordinates.
  2. **Barangays (`PurokFormDialog.vue`):** Locates a Butuan City barangay on the map when adding or editing a barangay.
- Complies with Nominatim's free usage policy: sends a custom `User-Agent` header, enforces a `1100ms` cooldown between calls, caches repeated queries in memory, and filters to the Philippines (`countrycodes=ph`).
- **Fallback:** If an address isn't found, the admin can simply click anywhere on the map or drag the marker manually.

**File:** `src/services/geocodingService.js`

---

## 4. Map Display & Road Routing — Leaflet + OpenStreetMap + OSRM

```mermaid
sequenceDiagram
    participant V as RouteMapView.vue / ResidentHomeView.vue
    participant R as routeService.js (fetchRoadPath)
    participant OSRM as OSRM Routing API
    participant L as Leaflet.js + OSM Tiles

    V->>L: Render OpenStreetMap tiles (tile.openstreetmap.org)
    V->>L: Place stop markers (numbered tooltips)
    V->>R: fetchRoadPath(stops)
    R->>OSRM: GET /route/v1/driving/lng1,lat1;lng2,lat2...?overview=full&geometries=geojson
    OSRM-->>R: Road geometry coordinates (or fallback to straight lines)
    R-->>V: Array of [lat, lng] road points
    V->>L: Draw colored L.polyline() along real Butuan City roads
```

**Where Leaflet Maps are used in the app:**
- **Barangays (`PurokFormDialog.vue`):** Click/drag map picker for barangay center coordinates.
- **Routes & Stops (`RouteMapView.vue`):** Click map to add stops, drag markers/rows to reorder, draw road-following route lines via OSRM.
- **Residents (`ResidentFormDialog.vue` & `ResidentListView.vue`):** Geocode/drag resident home pins, plus click any **`Pinned`** badge in the Residents table to preview their pin on a map.
- **Missed Pickups (`MissedPickupFormDialog.vue`):** Pin exact missed pickup spot.
- **Resident Home (`ResidentHomeView.vue`):** View personal home pin and road-following barangay collection route.

---

## 5. Supabase Auth & Role-Based Access

```mermaid
sequenceDiagram
    participant U as User (Browser)
    participant A as auth.js (Pinia Store)
    participant R as Vue Router Guard
    participant SB as Supabase Auth + PostgreSQL

    U->>A: Login with email & password
    A->>SB: supabase.auth.signInWithPassword({ email, password })
    SB-->>A: User + JWT Session (stored in localStorage)
    A->>SB: Fetch row from profiles (role, purok_id, lat, lng)
    SB-->>A: Profile data
    R->>A: beforeEach() checks meta.roles vs profile.role
    R->>U: Redirect to / (Admin), /collector (Collector), or /home (Resident)
```

**Key points:**
- `handle_new_user()` PostgreSQL trigger automatically creates a `profiles` row whenever a user is created in `auth.users`.
- Vue Router (`src/router/index.js`) guards pages on the frontend, and **Row Level Security (RLS)** in `supabase/schema.sql` enforces permissions on the database.

---

## 6. Supabase Database CRUD, RPC & Dashboard Sync

### 6.1 Standard CRUD + Admin Resident Creation
```
Vue View (e.g. PurokListView, RouteListView, ScheduleListView)
  → Service File (src/services/*Service.js)
    → Supabase PostgREST / RPC (PostgreSQL + RLS)
```
- When an Admin adds a new resident in `ResidentFormDialog.vue`, `residentService.js` calls the `admin_create_resident` PostgreSQL RPC function (`SECURITY DEFINER`), which verifies `current_user_role() = 'admin'`, creates the `auth.users` account, and populates `profiles` without logging out the admin.

### 6.2 How "Finished Collecting" Syncs Across Collector, Routes, and Dashboard
```mermaid
sequenceDiagram
    participant C as Collector (/collector) OR Admin (/routes)
    participant CL as collectionLogService.js
    participant DB as Supabase (collection_logs)
    participant D as Admin Dashboard (/)

    C->>CL: Mark route Completed / Delayed / Skipped
    CL->>CL: getLocalTodayDate() (YYYY-MM-DD in local PHT)
    CL->>DB: upsertCollectionLog() on (schedule_id, collection_date)
    DB-->>CL: Saved log row
    D->>CL: fetchDashboardStats() & fetchTodayCollectionLogs()
    D->>D: Update "Completed Today" card, "Today's Schedule" Done/Pending badges, & Completion Chart
```
- **Why local date matters:** `getLocalTodayDate()` uses the browser's local date (`YYYY-MM-DD`) instead of UTC `.toISOString()`, preventing date mismatches between midnight and 8:00 AM Philippine Time.
- **Unique key:** `collection_logs` has `UNIQUE (schedule_id, collection_date)`, so `upsertCollectionLog` safely updates today's status without creating duplicate logs.

---

## 7. Photo Upload — Supabase Storage

```mermaid
sequenceDiagram
    participant R as Resident
    participant M as MissedPickupFormDialog.vue
    participant S as storageService.js
    participant ST as Supabase Storage (report-photos)

    R->>M: Select photo evidence file
    M->>S: uploadPhoto(file)
    S->>ST: upload(path, file)
    ST-->>S: Stored file path
    S->>ST: getPublicUrl(path)
    ST-->>S: Public image URL
    S-->>M: Return publicUrl -> saved in missed_pickup_reports.photo_url
```

---

## 8. Integration Logs — Audit Viewer

- **File:** `src/services/integrationLogService.js` → `src/views/Integrations/IntegrationLogView.vue` (`/integrations`)
- Reads records from the `integration_logs` table (filterable by `service` and `status`, with a JSON payload viewer modal).
- **Important note for Q&A:** In the current implementation, `integration_logs` stores sample audit records and server-side Edge Function logs, while the frontend integrations (`OpenWeather`, `Nominatim`, `OSRM`) execute directly in `src/services/` for speed and simplicity.

---

## 9. Optional Server-Side Edge Functions (SMS, Email, Cron)

These Deno Edge Functions exist in `supabase/functions/` as optional extensions and are **not** required for the 2-integration live demo:
- `supabase/functions/send-sms/index.ts` — Sends SMS blasts via **Semaphore API** (or falls back to **Resend** email) and logs to `integration_logs` (requires a paid `SEMAPHORE_API_KEY`).
- `supabase/functions/send-reminders/index.ts` — Scheduled daily reminder runner (via `pg_cron`).
- `supabase/functions/check-weather/index.ts` — Optional server-side version of the weather check.
