# BasuraTrack — System Documentation
## Barangay Garbage Collection Scheduler
### IT 109: System Integration and Architecture — Final Project

---

## 1. PROJECT OVERVIEW

**BasuraTrack** is a full-stack web application for managing garbage collection operations in Butuan City barangays. It allows barangay officials (admin) to manage collection routes, schedules, trucks, and residents while providing collectors a mobile-friendly interface to log daily operations and giving residents visibility into their collection schedule.

### Real-World Problem Solved
- Residents miss garbage collection because they don't know the schedule
- Barangay officials have no centralized system to manage routes and track completion
- There is no record of delayed or skipped collections
- Communication between officials and residents is slow

### How BasuraTrack Solves It
- Centralized schedule management with a weekly calendar view
- Real-time collection logging by truck collectors
- Resident portal showing their next pickup and route map
- Missed pickup reporting with photo upload
- Weather-aware notifications (rain delay warnings)
- Integration logs for full API audit trail

---

## 2. TECH STACK

| Layer | Technology | Purpose |
|-------|-----------|---------|
| **Frontend** | Vue 3 (Composition API) | Reactive UI framework |
| **Build Tool** | Vite 5 | Fast development server and bundler |
| **UI Framework** | Vuetify 3 | Material Design components (tables, forms, dialogs) |
| **State Management** | Pinia | Centralized auth state store |
| **Routing** | Vue Router 4 | Page navigation with role-based guards |
| **Backend/Database** | Supabase (PostgreSQL) | Cloud database with Row Level Security |
| **Authentication** | Supabase Auth | JWT-based email/password login |
| **File Storage** | Supabase Storage | Photo uploads for missed pickup reports |
| **Edge Functions** | Supabase (Deno/TypeScript) | Server-side SMS and weather API calls |
| **Maps** | Leaflet.js + OpenStreetMap | Interactive map display |
| **Geocoding** | Nominatim API | Convert addresses to GPS coordinates |
| **Weather** | OpenWeather API | Rain forecast for collection delay warnings |
| **SMS** | Semaphore API | SMS notifications to residents (Philippine network) |
| **Charts** | Chart.js via vue-chartjs | Dashboard analytics bar chart |
| **CSV Export** | PapaParse | Export resident data to spreadsheet |

---

## 3. USER ROLES AND ACCESS

| Role | Default Page | What They Can Do |
|------|-------------|-----------------|
| **Admin** (Barangay Official) | Dashboard | Manage everything: barangays, trucks, routes, schedules, residents, logs, announcements, view integration logs |
| **Collector** (Truck Driver) | Today's Routes | View assigned routes for today, log collection status (completed/delayed/skipped) |
| **Resident** | My Home | View their collection schedule and route on map, report missed pickups with photo, read announcements |

### How Role-Based Access Works
1. User registers with email/password → a `profiles` row is auto-created by a PostgreSQL trigger
2. Admin sets the user's `role` in the profiles table (`admin`, `collector`, `resident`)
3. Vue Router checks the role on every page navigation:
   - If `meta.roles` doesn't include the user's role → redirect to their home page
   - If not authenticated → redirect to login
4. Supabase Row Level Security (RLS) also enforces permissions at the database level

**File:** `src/router/index.js` (navigation guards), `src/stores/auth.js` (auth state)

---

## 4. APPLICATION MODULES (All with full CRUD)

### 4.1 Barangays Module
- **Purpose:** Define the geographic zones in the barangay
- **CRUD:** Create/Edit/Delete barangay zones with name, description, and GPS coordinates
- **Files:** `src/views/Puroks/PurokListView.vue`, `PurokFormDialog.vue`, `src/services/purokService.js`

### 4.2 Trucks Module
- **Purpose:** Manage garbage trucks and their operational status
- **CRUD:** Create/Edit/Delete trucks with plate number, capacity, and status (active/maintenance/retired)
- **Files:** `src/views/Trucks/TruckListView.vue`, `TruckFormDialog.vue`, `src/services/truckService.js`

