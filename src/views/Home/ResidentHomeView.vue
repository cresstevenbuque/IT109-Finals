<template>
  <div class="resident-shell pa-4 pa-md-5 rounded-xl">
    <!-- Hero Welcome Banner -->
    <v-card class="resident-hero mb-5 pa-6 text-white" rounded="xl" elevation="3">
      <v-row align="center" justify="space-between">
        <v-col cols="12" md="7">
          <div class="d-flex align-center flex-wrap ga-2 mb-2">
            <v-chip color="white" variant="flat" size="small" class="text-primary font-weight-bold">
              <v-icon start size="small">mdi-map-marker</v-icon>
              {{ authStore.profile?.purok?.name || 'Barangay Not Set' }}
            </v-chip>
            <v-chip
              v-if="authStore.profile?.lat && authStore.profile?.lng"
              color="amber-lighten-4"
              variant="flat"
              size="small"
              class="text-teal-darken-4 font-weight-medium"
            >
              <v-icon start size="small">mdi-home-map-marker</v-icon>
              Home Pinned
            </v-chip>
          </div>

          <h1 class="text-h4 font-weight-bold mb-1">
            {{ greeting }}, {{ firstName }}!
          </h1>
          <p class="text-body-2 mb-0" style="opacity: 0.92;">
            {{ todayLabel }}
            <span v-if="authStore.profile?.address"> • {{ authStore.profile.address }}</span>
          </p>
        </v-col>

        <v-col cols="12" md="5" class="d-flex flex-wrap justify-md-end ga-2">
          <v-btn
            color="amber-lighten-3"
            variant="flat"
            class="text-teal-darken-4 font-weight-bold"
            prepend-icon="mdi-routes"
            @click="openOtherRoutesDialog"
          >
            Other Routes & Times
          </v-btn>
          <v-btn
            color="white"
            variant="flat"
            class="text-primary font-weight-bold"
            prepend-icon="mdi-account-edit"
            @click="openProfileDialog"
          >
            My Profile & Pin
          </v-btn>
          <v-btn
            color="white"
            variant="outlined"
            prepend-icon="mdi-alert-circle-outline"
            to="/missed-pickups"
          >
            Report Missed
          </v-btn>
        </v-col>
      </v-row>
    </v-card>

    <!-- Live Weather Strip -->
    <v-alert
      v-if="weather.rain_expected"
      type="warning"
      variant="flat"
      rounded="xl"
      class="mb-5 text-white"
      color="orange-darken-2"
      icon="mdi-weather-pouring"
    >
      {{ weather.banner_message }}
    </v-alert>
    <v-alert
      v-else-if="weather.current_temp !== null"
      type="info"
      variant="flat"
      rounded="xl"
      class="mb-5 text-white"
      color="light-blue-darken-2"
      icon="mdi-weather-partly-cloudy"
    >
      Butuan City Weather: <strong>{{ weather.current_temp }}°C</strong>, {{ weather.current_description }}. Collection is running on normal schedule.
    </v-alert>

    <!-- Prompt if Barangay is not yet set -->
    <v-card v-if="!authStore.profile?.purok_id" class="pa-5 mb-5" rounded="xl" color="teal-lighten-5" elevation="1">
      <div class="d-flex flex-column flex-sm-row align-sm-center justify-space-between ga-4">
        <div>
          <h3 class="text-subtitle-1 font-weight-bold text-teal-darken-3">Choose Your Butuan City Barangay</h3>
          <p class="text-body-2 text-medium-emphasis mb-0">
            Select where you live to see your barangay's collection schedule and route map.
          </p>
        </div>
        <div class="d-flex align-center ga-2" style="min-width: 280px;">
          <v-select
            v-model="quickBarangayId"
            :items="purokOptions"
            label="Select Barangay"
            item-title="name"
            item-value="id"
            density="compact"
            hide-details
            bg-color="white"
          />
          <v-btn color="primary" :loading="savingQuickBarangay" :disabled="!quickBarangayId" @click="saveQuickBarangay">
            Save
          </v-btn>
        </div>
      </div>
    </v-card>

    <v-row>
      <!-- Left Column: Next Pickup + Compact Weekly Grid -->
      <v-col cols="12" lg="6">
        <!-- Next Pickup Spotlight Card -->
        <v-card
          class="mb-5 overflow-hidden"
          rounded="xl"
          elevation="2"
          :style="nextSchedule ? { background: wasteSoftBg(nextSchedule.waste_type) } : {}"
        >
          <div
            class="px-5 py-3 d-flex align-center justify-space-between text-white"
            :style="{ background: nextSchedule ? getWasteType(nextSchedule.waste_type).color : '#00897B' }"
          >
            <div class="d-flex align-center">
              <v-icon class="mr-2">mdi-truck-fast</v-icon>
              <span class="text-subtitle-1 font-weight-bold">Next Collection Pickup</span>
            </div>
            <v-chip
              v-if="nextSchedule && nextDayLabel === 'Today'"
              :color="todayStatusColor"
              size="small"
              variant="flat"
            >
              {{ todayStatusLabel }}
            </v-chip>
            <v-chip v-else-if="nextSchedule" color="white" variant="flat" size="small" class="font-weight-bold">
              {{ authStore.profile?.purok?.name || 'Your Area' }}
            </v-chip>
          </div>

          <div class="pa-5">
            <div v-if="!nextSchedule" class="text-center py-6">
              <v-icon size="48" color="grey-lighten-1">mdi-calendar-question</v-icon>
              <p class="text-body-2 text-medium-emphasis mt-2">No upcoming schedule found for your barangay</p>
              <v-btn size="small" variant="tonal" color="primary" class="mt-2" @click="openProfileDialog">
                Set Barangay & Pin
              </v-btn>
            </div>

            <div v-else>
              <div class="d-flex align-center mb-4">
                <v-avatar :color="getWasteType(nextSchedule.waste_type).color" size="60" class="mr-4" elevation="3">
                  <v-icon color="white" size="30">{{ getWasteType(nextSchedule.waste_type).icon }}</v-icon>
                </v-avatar>
                <div>
                  <div class="text-h5 font-weight-bold">{{ nextDayLabel }}</div>
                  <div class="text-body-2 font-weight-medium text-medium-emphasis">
                    <v-icon size="x-small" class="mr-1">mdi-clock-outline</v-icon>
                    {{ nextSchedule.start_time?.slice(0, 5) }} – {{ nextSchedule.end_time?.slice(0, 5) }}
                  </div>
                </div>
              </div>

              <div class="d-flex flex-wrap ga-2 mb-3">
                <v-chip :color="getWasteType(nextSchedule.waste_type).color" variant="flat" size="small">
                  <v-icon start size="small">{{ getWasteType(nextSchedule.waste_type).icon }}</v-icon>
                  {{ getWasteType(nextSchedule.waste_type).label }}
                </v-chip>
                <v-chip variant="flat" color="teal-darken-2" size="small">
                  <v-icon start size="small">mdi-routes</v-icon>
                  {{ nextSchedule.route?.name || 'Collection Route' }}
                </v-chip>
              </div>

              <v-sheet rounded="lg" class="pa-3 text-caption border" color="surface">
                <v-icon size="small" :color="getWasteType(nextSchedule.waste_type).color" class="mr-1">mdi-lightbulb-on-outline</v-icon>
                <strong>Reminder:</strong> {{ segregationTip(nextSchedule.waste_type) }}
              </v-sheet>
            </div>
          </div>
        </v-card>

        <!-- Compact My Weekly Schedule Grid (Only user's barangay) -->
        <v-card class="overflow-hidden" rounded="xl" elevation="2">
          <div class="px-5 py-3 bg-teal-darken-1 text-white d-flex align-center justify-space-between">
            <div class="d-flex align-center">
              <v-icon class="mr-2">mdi-calendar-week</v-icon>
              <span class="text-subtitle-1 font-weight-bold">
                My Weekly Schedule
              </span>
            </div>
            <v-btn
              size="x-small"
              color="amber-lighten-3"
              variant="flat"
              class="text-teal-darken-4 font-weight-bold"
              prepend-icon="mdi-swap-horizontal"
              @click="openOtherRoutesDialog"
            >
              See Other Barangays
            </v-btn>
          </div>

          <div class="pa-4">
            <div v-if="weekSchedules.length === 0" class="text-center py-6">
              <p class="text-body-2 text-medium-emphasis">No schedule assigned yet. Set your barangay above.</p>
            </div>

            <v-row v-else dense>
              <v-col v-for="s in orderedWeekSchedules" :key="s.id" cols="12" sm="6">
                <v-card
                  variant="flat"
                  rounded="lg"
                  class="pa-3 schedule-day-card border"
                  :style="{
                    background: wasteSoftBg(s.waste_type),
                    borderLeft: `5px solid ${getWasteType(s.waste_type).color}`,
                  }"
                >
                  <div class="d-flex align-center justify-space-between mb-1">
                    <span class="text-subtitle-2 font-weight-bold">
                      {{ dayNames[s.day_of_week] }}
                    </span>
                    <v-chip
                      v-if="s.day_of_week === todayDow"
                      color="teal-darken-2"
                      size="x-small"
                      variant="flat"
                    >
                      Today
                    </v-chip>
                  </div>
                  <div class="text-caption font-weight-medium text-medium-emphasis mb-2">
                    <v-icon size="x-small" class="mr-1">mdi-clock-outline</v-icon>
                    {{ s.start_time?.slice(0, 5) }} – {{ s.end_time?.slice(0, 5) }}
                  </div>
                  <v-chip :color="getWasteType(s.waste_type).color" size="x-small" variant="flat">
                    <v-icon start size="x-small">{{ getWasteType(s.waste_type).icon }}</v-icon>
                    {{ getWasteType(s.waste_type).label }}
                  </v-chip>
                </v-card>
              </v-col>
            </v-row>
          </div>
        </v-card>
      </v-col>

      <!-- Right Column: Route Map + Latest Announcements -->
      <v-col cols="12" lg="6">
        <!-- Route & Home Map Card -->
        <v-card rounded="xl" elevation="2" class="mb-5 overflow-hidden">
          <div class="px-4 py-3 bg-primary text-white d-flex align-center justify-space-between">
            <div class="d-flex align-center">
              <v-icon class="mr-2">mdi-map-marker-path</v-icon>
              <div>
                <div class="text-subtitle-1 font-weight-bold">
                  {{ activeRouteName || 'Barangay Collection Map' }}
                </div>
                <div class="text-caption" style="opacity: 0.9;">
                  Showing collection route for {{ authStore.profile?.purok?.name || 'your area' }}
                </div>
              </div>
            </div>
            <v-chip v-if="stopCount > 0" size="x-small" color="white" variant="flat" class="text-primary font-weight-bold">
              {{ stopCount }} stops
            </v-chip>
          </div>
          <div style="height: 300px;">
            <div ref="mapEl" style="height: 100%; width: 100%;"></div>
          </div>
        </v-card>

        <!-- Latest Announcements Card -->
        <v-card class="overflow-hidden" rounded="xl" elevation="2">
          <div class="px-5 py-3 bg-green-darken-2 text-white d-flex align-center justify-space-between">
            <div class="d-flex align-center">
              <v-icon class="mr-2">mdi-bullhorn</v-icon>
              <span class="text-subtitle-1 font-weight-bold">Latest Announcements</span>
            </div>
            <v-btn variant="tonal" color="white" size="x-small" to="/announcements">
              See All
            </v-btn>
          </div>

          <div class="pa-4">
            <div v-if="announcements.length === 0" class="text-center py-4">
              <p class="text-body-2 text-medium-emphasis">No announcements right now</p>
            </div>

            <div v-else class="d-flex flex-column ga-2">
              <v-sheet
                v-for="(a, idx) in announcements"
                :key="a.id"
                rounded="lg"
                class="pa-3 border"
                :style="{
                  background: idx === 0 ? 'rgba(0, 137, 123, 0.08)' : 'rgba(67, 160, 71, 0.06)',
                  borderLeft: `4px solid ${a.purok?.name ? '#00897B' : '#43A047'}`,
                }"
              >
                <div class="d-flex align-center justify-space-between mb-1 ga-2">
                  <span class="text-body-2 font-weight-bold">{{ a.title }}</span>
                  <v-chip size="x-small" :color="a.purok?.name ? 'primary' : 'secondary'" variant="flat">
                    {{ a.purok?.name || 'City-Wide' }}
                  </v-chip>
                </div>
                <p class="text-caption text-medium-emphasis mb-0">
                  {{ a.body?.slice(0, 140) }}{{ a.body?.length > 140 ? '...' : '' }}
                </p>
              </v-sheet>
            </div>
          </div>
        </v-card>
      </v-col>
    </v-row>

    <!-- Other Garbage Routes & Times Explorer Dialog -->
    <v-dialog v-model="otherRoutesDialogOpen" max-width="820">
      <v-card rounded="xl" class="overflow-hidden">
        <div class="px-5 py-4 bg-primary text-white d-flex align-center justify-space-between">
          <div>
            <h3 class="text-h6 font-weight-bold">Other Butuan City Routes & Times</h3>
            <p class="text-caption mb-0" style="opacity: 0.9;">
              Select any barangay below to inspect its collection route, truck, and pickup times
            </p>
          </div>
          <v-btn icon variant="text" color="white" @click="otherRoutesDialogOpen = false">
            <v-icon>mdi-close</v-icon>
          </v-btn>
        </div>

        <v-card-text class="pa-5">
          <!-- Barangay Quick Filter Chips -->
          <div class="d-flex flex-wrap ga-2 mb-4">
            <v-chip
              v-for="p in purokOptions"
              :key="p.id"
              :color="exploredPurokId === p.id ? 'primary' : 'default'"
              :variant="exploredPurokId === p.id ? 'flat' : 'tonal'"
              size="small"
              style="cursor: pointer;"
              @click="selectExploredBarangay(p.id)"
            >
              <v-icon v-if="p.id === authStore.profile?.purok_id" start size="x-small">mdi-home</v-icon>
              {{ p.name.replace('Barangay ', '') }}
            </v-chip>
          </div>

          <v-row>
            <v-col cols="12" md="6">
              <v-card variant="outlined" rounded="lg" class="pa-4 mb-3" style="background: rgba(0, 137, 123, 0.06);">
                <div class="text-subtitle-1 font-weight-bold text-primary">
                  {{ exploredRoute?.name || 'Select a barangay' }}
                </div>
                <div class="text-caption text-medium-emphasis">
                  {{ exploredBarangay?.name }}
                  <span v-if="exploredRoute?.truck?.plate_no"> • Truck: {{ exploredRoute.truck.plate_no }}</span>
                </div>
              </v-card>

              <div v-if="exploredSchedules.length === 0" class="text-body-2 text-medium-emphasis py-4 text-center">
                No schedules found for this barangay.
              </div>
              <div v-else class="d-flex flex-column ga-2">
                <v-card
                  v-for="s in exploredSchedules"
                  :key="s.id"
                  variant="flat"
                  rounded="lg"
                  class="pa-3 border d-flex align-center justify-space-between"
                  :style="{
                    background: wasteSoftBg(s.waste_type),
                    borderLeft: `4px solid ${getWasteType(s.waste_type).color}`,
                  }"
                >
                  <div>
                    <div class="text-body-2 font-weight-bold">{{ dayNames[s.day_of_week] }}</div>
                    <div class="text-caption text-medium-emphasis">
                      {{ s.start_time?.slice(0, 5) }} – {{ s.end_time?.slice(0, 5) }}
                    </div>
                  </div>
                  <v-chip :color="getWasteType(s.waste_type).color" size="small" variant="flat">
                    <v-icon start size="x-small">{{ getWasteType(s.waste_type).icon }}</v-icon>
                    {{ getWasteType(s.waste_type).label }}
                  </v-chip>
                </v-card>
              </div>
            </v-col>

            <v-col cols="12" md="6">
              <div style="height: 300px; border-radius: 12px; overflow: hidden; border: 1px solid rgba(0,0,0,0.12);">
                <div ref="exploreMapEl" style="height: 100%; width: 100%;"></div>
              </div>
            </v-col>
          </v-row>
        </v-card-text>

        <v-card-actions class="px-5 pb-4">
          <v-btn
            v-if="exploredPurokId && exploredPurokId !== authStore.profile?.purok_id"
            color="primary"
            variant="tonal"
            prepend-icon="mdi-home-check"
            :loading="switchingBarangay"
            @click="switchToExploredBarangay"
          >
            Set {{ exploredBarangay?.name }} as My Barangay
          </v-btn>
          <v-spacer />
          <v-btn variant="text" @click="otherRoutesDialogOpen = false">Close</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <!-- Edit My Profile & Home Pin Dialog -->
    <v-dialog v-model="profileDialogOpen" max-width="620" persistent>
      <v-card rounded="xl">
        <v-card-title class="text-h6 bg-primary text-white">My Profile & Home Location</v-card-title>
        <v-card-text class="pt-4">
          <v-form ref="profileFormRef" v-model="profileValid" @submit.prevent="saveProfile">
            <v-text-field v-model="profileForm.full_name" label="Full Name *" :rules="[rules.required]" class="mb-2" />
            <v-row>
              <v-col cols="12" sm="6">
                <v-text-field v-model="profileForm.phone" label="Phone Number" class="mb-2" />
              </v-col>
              <v-col cols="12" sm="6">
                <v-select
                  v-model="profileForm.purok_id"
                  :items="purokOptions"
                  label="Barangay *"
                  item-title="name"
                  item-value="id"
                  :rules="[rules.required]"
                  class="mb-2"
                  @update:modelValue="onProfileBarangayChange"
                />
              </v-col>
            </v-row>

            <v-text-field
              v-model="profileForm.address"
              label="Home Address"
              hint="Enter address and click Find on Map, or click the map below"
              persistent-hint
              class="mb-2"
            />

            <div class="d-flex align-center justify-space-between mb-2">
              <v-btn variant="tonal" color="info" size="small" :loading="geocoding" @click="geocodeProfileAddress">
                <v-icon start size="small">mdi-map-search</v-icon>
                Find on Map
              </v-btn>
              <v-chip v-if="profileForm.lat && profileForm.lng" size="x-small" color="success" variant="tonal">
                {{ profileForm.lat.toFixed(4) }}, {{ profileForm.lng.toFixed(4) }}
              </v-chip>
            </div>

            <div style="height: 240px; border-radius: 12px; overflow: hidden; border: 1px solid rgba(0,0,0,0.12);">
              <div ref="profileMapEl" style="height: 100%; width: 100%;"></div>
            </div>
          </v-form>
        </v-card-text>
        <v-card-actions>
          <v-spacer />
          <v-btn variant="text" @click="profileDialogOpen = false">Cancel</v-btn>
          <v-btn color="primary" variant="flat" :loading="savingProfile" :disabled="!profileValid" @click="saveProfile">
            Save Changes
          </v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>
  </div>
