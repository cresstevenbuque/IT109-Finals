<template>
  <v-app>
    <v-main class="register-bg d-flex align-center justify-center py-6" style="min-height: 100vh;">
      <v-container fluid class="d-flex align-center justify-center">
        <v-card
          max-width="920"
          width="100%"
          class="pa-6 mx-auto"
          elevation="8"
          rounded="xl"
        >
          <!-- Header -->
          <div class="text-center mb-5">
            <v-avatar color="primary" size="56" class="mb-3">
              <v-icon color="white" size="32">mdi-account-plus</v-icon>
            </v-avatar>
            <h1 class="text-h5 font-weight-bold text-primary">Create Resident Account</h1>
            <p class="text-body-2 text-medium-emphasis mt-1">
              Set your name, Butuan City barangay, and home pin so your schedule & map are ready immediately
            </p>
          </div>

          <!-- Register Form -->
          <v-form ref="formRef" v-model="valid" @submit.prevent="handleRegister" lazy-validation>
            <v-row>
              <!-- Left: Account & Contact Info -->
              <v-col cols="12" md="6">
                <v-text-field
                  v-model="fullName"
                  label="Full Name *"
                  prepend-inner-icon="mdi-account-outline"
                  :rules="[rules.required]"
                  :disabled="loading"
                  class="mb-1"
                />

                <v-text-field
                  v-model="email"
                  label="Email Address *"
                  type="email"
                  prepend-inner-icon="mdi-email-outline"
                  :rules="[rules.required, rules.email]"
                  :disabled="loading"
                  class="mb-1"
                />

                <v-text-field
                  v-model="phone"
                  label="Phone Number (e.g. 09171234567)"
                  prepend-inner-icon="mdi-phone-outline"
                  :rules="[rules.phone]"
                  :disabled="loading"
                  class="mb-1"
                />

                <v-select
                  v-model="purokId"
                  :items="purokOptions"
                  label="Barangay *"
                  prepend-inner-icon="mdi-map-marker-radius"
                  item-title="name"
                  item-value="id"
                  :rules="[rules.required]"
                  :disabled="loading"
                  class="mb-1"
                  @update:modelValue="onBarangayChange"
                />

                <v-text-field
                  v-model="password"
                  label="Password *"
                  :type="showPassword ? 'text' : 'password'"
                  prepend-inner-icon="mdi-lock-outline"
                  :append-inner-icon="showPassword ? 'mdi-eye-off' : 'mdi-eye'"
                  @click:append-inner="showPassword = !showPassword"
                  :rules="[rules.required, rules.minLength]"
                  :disabled="loading"
                  class="mb-1"
                />

                <v-text-field
                  v-model="confirmPassword"
                  label="Confirm Password *"
                  :type="showPassword ? 'text' : 'password'"
                  prepend-inner-icon="mdi-lock-check-outline"
                  :rules="[rules.required, rules.matchPassword]"
                  :disabled="loading"
                  class="mb-2"
                />
              </v-col>

              <!-- Right: Address & Interactive Map Pin -->
              <v-col cols="12" md="6">
                <v-text-field
                  v-model="address"
                  label="Home Address (Street / Purok)"
                  prepend-inner-icon="mdi-home-map-marker"
                  hint="Type your address and click Find on Map, or click the map below"
                  persistent-hint
                  :disabled="loading"
                  class="mb-2"
                />

                <div class="d-flex align-center justify-space-between mb-2">
                  <v-btn
                    variant="tonal"
                    color="info"
                    size="small"
                    :loading="geocoding"
                    :disabled="loading"
                    @click="handleGeocode"
                  >
                    <v-icon start size="small">mdi-map-search</v-icon>
                    Find on Map
                  </v-btn>

                  <v-chip v-if="lat && lng" size="x-small" color="success" variant="tonal">
                    <v-icon start size="x-small">mdi-map-marker-check</v-icon>
                    Pinned: {{ lat.toFixed(4) }}, {{ lng.toFixed(4) }}
                  </v-chip>
                  <span v-else class="text-caption text-medium-emphasis">Click map to pin home</span>
                </div>

                <v-alert v-if="geocodeError" type="warning" density="compact" variant="tonal" class="mb-2">
                  {{ geocodeError }} — Click directly on the map to pin.
                </v-alert>

                <div style="height: 290px; border-radius: 12px; overflow: hidden; border: 1px solid rgba(0,0,0,0.14);">
                  <div ref="mapEl" style="height: 100%; width: 100%;"></div>
                </div>
              </v-col>
            </v-row>

            <!-- Error alert -->
            <v-alert
              v-if="errorMessage"
              type="error"
              variant="tonal"
              density="compact"
              class="mt-2 mb-4"
              closable
              @click:close="errorMessage = ''"
            >
              {{ errorMessage }}
            </v-alert>

            <v-btn
              type="submit"
              color="primary"
              size="large"
              block
              :loading="loading"
              :disabled="!valid"
              class="mt-3 mb-4"
            >
              Create Account & Save Location
            </v-btn>
          </v-form>

          <v-divider class="mb-4" />

          <p class="text-center text-body-2">
            Already have an account?
            <router-link to="/login" class="text-primary font-weight-medium text-decoration-none">
              Sign in
            </router-link>
          </p>
        </v-card>
      </v-container>
    </v-main>
  </v-app>