### 4.3 Routes & Stops Module
- **Purpose:** Define collection routes with stops plotted on an interactive map
- **CRUD:** Create/Edit/Delete routes, assign barangay/truck/collector, add stops by clicking the map
- **Map Integration:** Leaflet draws polylines connecting stops, OpenStreetMap provides the map tiles
- **Files:** `src/views/Routes/RouteListView.vue`, `RouteFormDialog.vue`, `RouteMapView.vue`, `src/services/routeService.js`

### 4.4 Schedules Module
- **Purpose:** Set weekly collection schedules per route and waste type
- **CRUD:** Create/Edit/Delete schedules with day of week, time range, waste type, and active status
- **Views:** Calendar view (7-day grid) and Table view
- **Waste Types:** Biodegradable (green), Non-Biodegradable (orange), Recyclable (blue), Hazardous (red), Residual (grey)
- **Files:** `src/views/Schedules/ScheduleListView.vue`, `ScheduleFormDialog.vue`, `src/services/scheduleService.js`

### 4.5 Residents Module
- **Purpose:** Manage resident profiles with addresses and map locations
- **CRUD:** Read/Edit resident profiles, assign to barangay, geocode address, export to CSV
- **Geocoding Integration:** Click "Geocode Address" → Nominatim API converts address to lat/lng → pin placed on map
- **CSV Export:** PapaParse library exports resident data as downloadable spreadsheet
- **Files:** `src/views/Residents/ResidentListView.vue`, `ResidentFormDialog.vue`, `src/services/residentService.js`

### 4.6 Collection Logs Module
- **Purpose:** Track daily collection status for each scheduled route
- **CRUD:** Create/Edit/Delete logs with date, schedule, status (completed/delayed/skipped), and notes
- **Collector View:** Simplified "Today's Routes" page for collectors to one-click log their assigned collections
- **Files:** `src/views/CollectionLogs/CollectionLogListView.vue`, `CollectionLogFormDialog.vue`, `CollectorTodayView.vue`

### 4.7 Missed Pickup Reports Module
- **Purpose:** Allow residents to report missed garbage pickups with photo evidence
- **CRUD:** Create/Edit/Delete reports with description, location (map pin), photo upload, and status workflow
- **Photo Upload:** Supabase Storage bucket stores images, public URL saved to database
- **Status Flow:** open → acknowledged → resolved
- **Files:** `src/views/MissedPickups/MissedPickupListView.vue`, `MissedPickupFormDialog.vue`

### 4.8 Announcements Module
- **Purpose:** Broadcast messages to residents (e.g., schedule changes, holidays)
- **CRUD:** Create/Edit/Delete announcements with title, body, target barangay, and priority
- **SMS Integration:** "Send SMS" button calls the Edge Function to notify residents via Semaphore API
- **Files:** `src/views/Announcements/AnnouncementListView.vue`, `AnnouncementFormDialog.vue`