</template>

<script setup>
/**
 * Resident Home — colorful, user-friendly dashboard showing the resident's
 * barangay schedule & route, weather alert, road-following map, profile editor,
 * and an explorer to check other Butuan City routes & times on demand.
 */
import { ref, reactive, computed, onMounted, nextTick, onUnmounted, watch } from 'vue'
import L from 'leaflet'
import { useAuthStore } from '@/stores/auth.js'
import { fetchSchedules } from '@/services/scheduleService.js'
import { fetchPuroks } from '@/services/purokService.js'
import { fetchAnnouncements } from '@/services/announcementService.js'
import { fetchRoutes, fetchRouteWithStops, fetchRoadPath } from '@/services/routeService.js'
import { fetchTodayCollectionLogs } from '@/services/collectionLogService.js'
import { checkWeather } from '@/services/weatherService.js'
import { geocodeAddress } from '@/services/geocodingService.js'
import { useWasteTypeColors } from '@/composables/useWasteTypeColors.js'
import { useSnackbar } from '@/composables/useSnackbar.js'

const authStore = useAuthStore()
const { getWasteType } = useWasteTypeColors()
const { showSnackbar } = useSnackbar()

const dayNames = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday']
const todayDow = new Date().getDay()

const allSchedules = ref([])
const allRoutes = ref([])
const weekSchedules = ref([])
const announcements = ref([])
const purokOptions = ref([])
const todayLogs = ref([])
const activeRouteName = ref('')
const stopCount = ref(0)

