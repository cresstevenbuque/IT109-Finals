<template>
  <v-dialog :modelValue="modelValue" @update:modelValue="$emit('update:modelValue', $event)" max-width="600" persistent>
    <v-card>
      <v-card-title class="text-h6">{{ isEdit ? 'Edit Resident' : 'Add Resident' }}</v-card-title>
      <v-card-text>
        <v-form ref="formRef" v-model="valid" @submit.prevent="handleSave">
          <v-text-field v-model="form.full_name" label="Full Name *" :rules="[rules.required]" class="mb-2" />
          <v-text-field
            v-if="!isEdit"
            v-model="form.email"
            label="Email (optional)"
            type="email"
            hint="Leave blank to auto-generate a resident account email (default password: Resident123!)"
            persistent-hint
            class="mb-2"
          />
          <v-text-field v-model="form.phone" label="Phone" class="mb-2" />
          <v-select
            v-model="form.purok_id"
            :items="puroks"
            label="Barangay"
            item-title="name"
            item-value="id"
            clearable
            class="mb-2"
            @update:modelValue="centerOnBarangayIfUnpinned"
          />
          <v-text-field v-model="form.address" label="Address" hint="Enter address then click Geocode, or place pin on map" persistent-hint class="mb-1" />

          <v-btn variant="tonal" color="info" size="small" :loading="geocoding" @click="handleGeocode" class="mb-4">
            <v-icon start size="small">mdi-map-search</v-icon> Geocode Address
          </v-btn>

          <v-alert v-if="geocodeError" type="warning" density="compact" variant="tonal" class="mb-3">
            {{ geocodeError }} — Place the pin manually on the map below.
          </v-alert>

          <!-- Mini map for pin placement -->
          <div class="mb-3" style="height: 250px; border-radius: 12px; overflow: hidden; border: 1px solid rgba(0,0,0,0.12);">
            <div ref="mapEl" style="height: 100%; width: 100%;"></div>
          </div>

          <v-row>
            <v-col cols="6"><v-text-field v-model.number="form.lat" label="Latitude" type="number" step="0.0001" readonly /></v-col>
            <v-col cols="6"><v-text-field v-model.number="form.lng" label="Longitude" type="number" step="0.0001" readonly /></v-col>
          </v-row>
        </v-form>
      </v-card-text>
      <v-card-actions>
        <v-spacer />
        <v-btn variant="text" @click="$emit('update:modelValue', false)">Cancel</v-btn>
        <v-btn color="primary" variant="flat" :loading="saving" :disabled="!valid" @click="handleSave">
          {{ isEdit ? 'Update' : 'Create' }}
        </v-btn>
      </v-card-actions>
    </v-card>
  </v-dialog>
</template>

<script setup>
import { ref, computed, watch, nextTick, onUnmounted } from 'vue'
import L from 'leaflet'
import { createResident, updateResident } from '@/services/residentService.js'
import { geocodeAddress } from '@/services/geocodingService.js'
import { useSnackbar } from '@/composables/useSnackbar.js'

const props = defineProps({ modelValue: Boolean, resident: Object, puroks: Array })
const emit = defineEmits(['update:modelValue', 'saved'])
const { showSnackbar } = useSnackbar()

const formRef = ref(null)
const mapEl = ref(null)
const valid = ref(false)
const saving = ref(false)
const geocoding = ref(false)
const geocodeError = ref('')
const rules = { required: (v) => !!v || 'Required' }

const isEdit = computed(() => !!props.resident?.id)
const form = ref({ full_name: '', email: '', phone: '', address: '', purok_id: null, lat: null, lng: null })

let map = null
let marker = null

function resetForm(val) {
  form.value = val
    ? {
        full_name: val.full_name || '',
        email: '',
        phone: val.phone || '',
        address: val.address || '',
        purok_id: val.purok_id || null,
        lat: val.lat ?? null,
        lng: val.lng ?? null,
      }
    : { full_name: '', email: '', phone: '', address: '', purok_id: null, lat: null, lng: null }
  geocodeError.value = ''
}

watch(() => props.resident, resetForm, { immediate: true })

function destroyMap() {
  if (map) {
    map.remove()
    map = null
    marker = null
  }
}

watch(() => props.modelValue, async (open) => {
  if (open) {
    resetForm(props.resident)
    await nextTick()
    await nextTick()
    setTimeout(initMap, 200)
  } else {
    destroyMap()
  }
})

function setMarker(lat, lng) {
  if (!map) return
  if (marker) map.removeLayer(marker)
  marker = L.marker([lat, lng], { draggable: true }).addTo(map)
  marker.on('dragend', (e) => {
    const pos = e.target.getLatLng()
    form.value.lat = Number(pos.lat.toFixed(6))
    form.value.lng = Number(pos.lng.toFixed(6))
  })
}

function initMap() {
  if (!mapEl.value || map) return

  const selectedPurok = props.puroks?.find((p) => p.id === form.value.purok_id)
  const lat = form.value.lat || selectedPurok?.center_lat || 8.9475
  const lng = form.value.lng || selectedPurok?.center_lng || 125.5406

  map = L.map(mapEl.value).setView([lat, lng], 15)
  L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
    attribution: '&copy; OpenStreetMap', maxZoom: 19,
  }).addTo(map)

  if (form.value.lat && form.value.lng) {
    setMarker(form.value.lat, form.value.lng)
  }

  map.on('click', (e) => {
    form.value.lat = Number(e.latlng.lat.toFixed(6))
    form.value.lng = Number(e.latlng.lng.toFixed(6))
    setMarker(form.value.lat, form.value.lng)
  })

  setTimeout(() => map?.invalidateSize(), 100)
}

function centerOnBarangayIfUnpinned() {
  if (!map || (form.value.lat && form.value.lng)) return
  const selectedPurok = props.puroks?.find((p) => p.id === form.value.purok_id)
  if (selectedPurok?.center_lat && selectedPurok?.center_lng) {
    map.setView([selectedPurok.center_lat, selectedPurok.center_lng], 15)
  }
}

async function handleGeocode() {
  if (!form.value.address) { geocodeError.value = 'Enter an address first'; return }
  geocoding.value = true
  geocodeError.value = ''
  try {
    const result = await geocodeAddress(form.value.address)
    if (!result) { geocodeError.value = 'Address not found'; return }
    form.value.lat = Number(result.lat.toFixed(6))
    form.value.lng = Number(result.lng.toFixed(6))
    if (map) {
      map.setView([form.value.lat, form.value.lng], 16)
      setMarker(form.value.lat, form.value.lng)
    }
    showSnackbar('Address geocoded successfully', 'info')
  } catch (err) { geocodeError.value = err.message }
  finally { geocoding.value = false }
}

async function handleSave() {
  const { valid: ok } = await formRef.value.validate()
  if (!ok) return
  saving.value = true
  try {
    if (isEdit.value) {
      const { email, ...updates } = form.value
      await updateResident(props.resident.id, updates)
      showSnackbar('Resident updated')
    } else {
      await createResident(form.value)
      showSnackbar('Resident added successfully')
    }
    emit('saved')
  } catch (err) { showSnackbar(err.message, 'error') }
  finally { saving.value = false }
}

onUnmounted(destroyMap)
</script>
