# BasuraTrack — System Documentation
## Barangay Garbage Collection Scheduler (Butuan City)
### IT 109: System Integration and Architecture — Final Project

---

## 1. What BasuraTrack Is (Project Overview)

**BasuraTrack** is a web-based garbage collection scheduling and tracking system built for **8 real barangays in Butuan City** (`Libertad`, `Ampayon`, `Doongan`, `Tandang Sora`, `Villa Kananga`, `San Vicente`, `Baan KM 3`, and `Ambago`).

### The Everyday Problem It Solves
- Residents often miss garbage pickup because they aren't sure what day or waste type is scheduled in their barangay.
- Barangay officials track routes, trucks, and complaints manually, making it hard to see what was completed or delayed.
- Sudden rain can delay collection trucks, and residents don't get early heads-up warnings.

### How BasuraTrack Solves It
- **Everyday 7-Day Schedule:** Balanced Monday–Sunday calendar (4–5 collections per day) covering Biodegradable, Non-Biodegradable, Recyclable, and Residual waste.
- **1 Dedicated Truck & Route per Barangay:** Every barangay has its own collection route, map stops, and assigned truck.
- **Interactive Maps & Pinning:** Admins can locate barangays, plot collection stops, and view or pin resident homes on real Butuan City maps.
- **Weather-Aware Dashboard:** Automatically checks Butuan City's 24-hour forecast and warns admins when rain is expected.
- **Collector & Resident Portals:** Truck collectors can log today's route status in one click, and residents can check their schedule or report missed pickups with a photo.

---

## 2. Tech Stack (Plain-English Summary)

| Layer | Technology | What It Does in Simple Terms |
|---|---|---|
| **Frontend** | Vue 3 (Composition API) + Vite 5 | Builds the fast, reactive web pages |
| **UI Components** | Vuetify 3 | Gives us clean tables, buttons, cards, and pop-up dialogs |
| **State Management** | Pinia | Keeps track of who is currently logged in |
| **Routing** | Vue Router 4 | Controls page navigation and blocks pages based on user role |
| **Database & Backend** | Supabase (PostgreSQL) | Cloud database with Row Level Security (RLS) so users only access what they're allowed to |
| **Authentication** | Supabase Auth | Handles email/password login using JWT tokens |
| **File Storage** | Supabase Storage | Saves uploaded photos when residents report a missed pickup |
| **Interactive Maps** | Leaflet.js + OpenStreetMap | Displays real Butuan City maps, route lines, and home pins (free, no API key needed) |
| **Geocoding API** | Nominatim API | Turns a typed address or barangay name into GPS latitude/longitude coordinates |
| **Weather API** | OpenWeather API | Checks Butuan City's 24-hour rain forecast for the Admin Dashboard |
| **Charts & CSV** | Chart.js (`vue-chartjs`) & PapaParse | Renders the dashboard completion chart and exports resident lists to CSV |
| **Bonus (Edge Function)** | Semaphore SMS / Resend | Server-side Edge Function ready for SMS/email blasts once a paid API key is added |

---

## 3. Who Uses the System (3 User Roles)

| Role | Home Page | What They Can Do |
|---|---|---|
| **Admin** (Barangay Official) | Dashboard (`/`) | Manages barangays, trucks, routes & stops, schedules, residents, collection logs, missed pickup reports, announcements, and integration logs |
| **Collector** (Truck Driver) | Today's Routes (`/collector`) | Views routes assigned to them for today and logs whether collection was `completed`, `delayed`, or `skipped` |
| **Resident** | My Home (`/home`) | Checks their barangay's next pickup, views the collection route on the map, reads announcements, and reports missed pickups with photo proof |

### How Login & Role Protection Work
1. A user signs up or logs in with email and password (`src/stores/auth.js`).
2. Supabase Auth issues a **JWT token** and a PostgreSQL trigger (`handle_new_user()`) creates their row in the `profiles` table.
3. Every time the user opens a page, **Vue Router** (`src/router/index.js`) checks their role (`admin`, `collector`, or `resident`). If they try to open a page meant for another role, they are redirected to their own home page.
4. Even if someone bypasses the frontend, **Supabase Row Level Security (RLS)** enforces permissions directly inside the database.