const quickBarangayId = ref(null)
const savingQuickBarangay = ref(false)

const weather = reactive({
  rain_expected: false,
  rain_probability: 0,
  current_temp: null,
  current_description: '',
  banner_message: null,
})

const mapEl = ref(null)
let map = null

// Other Routes & Times Explorer modal state
const otherRoutesDialogOpen = ref(false)
const exploredPurokId = ref(null)
const switchingBarangay = ref(false)
const exploreMapEl = ref(null)
let exploreMap = null

// Profile edit dialog state
const profileDialogOpen = ref(false)
const profileFormRef = ref(null)
const profileValid = ref(false)
const savingProfile = ref(false)
const geocoding = ref(false)
const profileMapEl = ref(null)
let profileMap = null
let profileMarker = null

const profileForm = ref({
  full_name: '',
  phone: '',
  purok_id: null,
  address: '',
  lat: null,
  lng: null,
})
const rules = { required: (v) => !!v || 'This field is required' }

const firstName = computed(() => {
  const full = authStore.profile?.full_name?.trim()
  if (!full) return 'Resident'
  return full.split(' ')[0]
})

const greeting = computed(() => {
  const hr = new Date().getHours()
  if (hr < 12) return 'Good morning'
  if (hr < 18) return 'Good afternoon'
  return 'Good evening'
})