</template>

<script setup>
/**
 * Registration page — creates a new resident account via Supabase Auth
 * and permanently stores full name, phone, barangay, address, and map coordinates.
 */
import { ref, onMounted, onUnmounted, nextTick } from 'vue'
import { useRouter } from 'vue-router'
import L from 'leaflet'
import { useAuthStore } from '@/stores/auth.js'
import { fetchPuroks } from '@/services/purokService.js'
import { geocodeAddress } from '@/services/geocodingService.js'
import { useSnackbar } from '@/composables/useSnackbar.js'

const router = useRouter()
const authStore = useAuthStore()
const { showSnackbar } = useSnackbar()

const formRef = ref(null)
const mapEl = ref(null)
const valid = ref(false)
const fullName = ref('')
const email = ref('')
const phone = ref('')
const purokId = ref(null)
const address = ref('')
const lat = ref(null)
const lng = ref(null)
const password = ref('')
const confirmPassword = ref('')
const showPassword = ref(false)
const loading = ref(false)
const geocoding = ref(false)
const geocodeError = ref('')
const errorMessage = ref('')
const purokOptions = ref([])

let map = null
let marker = null

const rules = {
  required: (v) => !!v || 'This field is required',
  email: (v) => /.+@.+\..+/.test(v) || 'Enter a valid email',
  minLength: (v) => (v && v.length >= 6) || 'Password must be at least 6 characters',
  matchPassword: (v) => v === password.value || 'Passwords do not match',
  phone: (v) => !v || /^(09|\+639)\d{9}$/.test(v) || 'Enter a valid PH phone number',
}

function setMarker(newLat, newLng, zoom = null) {
  if (!map) return
  if (marker) map.removeLayer(marker)
  marker = L.marker([newLat, newLng], { draggable: true }).addTo(map)
  marker.on('dragend', (e) => {
    const pos = e.target.getLatLng()
    lat.value = Number(pos.lat.toFixed(6))
    lng.value = Number(pos.lng.toFixed(6))
  })
  if (zoom) map.setView([newLat, newLng], zoom)
}

function initMap() {
  if (!mapEl.value || map) return
  map = L.map(mapEl.value).setView([8.9475, 125.5406], 13)
  L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
    attribution: '&copy; OpenStreetMap',
    maxZoom: 19,
  }).addTo(map)

  map.on('click', (e) => {
    lat.value = Number(e.latlng.lat.toFixed(6))
    lng.value = Number(e.latlng.lng.toFixed(6))
    setMarker(lat.value, lng.value)
  })

  setTimeout(() => map?.invalidateSize(), 150)
}

function onBarangayChange(selectedId) {
  const barangay = purokOptions.value.find((p) => p.id === selectedId)
  if (barangay?.center_lat && barangay?.center_lng && map) {
    map.setView([barangay.center_lat, barangay.center_lng], 15)
    if (!lat.value && !lng.value) {
      lat.value = Number(barangay.center_lat.toFixed(6))
      lng.value = Number(barangay.center_lng.toFixed(6))
      setMarker(lat.value, lng.value)
    }
  }
}

async function handleGeocode() {
  const selectedBarangay = purokOptions.value.find((p) => p.id === purokId.value)?.name || ''
  const queryText = [address.value, selectedBarangay, 'Butuan City'].filter(Boolean).join(', ')
  if (!queryText.trim()) {
    geocodeError.value = 'Enter an address or select a barangay first'
    return
  }

  geocoding.value = true
  geocodeError.value = ''
  try {
    const result = await geocodeAddress(queryText)
    if (!result) {
      geocodeError.value = 'Address not found'
      return
    }
    lat.value = Number(result.lat.toFixed(6))
    lng.value = Number(result.lng.toFixed(6))
    setMarker(lat.value, lng.value, 16)
    showSnackbar('Location found on map', 'info')
  } catch (err) {
    geocodeError.value = err.message
  } finally {
    geocoding.value = false
  }
}

async function handleRegister() {
  const { valid: isValid } = await formRef.value.validate()
  if (!isValid) return

  loading.value = true
  errorMessage.value = ''

  try {
    const data = await authStore.register({
      email: email.value,
      password: password.value,
      fullName: fullName.value,
      role: 'resident',
      phone: phone.value || null,
      address: address.value || null,
      purokId: purokId.value,
      lat: lat.value,
      lng: lng.value,
    })

    if (data?.session) {
      showSnackbar('Account created and saved! Welcome to BasuraTrack.', 'success')
      router.push('/home')
    } else {
      showSnackbar('Account created! Please confirm your email, then sign in.', 'info')
      router.push('/login')
    }
  } catch (err) {
    errorMessage.value = err.message || 'Registration failed. Please try again.'
  } finally {
    loading.value = false
  }
}

onMounted(async () => {
  try {
    const { data } = await fetchPuroks({ perPage: 100 })
    purokOptions.value = data
  } catch (_) {}
  await nextTick()
  initMap()
})

onUnmounted(() => {
  if (map) {
    map.remove()
    map = null
    marker = null
  }
})
</script>

<style scoped>
.register-bg {
  background: linear-gradient(135deg, #00695C 0%, #2E7D32 50%, #00897B 100%);
}
</style>