### 4.9 Dashboard (Admin)
- **Purpose:** Overview of today's operations with analytics
- **Features:** Stat cards (today's collections, completed, delayed, open reports), weather banner, completion rate chart per barangay
- **Weather Integration:** OpenWeather API shows current temperature and rain warnings
- **Chart:** Bar chart showing completion vs delay percentage per barangay (last 30 days)
- **Files:** `src/views/Dashboard/DashboardView.vue`

### 4.10 Resident Home
- **Purpose:** Resident's personal view of their collection schedule
- **Features:** Next pickup countdown, weekly schedule table, route map with stops, latest announcements
- **Files:** `src/views/Home/ResidentHomeView.vue`

### 4.11 Integration Logs
- **Purpose:** Admin audit trail showing every third-party API call
- **Features:** Filter by service (OpenWeather, Nominatim, Semaphore), filter by status, view full JSON request/response
- **Files:** `src/views/Integrations/IntegrationLogView.vue`

---

## 5. THIRD-PARTY INTEGRATIONS (How They Work)

### 5.1 OpenWeather API ✅ (Working)

**What it does:** Fetches the weather forecast for Butuan City and shows a banner on the Dashboard warning if rain is expected.

**How it works (step by step):**
1. Admin opens the Dashboard page
2. `DashboardView.vue` calls `checkWeather()` from `weatherService.js`
3. `weatherService.js` sends a GET request to:
   ```
   https://api.openweathermap.org/data/2.5/forecast?lat=8.9475&lon=125.5406&appid=YOUR_KEY&units=metric&cnt=8
   ```
4. OpenWeather returns 8 forecast entries (next 24 hours, 3-hour intervals)
5. The service analyzes each entry for rain probability (`pop > 0.5`) or rain weather type
6. Returns: `{ rain_expected: true/false, rain_probability: 70, current_temp: 28, banner_message: "⚠️ Rain expected..." }`
7. Dashboard displays a blue info banner (sunny) or orange warning banner (rain)

**Data Flow:**
```
Dashboard → weatherService.js → OpenWeather API → JSON response → Parse rain data → Display banner
```

**API Key:** Free tier at openweathermap.org (1,000 calls/day)

**File:** `src/services/weatherService.js`

---

### 5.2 OpenStreetMap + Leaflet ✅ (Working)

**What it does:** Displays interactive maps showing collection routes, stops, and resident locations.

**How it works:**
1. Vue component creates a Leaflet map centered on Butuan City (8.9475, 125.5406)
2. Leaflet loads map tile images from OpenStreetMap servers:
   ```
   https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png
   ```
3. Route stops are displayed as markers, connected by colored polylines
4. Users can click the map to add stops or pin locations

**Used in these pages:**
- Route Map Editor — click to add collection stops, drag to reorder
- Resident Form — place pin for resident's home location
- Missed Pickup Form — pin the location of the missed pickup
- Resident Home — view the collection route on map

**No API key needed** — OpenStreetMap is free and open source.

**Files:** `RouteMapView.vue`, `ResidentFormDialog.vue`, `MissedPickupFormDialog.vue`, `ResidentHomeView.vue`

---

### 5.3 Nominatim Geocoding API ✅ (Working)

**What it does:** Converts a text address (like "J.C. Aquino Avenue, Butuan City") into GPS coordinates (latitude/longitude).

**How it works (step by step):**
1. Admin edits a resident's profile and types an address
2. Admin clicks the "Geocode Address" button
3. `geocodingService.js` sends a GET request to:
   ```
   https://nominatim.openstreetmap.org/search?q=J.C.+Aquino+Avenue+Butuan+City&format=json&countrycodes=ph&limit=1
   ```
4. Nominatim returns: `[{ lat: "8.9512", lon: "125.5350", display_name: "..." }]`
5. The service places a marker on the map at those coordinates
6. Coordinates are saved to the resident's profile in the database

**Rate limiting:** The service respects Nominatim's usage policy — max 1 request per second, results cached in memory, custom User-Agent header set.

**No API key needed** — Nominatim is free with fair usage.

**File:** `src/services/geocodingService.js`

---

### 5.4 Supabase Auth (JWT Authentication) ✅ (Working)

**What it does:** Handles user registration, login, and session management with JWT tokens.

**How it works:**
1. User enters email and password on the login page
2. `auth.js` store calls `supabase.auth.signInWithPassword({ email, password })`
3. Supabase validates credentials and returns a JWT token + user object
4. The JWT token is automatically stored in localStorage by `supabase-js`
5. Every subsequent API call includes this token in the `Authorization` header
6. Supabase RLS policies check the token to enforce permissions

**File:** `src/stores/auth.js`

---

### 5.5 Supabase Storage (Photo Uploads) ✅ (Working)

**What it does:** Stores photo evidence uploaded by residents when reporting missed pickups.

**How it works:**
1. Resident selects a photo file in the Missed Pickup form
2. `storageService.js` uploads the file to the `report-photos` bucket in Supabase Storage
3. Supabase returns the file path
4. The service generates a public URL for the uploaded image
5. The public URL is saved in the `photo_url` column of the `missed_pickup_reports` table

**File:** `src/services/storageService.js`

---

### 5.6 Semaphore SMS API (Ready, needs API key)

**What it does:** Sends SMS notifications to residents on Philippine mobile networks.

**How it works (when deployed):**
1. Admin clicks "Send SMS" on an announcement
2. Frontend calls the `send-sms` Supabase Edge Function
3. Edge Function queries the database for residents in the target barangay
4. For each resident with a phone number, it POSTs to:
   ```
   https://api.semaphore.co/api/v4/messages
   Body: { apikey: "...", number: "09171234567", message: "...", sendername: "BasuraTrack" }
   ```
5. Semaphore delivers the SMS to the Philippine mobile number
6. Every API call is logged to `integration_logs` table

**Status:** Code is complete in `supabase/functions/send-sms/index.ts`. Requires a Semaphore API key and Edge Function deployment to work.

**File:** `supabase/functions/send-sms/index.ts`

---

## 6. DATABASE ARCHITECTURE

### Tables (10 total)

| Table | Purpose | Key Columns |
|-------|---------|-------------|
| `profiles` | User accounts linked to Supabase Auth | id, full_name, role, phone, purok_id, lat, lng |
| `puroks` | Barangay zones | name, description, center_lat, center_lng |
| `trucks` | Garbage trucks | plate_no, capacity, status |
| `routes` | Collection routes | name, purok_id, truck_id, collector_id, color |
| `route_stops` | GPS waypoints per route | route_id, lat, lng, stop_order, label |
| `schedules` | Weekly schedule entries | route_id, day_of_week, start_time, end_time, waste_type |
| `collection_logs` | Daily collection records | schedule_id, collection_date, status, notes, logged_by |
| `missed_pickup_reports` | Resident complaints | resident_id, report_date, description, photo_url, status |
| `announcements` | Broadcast messages | title, body, purok_id, priority, created_by |
| `integration_logs` | API audit trail | service, action, request_payload, response_payload, status |

### Security: Row Level Security (RLS)
Every table has RLS policies that enforce permissions at the database level:
- **Admin:** Can read/write all data
- **Collector:** Can read schedules and routes, write collection logs
- **Resident:** Can read their own data, create missed pickup reports

**File:** `supabase/schema.sql` (all tables, policies, triggers, and indexes)

---

## 7. APPLICATION ARCHITECTURE

### Code Organization Pattern
```
User clicks button
  → Vue Component (UI layer)
    → Service function (API layer)
      → Supabase client (database/auth/storage)
        → PostgreSQL + RLS (security layer)
```

**Key principle:** Components NEVER call Supabase directly. All API calls go through the service layer (`src/services/*.js`). This keeps the code organized and testable.

### File Structure
```
src/
├── main.js              # App entry point
├── App.vue              # Root component (snackbar, confirm dialog)
├── plugins/vuetify.js   # Theme configuration
├── router/index.js      # Routes + role-based guards
├── stores/auth.js       # Pinia auth store (login/register/logout)
├── services/            # ALL API calls live here
│   ├── supabaseClient.js    # Supabase connection
│   ├── purokService.js      # Barangay CRUD
│   ├── truckService.js      # Truck CRUD
│   ├── routeService.js      # Route + stops CRUD
│   ├── scheduleService.js   # Schedule CRUD
│   ├── residentService.js   # Resident profiles
│   ├── collectionLogService.js  # Collection log CRUD
│   ├── missedPickupService.js   # Missed pickup CRUD
│   ├── announcementService.js   # Announcement CRUD
│   ├── integrationLogService.js # Integration log queries
│   ├── geocodingService.js      # Nominatim geocoding
│   ├── storageService.js        # Photo upload
│   └── weatherService.js       # OpenWeather forecast
├── composables/         # Shared reactive logic
│   ├── useSnackbar.js       # Global notification messages
│   ├── useConfirmDialog.js  # "Are you sure?" dialogs
│   └── useWasteTypeColors.js # Waste type icons and colors
├── components/layout/   # Shell and navigation
│   ├── AppShell.vue         # App bar + main content wrapper
│   └── NavDrawer.vue        # Side menu with role-based items
└── views/               # One folder per module
    ├── Auth/ (Login, Register)
    ├── Dashboard/ (Admin overview)
    ├── Puroks/ (Barangay CRUD)
    ├── Trucks/ (Truck CRUD)
    ├── Routes/ (Route CRUD + Map)
    ├── Schedules/ (Schedule CRUD + Calendar)
    ├── Residents/ (Resident management)
    ├── CollectionLogs/ (Log CRUD + Collector view)
    ├── MissedPickups/ (Report CRUD)
    ├── Announcements/ (Announcement CRUD)
    ├── Integrations/ (API log viewer)
    └── Home/ (Resident portal)
```

---

## 8. HOW TO RUN THE APPLICATION

### Prerequisites
- Node.js 18+
- A Supabase project (free tier)

### Steps
1. Clone the repository: `git clone https://github.com/cresstevenbuque/IT109-Finals.git`
2. Install dependencies: `npm install`
3. Copy `.env.example` to `.env` and fill in Supabase credentials
4. Run `supabase/schema.sql` in Supabase SQL Editor (creates tables)
5. Run `supabase/seed.sql` in Supabase SQL Editor (inserts sample data)
6. Create test users in Supabase Auth dashboard
7. Start the app: `npm run dev`
8. Open `http://localhost:3000`

### Test Accounts
| Email | Password | Role |
|-------|----------|------|
| admin@basuratrack.test | Admin123! | admin |
| collector1@basuratrack.test | Collector123! | collector |
| resident1@basuratrack.test | Resident123! | resident |

---

## 9. TOOLS USED FOR TESTING APIs

| Tool | How We Used It |
|------|---------------|
| **Browser DevTools (F12)** | Network tab to inspect API requests/responses in real time |
| **Integration Logs page** | Built-in page at `/integrations` showing all API calls with full JSON payloads |
| **Supabase Dashboard** | SQL Editor for database queries, Auth dashboard for user management |
| **OpenWeather API docs** | https://openweathermap.org/forecast5 — reference for forecast endpoint parameters |
| **Nominatim API docs** | https://nominatim.org/release-docs/develop/api/Search/ — reference for geocoding parameters |

---

## 10. SUMMARY OF INTEGRATIONS

| # | Integration | Type | Status | Data Flow |
|---|------------|------|--------|-----------|
| 1 | **OpenWeather API** | REST API (GET) | ✅ Working | Frontend → API → JSON → Dashboard banner |
| 2 | **OpenStreetMap + Leaflet** | Tile Service | ✅ Working | Map component → Tile server → Rendered map |
| 3 | **Nominatim Geocoding** | REST API (GET) | ✅ Working | Address text → API → Lat/Lng → Saved to DB |
| 4 | **Supabase Auth** | JWT Auth | ✅ Working | Email/Password → JWT token → Session management |
| 5 | **Supabase Storage** | File Upload | ✅ Working | Photo file → Storage bucket → Public URL → Saved to DB |
| 6 | **Semaphore SMS** | REST API (POST) | 🔧 Ready | Edge Function → Semaphore API → SMS to phone (needs API key) |

All integrations follow the same pattern:
1. **Request:** Send data in a compatible format (JSON query params or POST body)
2. **Response:** Receive structured JSON data
3. **Transform:** Parse the response and extract relevant fields
4. **Store/Display:** Save to database or display in the UI
5. **Log:** Record the request and response in `integration_logs` for audit

---

*Document prepared for IT 109: System Integration and Architecture — 1st Semester, 2026-2027*
*GitHub: https://github.com/cresstevenbuque/IT109-Finals*