const todayLabel = computed(() =>
  new Date().toLocaleDateString('en-PH', {
    weekday: 'long',
    year: 'numeric',
    month: 'long',
    day: 'numeric',
  })
)

const orderedWeekSchedules = computed(() =>
  [...weekSchedules.value].sort((a, b) => {
    const aDiff = (a.day_of_week - todayDow + 7) % 7
    const bDiff = (b.day_of_week - todayDow + 7) % 7
    return aDiff - bDiff
  })
)

const nextSchedule = computed(() => {
  if (weekSchedules.value.length === 0) return null
  const now = new Date()
  const nowTime = now.toTimeString().slice(0, 5)
  const sorted = [...weekSchedules.value].sort((a, b) => {
    const aDiff = (a.day_of_week - todayDow + 7) % 7 || 7
    const bDiff = (b.day_of_week - todayDow + 7) % 7 || 7
    return aDiff - bDiff
  })
  return (
    orderedWeekSchedules.value.find((s) => {
      const diff = (s.day_of_week - todayDow + 7) % 7
      return diff > 0 || (diff === 0 && s.end_time?.slice(0, 5) >= nowTime)
    }) || sorted[0]
  )
})

const nextDayLabel = computed(() => {
  if (!nextSchedule.value) return ''
  const diff = (nextSchedule.value.day_of_week - todayDow + 7) % 7
  if (diff === 0) return 'Today'
  if (diff === 1) return 'Tomorrow'
  return dayNames[nextSchedule.value.day_of_week]
})