---

## 4. Main Modules Explained

### 4.1 Barangays (`src/views/Puroks/`)
- **What it manages:** The 8 real Butuan City barangays (`Barangay Libertad`, `Barangay Ampayon`, `Barangay Doongan`, `Barangay Tandang Sora`, `Barangay Villa Kananga`, `Barangay San Vicente`, `Barangay Baan KM 3`, and `Barangay Ambago`).
- **Interactive Map Picker (`PurokFormDialog.vue`):** When adding or editing a barangay, an interactive **Leaflet + OpenStreetMap** map appears right inside the dialog. You can click anywhere on the map, drag the marker, type coordinates, or click **"Locate Barangay on Map"** (powered by **Nominatim**) to automatically find and pin it.
- **Auto-Setup on New Barangay (`purokService.js`):** Creating a new barangay automatically provisions its own active garbage truck (`AGN-24xx`), a dedicated `<Barangay> Collection Route`, an initial map stop, and uniform weekly schedules so it works identically to the built-in barangays.
- **Quick Resident Editing:** When editing an existing barangay, the dialog also lists all residents assigned to that barangay with an **Edit** button next to each one.

### 4.2 Trucks & Crew (`src/views/Trucks/`)
- **What it manages:** Garbage trucks with plate number, capacity, and status (`active` or `maintenance`).
- **Default Setup:** Configured with **1 dedicated active truck per barangay** (`AGN-1234`, `AGN-5678`, `AGN-2403` through `AGN-2408`) plus 1 maintenance backup truck (`AGN-9012`).

### 4.3 Routes & Stops (`src/views/Routes/`)
- **What it manages:** One dedicated collection route per barangay (`Libertad Collection Route`, `Ampayon Collection Route`, `Doongan Collection Route`, `Tandang Sora Collection Route`, `Villa Kananga Collection Route`, `San Vicente Collection Route`, `Baan KM 3 Collection Route`, and `Ambago Collection Route`).
- **Today's Truck / Collection Status:** In the **Routes & Stops** table and **Edit Route** modal (`RouteFormDialog.vue`), admins can see each route's live status for today (`Done`, `Delayed`, `Skipped`, `Pending`, or `Off today`) and update whether the assigned truck finished collecting.
- **Road-Following Map Editor (`RouteMapView.vue`):** Admins can click on the map to add collection stops along real Butuan City landmarks, drag to reorder them, and see the color-coded route polyline follow actual roads via the OSRM routing service.

### 4.4 Schedules (`src/views/Schedules/`)
- **What it manages:** Weekly collection schedules per route and waste type, shown in both a **7-day Calendar View** and a **Table View**.
- **Uniform Daily Collection (4 Routes per Day):** Each day of the week is uniform (1 waste type per day, 28 schedules total) so no day is empty or overloaded:
  - **Monday & Friday:** Biodegradable (Green)
  - **Tuesday & Saturday:** Non-Biodegradable (Orange)
  - **Wednesday & Sunday:** Recyclable (Blue)
  - **Thursday:** Residual (Red)

### 4.5 Residents (`src/views/Residents/`)
- **What it manages:** Resident profiles (`full_name`, `phone`, `address`, assigned barangay, and GPS coordinates).
- **Default Residents:** Seeded with **16 editable default residents** (2 per barangay across all 8 Butuan City barangays) so every barangay has sample data ready to demonstrate and edit.
- **Clickable `Pinned` Map Preview (`ResidentListView.vue`):** Clicking the green **`Pinned`** badge in the Location column opens a pop-up map centered on that resident's home coordinates with their name, address, and an **Edit Location** shortcut.
- **Address Geocoding (`ResidentFormDialog.vue`):** Typing a resident's address and clicking **"Geocode Address"** calls the **Nominatim API** to drop their pin on the map automatically (or you can click/drag the pin manually).
- **CSV Export:** Exports the resident table to a `.csv` file using PapaParse.