const todayStatus = computed(() => {
  if (!nextSchedule.value) return null
  return todayLogs.value.find((l) => l.schedule_id === nextSchedule.value.id)?.status || null
})

const todayStatusColor = computed(() =>
  ({ completed: 'success', delayed: 'warning', skipped: 'error' }[todayStatus.value] || 'white')
)

const todayStatusLabel = computed(() =>
  ({ completed: 'Done Today', delayed: 'Delayed Today', skipped: 'Skipped Today' }[todayStatus.value] || 'Scheduled Today')
)

const exploredBarangay = computed(() =>
  purokOptions.value.find((p) => p.id === exploredPurokId.value) || null
)

const exploredRoute = computed(() =>
  allRoutes.value.find((r) => r.purok_id === exploredPurokId.value) || null
)

const exploredSchedules = computed(() =>
  allSchedules.value
    .filter((s) => s.active && s.route?.purok_id === exploredPurokId.value)
    .sort((a, b) => ((a.day_of_week - todayDow + 7) % 7) - ((b.day_of_week - todayDow + 7) % 7))
)

function wasteSoftBg(wasteType) {
  return (
    {
      biodegradable: 'rgba(76, 175, 80, 0.10)',
      non_biodegradable: 'rgba(255, 152, 0, 0.11)',
      recyclable: 'rgba(33, 150, 243, 0.10)',
      residual: 'rgba(244, 67, 54, 0.10)',
    }[wasteType] || 'rgba(0, 137, 123, 0.08)'
  )
}

function segregationTip(wasteType) {
  return (
    {
      biodegradable: 'Use a Green bag for food scraps, peelings, and garden waste.',
      non_biodegradable: 'Use an Orange/Yellow bag for wrappers, sachets, and non-recyclables.',
      recyclable: 'Use a Blue bag for clean bottles, cans, cardboard, and paper.',
      residual: 'Use a Red bag for sanitary and non-reusable household waste.',
    }[wasteType] || 'Please tie your garbage bags securely before 6:00 AM.'
  )
}

async function loadResidentData() {
  try {
    const [{ data: schedulesData }, { data: routesData }, logs] = await Promise.all([
      fetchSchedules({ perPage: 100 }),
      fetchRoutes({ perPage: 100 }),
      fetchTodayCollectionLogs(),
    ])
    allSchedules.value = schedulesData
    allRoutes.value = routesData
    todayLogs.value = logs

    const purokId = authStore.profile?.purok_id
    if (!purokId) {
      weekSchedules.value = []
      activeRouteName.value = ''
      stopCount.value = 0
      return
    }

    weekSchedules.value = schedulesData.filter((s) => s.active && s.route?.purok_id === purokId)
    activeRouteName.value = weekSchedules.value[0]?.route?.name || ''
  } catch (_) {}
}

function destroyMap() {
  if (map) {
    map.remove()
    map = null
  }
}

async function renderRouteOnMap(targetMap, routeId, homeProfile = null) {
  const boundsPoints = []

  if (homeProfile?.lat && homeProfile?.lng) {
    L.marker([homeProfile.lat, homeProfile.lng])
      .addTo(targetMap)
      .bindPopup('<strong>Your Home</strong>')
    boundsPoints.push([homeProfile.lat, homeProfile.lng])
  }

  if (routeId) {
    try {
      const route = await fetchRouteWithStops(routeId)
      if (route?.route_stops?.length > 0) {
        const roadPath = await fetchRoadPath(route.route_stops)
        L.polyline(roadPath, { color: route.color || '#4CAF50', weight: 5, opacity: 0.85 }).addTo(targetMap)
        route.route_stops.forEach((s, idx) => {
          L.circleMarker([s.lat, s.lng], {
            radius: 7,
            color: route.color || '#4CAF50',
            fillColor: '#ffffff',
            fillOpacity: 1,
            weight: 3,
          })
            .addTo(targetMap)
            .bindTooltip(`${idx + 1}. ${s.label}`)
          boundsPoints.push([s.lat, s.lng])
        })
      }
      return { route, boundsPoints }
    } catch (_) {}
  }

  return { route: null, boundsPoints }
}