### 4.6 Collection Logs (`src/views/CollectionLogs/`)
- **Admin View:** Full CRUD table to review or record daily collection outcomes (`completed`, `delayed`, or `skipped`).
- **Collector View (`CollectorTodayView.vue`):** Simplified mobile-friendly page showing only today's scheduled routes for quick one-click logging.

### 4.7 Missed Pickup Reports (`src/views/MissedPickups/`)
- Residents can submit missed pickup complaints with a description, map pin location, and photo upload stored in Supabase Storage (`report-photos` bucket).
- Status workflow: `open` → `in_progress` → `resolved`.

### 4.8 Announcements (`src/views/Announcements/`)
- Admins can broadcast schedule updates or reminders (either city-wide or targeted to one barangay) and optionally trigger the `send-sms` Edge Function.

### 4.9 Admin Dashboard (`src/views/Dashboard/DashboardView.vue`)
- Displays live weather status for Butuan City, today's collection summary cards (total, completed, delayed/skipped, open reports), and a 30-day bar chart comparing completed vs. delayed collections per barangay.

### 4.10 Integration Logs (`src/views/Integrations/IntegrationLogView.vue`)
- Displays stored API audit logs from the `integration_logs` table, filterable by service (`semaphore`, `nominatim`, `openweather`, `resend`) and status (`success`, `error`, `pending`), with a pop-up viewer for the full JSON request and response payloads.

---

## 5. Third-Party Integrations (How Our Main APIs Work)

For our **IT 109 presentation**, our two primary live REST API integrations are **OpenWeather API** and **Nominatim Geocoding API** (supported by **OpenStreetMap + Leaflet** for map rendering and **Supabase** for backend services).

### 5.1 OpenWeather API (Live Weather & Rain Warnings)
- **File:** `src/services/weatherService.js` → called by `src/views/Dashboard/DashboardView.vue`
- **What it does:** Checks Butuan City's upcoming 24-hour forecast whenever the Admin opens the Dashboard.
- **Step-by-step flow:**
  1. Dashboard loads and calls `checkWeather()`.
  2. `weatherService.js` sends a `GET` request to:
     `https://api.openweathermap.org/data/2.5/forecast?lat=8.9475&lon=125.5406&appid=KEY&units=metric&cnt=8`
  3. OpenWeather returns 8 forecast slots (next 24 hours in 3-hour intervals).
  4. The service checks each slot's `pop` (Probability of Precipitation) and weather condition. If `pop > 0.5` or weather includes `"rain"`, it sets `rain_expected = true` and prepares a warning message plus a draft announcement.
  5. Dashboard shows either a **warning banner** (if rain is expected) or a **blue info banner** with the current temperature and weather description.

### 5.2 Nominatim Geocoding API (Address & Barangay Lookup)
- **File:** `src/services/geocodingService.js` → called by `ResidentFormDialog.vue` and `PurokFormDialog.vue`
- **What it does:** Converts a text address (like `"J.C. Aquino Avenue, Butuan City"`) or barangay name into latitude and longitude coordinates.
- **Step-by-step flow:**
  1. User enters a resident address (or barangay name) and clicks **"Geocode Address"** / **"Locate Barangay on Map"**.
  2. `geocodingService.js` checks its in-memory cache first. If not cached, it waits to obey Nominatim's 1-request-per-second limit.
  3. It sends a `GET` request to:
     `https://nominatim.openstreetmap.org/search?q=...&format=json&limit=1&countrycodes=ph`
     with a custom `User-Agent: BasuraTrack/1.0 (barangay-garbage-scheduler)` header.
  4. Nominatim returns JSON with `lat`, `lon`, and `display_name`.
  5. The form drops the marker on the Leaflet map at those coordinates and saves them to Supabase when submitted.
- **No API key required** — free and open under Nominatim's fair-use policy.

### 5.3 OpenStreetMap + Leaflet.js (Interactive Maps)
- **What it does:** Renders the actual map tiles (`https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png`) and lets users click, drag pins, and view routes/locations.
- **Where it is used:**
  - `PurokFormDialog.vue` — pick or locate a barangay center on the map
  - `RouteMapView.vue` — plot and reorder route stops
  - `ResidentFormDialog.vue` — geocode and drag resident home pins
  - `ResidentListView.vue` — click any `Pinned` badge to preview that resident's location on a map
  - `MissedPickupFormDialog.vue` & `ResidentHomeView.vue` — report pins and resident route view

### 5.4 Supabase Platform (Database, Auth, Storage, Optional Edge Functions)
- **Database (`supabaseClient.js`):** Connects Vue services to 10 PostgreSQL tables protected by Row Level Security.
- **Auth (`src/stores/auth.js`):** Email/password login and session management with JWT tokens.
- **Storage (`src/services/storageService.js`):** Uploads missed pickup photos to the `report-photos` bucket.
- **Edge Functions (`supabase/functions/`):** Server-side Deno functions (`send-sms`, `send-reminders`, `check-weather`) included as optional server-side extensions (SMS requires a paid Semaphore API key).

---

## 6. Database Structure & Architecture

### Clean 3-Layer Code Flow
```
Vue Component (UI)  →  Service File (src/services/*.js)  →  Supabase / External API
```
UI components never query Supabase directly. All database and external API calls live inside `src/services/`, keeping the code easy to read, debug, and explain.

### Database Tables (10 Total — `supabase/schema.sql`)
1. `puroks` — The 8 Butuan City barangays and their center coordinates
2. `profiles` — User accounts (`admin`, `collector`, `resident`), contact info, barangay, and coordinates
3. `trucks` — Garbage truck plate numbers, capacity, and status
4. `routes` — Collection routes linked to a barangay, truck, and collector
5. `route_stops` — Ordered GPS waypoints along each route
6. `schedules` — Weekly day, time window, and waste type for each route
7. `collection_logs` — Daily completion status (`completed`, `delayed`, `skipped`)
8. `missed_pickup_reports` — Resident complaints with location and photo URL
9. `announcements` — Barangay or city-wide notices
10. `integration_logs` — JSON audit trail of API requests and responses

---

## 7. How to Set Up and Run the App

### Local App Setup
1. Install packages: `npm install`
2. Ensure `.env` has your `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`, and `VITE_OPENWEATHER_API_KEY`.
3. Start the dev server: `npm run dev`
4. Open `http://localhost:3000` (or build with `npm run build`).

### Database SQL Scripts (`supabase/` folder)
- For a **brand-new database**, run in Supabase SQL Editor in order:
  1. `supabase/schema.sql` (creates tables, triggers, storage bucket, and RLS policies)
  2. `supabase/seed.sql` (inserts the 8 Butuan City barangays, 9 trucks, 8 routes, 32 stops, 32 everyday schedules, sample logs, and announcements)
  3. `supabase/seed_default_residents.sql` (adds 16 editable default residents — 2 per barangay)
- For updating an **already-populated database**, incremental scripts are also available:
  - `supabase/update_butuan_routes.sql` — updates barangays and routes to real Butuan City names/stops
  - `supabase/update_trucks_per_barangay.sql` — ensures 1 dedicated truck per barangay
  - `supabase/update_everyday_schedules.sql` — balances schedules across Monday–Sunday
  - `supabase/seed_default_residents.sql` — adds the 16 editable default residents

### Test Login Accounts
| Email | Password | Role |
|---|---|---|
| `admin@basuratrack.test` | `Admin123!` | Admin |
| `collector1@basuratrack.test` | `Collector123!` | Collector |
| `resident1@basuratrack.test` | `Resident123!` | Resident |

---

*Updated for IT 109: System Integration and Architecture — 1st Semester, 2026–2027*
*GitHub: https://github.com/cresstevenbuque/IT109-Finals*