async function initMap() {
  await nextTick()
  if (!mapEl.value) return
  destroyMap()

  const lat = authStore.profile?.lat || 8.9475
  const lng = authStore.profile?.lng || 125.5406

  map = L.map(mapEl.value).setView([lat, lng], 15)
  L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
    attribution: '&copy; OpenStreetMap',
    maxZoom: 19,
  }).addTo(map)

  const routeId = weekSchedules.value[0]?.route_id || allRoutes.value.find((r) => r.purok_id === authStore.profile?.purok_id)?.id
  const { route, boundsPoints } = await renderRouteOnMap(map, routeId, authStore.profile)
  if (route) {
    activeRouteName.value = route.name || activeRouteName.value
    stopCount.value = route.route_stops?.length || 0
  }

  if (boundsPoints.length > 0) {
    map.fitBounds(L.latLngBounds(boundsPoints).pad(0.25))
  }
}

function destroyExploreMap() {
  if (exploreMap) {
    exploreMap.remove()
    exploreMap = null
  }
}

async function initExploreMap() {
  await nextTick()
  if (!exploreMapEl.value) return
  destroyExploreMap()

  const brgy = exploredBarangay.value
  const lat = brgy?.center_lat || 8.9475
  const lng = brgy?.center_lng || 125.5406

  exploreMap = L.map(exploreMapEl.value).setView([lat, lng], 15)
  L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
    attribution: '&copy; OpenStreetMap',
    maxZoom: 19,
  }).addTo(exploreMap)

  const { boundsPoints } = await renderRouteOnMap(exploreMap, exploredRoute.value?.id, null)
  if (boundsPoints.length > 0) {
    exploreMap.fitBounds(L.latLngBounds(boundsPoints).pad(0.25))
  }
  setTimeout(() => exploreMap?.invalidateSize(), 100)
}

function openOtherRoutesDialog() {
  const other = purokOptions.value.find((p) => p.id !== authStore.profile?.purok_id) || purokOptions.value[0]
  exploredPurokId.value = authStore.profile?.purok_id || other?.id || null
  otherRoutesDialogOpen.value = true
}

async function selectExploredBarangay(purokId) {
  exploredPurokId.value = purokId
  await initExploreMap()
}

watch(otherRoutesDialogOpen, async (open) => {
  if (open) {
    await nextTick()
    await nextTick()
    setTimeout(initExploreMap, 150)
  } else {
    destroyExploreMap()
  }
})

async function switchToExploredBarangay() {
  if (!exploredPurokId.value) return
  switchingBarangay.value = true
  try {
    const chosen = exploredBarangay.value
    await authStore.updateProfile({
      purok_id: chosen.id,
      lat: chosen.center_lat ?? authStore.profile?.lat,
      lng: chosen.center_lng ?? authStore.profile?.lng,
    })
    otherRoutesDialogOpen.value = false
    showSnackbar(`Switched to ${chosen.name}`)
    await loadResidentData()
    await initMap()
  } catch (err) {
    showSnackbar(err.message, 'error')
  } finally {
    switchingBarangay.value = false
  }
}

async function saveQuickBarangay() {
  if (!quickBarangayId.value) return
  savingQuickBarangay.value = true
  try {
    const chosen = purokOptions.value.find((p) => p.id === quickBarangayId.value)
    await authStore.updateProfile({
      purok_id: quickBarangayId.value,
      lat: authStore.profile?.lat || chosen?.center_lat || null,
      lng: authStore.profile?.lng || chosen?.center_lng || null,
    })
    showSnackbar('Barangay saved!')
    await loadResidentData()
    await initMap()
  } catch (err) {
    showSnackbar(err.message, 'error')
  } finally {
    savingQuickBarangay.value = false
  }
}

function openProfileDialog() {
  const p = authStore.profile || {}
  profileForm.value = {
    full_name: p.full_name || '',
    phone: p.phone || '',
    purok_id: p.purok_id || null,
    address: p.address || '',
    lat: p.lat ?? null,
    lng: p.lng ?? null,
  }
  profileDialogOpen.value = true
}

function setProfileMarker(latVal, lngVal, zoom = null) {
  if (!profileMap) return
  if (profileMarker) profileMap.removeLayer(profileMarker)
  profileMarker = L.marker([latVal, lngVal], { draggable: true }).addTo(profileMap)
  profileMarker.on('dragend', (e) => {
    const pos = e.target.getLatLng()
    profileForm.value.lat = Number(pos.lat.toFixed(6))
    profileForm.value.lng = Number(pos.lng.toFixed(6))
  })
  if (zoom) profileMap.setView([latVal, lngVal], zoom)
}

function destroyProfileMap() {
  if (profileMap) {
    profileMap.remove()
    profileMap = null
    profileMarker = null
  }
}

function initProfileMap() {
  if (!profileMapEl.value || profileMap) return
  const selected = purokOptions.value.find((p) => p.id === profileForm.value.purok_id)
  const latVal = profileForm.value.lat || selected?.center_lat || 8.9475
  const lngVal = profileForm.value.lng || selected?.center_lng || 125.5406

  profileMap = L.map(profileMapEl.value).setView([latVal, lngVal], 15)
  L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
    attribution: '&copy; OpenStreetMap',
    maxZoom: 19,
  }).addTo(profileMap)

  if (profileForm.value.lat && profileForm.value.lng) {
    setProfileMarker(profileForm.value.lat, profileForm.value.lng)
  }

  profileMap.on('click', (e) => {
    profileForm.value.lat = Number(e.latlng.lat.toFixed(6))
    profileForm.value.lng = Number(e.latlng.lng.toFixed(6))
    setProfileMarker(profileForm.value.lat, profileForm.value.lng)
  })

  setTimeout(() => profileMap?.invalidateSize(), 100)
}

watch(profileDialogOpen, async (open) => {
  if (open) {
    await nextTick()
    await nextTick()
    setTimeout(initProfileMap, 150)
  } else {
    destroyProfileMap()
  }
})

function onProfileBarangayChange(id) {
  const chosen = purokOptions.value.find((p) => p.id === id)
  if (chosen?.center_lat && chosen?.center_lng && profileMap) {
    profileMap.setView([chosen.center_lat, chosen.center_lng], 15)
  }
}

async function geocodeProfileAddress() {
  const barangayName = purokOptions.value.find((p) => p.id === profileForm.value.purok_id)?.name || ''
  const queryText = [profileForm.value.address, barangayName, 'Butuan City'].filter(Boolean).join(', ')
  if (!queryText.trim()) return

  geocoding.value = true
  try {
    const result = await geocodeAddress(queryText)
    if (!result) {
      showSnackbar('Address not found — click the map to pin manually', 'warning')
      return
    }
    profileForm.value.lat = Number(result.lat.toFixed(6))
    profileForm.value.lng = Number(result.lng.toFixed(6))
    setProfileMarker(profileForm.value.lat, profileForm.value.lng, 16)
    showSnackbar('Location pinned on map', 'info')
  } catch (err) {
    showSnackbar(err.message, 'error')
  } finally {
    geocoding.value = false
  }
}

async function saveProfile() {
  const { valid: ok } = await profileFormRef.value.validate()
  if (!ok) return
  savingProfile.value = true
  try {
    await authStore.updateProfile({
      full_name: profileForm.value.full_name,
      phone: profileForm.value.phone || null,
      purok_id: profileForm.value.purok_id,
      address: profileForm.value.address || null,
      lat: profileForm.value.lat,
      lng: profileForm.value.lng,
    })
    profileDialogOpen.value = false
    showSnackbar('Profile & home location saved permanently')
    await loadResidentData()
    await initMap()
  } catch (err) {
    showSnackbar(err.message, 'error')
  } finally {
    savingProfile.value = false
  }
}

onMounted(async () => {
  try {
    const { data } = await fetchPuroks({ perPage: 100 })
    purokOptions.value = data
  } catch (_) {}

  try {
    const w = await checkWeather()
    Object.assign(weather, w)
  } catch (_) {}

  await loadResidentData()

  try {
    const { data } = await fetchAnnouncements({ perPage: 4 })
    const userPurokId = authStore.profile?.purok_id
    announcements.value = data.filter((a) => !a.purok_id || !userPurokId || a.purok_id === userPurokId)
  } catch (_) {}

  await initMap()
})

onUnmounted(() => {
  destroyMap()
  destroyExploreMap()
  destroyProfileMap()
})
</script>

<style scoped>
.resident-shell {
  background: linear-gradient(180deg, rgba(0, 137, 123, 0.08) 0%, rgba(67, 160, 71, 0.06) 55%, rgba(33, 150, 243, 0.05) 100%);
}

.resident-hero {
  background: linear-gradient(135deg, #00796B 0%, #2E7D32 55%, #43A047 100%);
}

.schedule-day-card {
  transition: transform 0.15s ease, box-shadow 0.15s ease;
}

.schedule-day-card:hover {
  transform: translateY(-2px);
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.08);
}
</style>
