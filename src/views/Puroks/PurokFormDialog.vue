<template>
  <v-dialog :modelValue="modelValue" @update:modelValue="$emit('update:modelValue', $event)" max-width="640" persistent>
    <v-card>
      <v-card-title class="text-h6">
        {{ isEdit ? 'Edit Barangay' : 'Add Barangay' }}
      </v-card-title>

      <v-card-text>
        <v-form ref="formRef" v-model="valid" @submit.prevent="handleSave">
          <v-text-field
            v-model="form.name"
            label="Barangay Name *"
            hint="e.g. Barangay Libertad (Butuan City)"
            persistent-hint
            :rules="[rules.required]"
            class="mb-2"
          />

          <v-btn
            variant="tonal"
            color="info"
            size="small"
            :loading="geocoding"
            @click="handleLocateBarangay"
            class="mb-3"
          >
            <v-icon start size="small">mdi-map-search</v-icon>
            Locate Barangay on Map
          </v-btn>

          <v-alert v-if="geocodeError" type="warning" density="compact" variant="tonal" class="mb-3">
            {{ geocodeError }} — Click directly on the map below to place the pin.
          </v-alert>

          <v-textarea
            v-model="form.description"
            label="Description"
            rows="2"
            class="mb-3"
          />

          <div class="text-caption text-medium-emphasis mb-1">
            Click on the map (or drag the marker) to set the barangay center coordinates
          </div>
          <div class="mb-3" style="height: 260px; border-radius: 12px; overflow: hidden; border: 1px solid rgba(0,0,0,0.12);">
            <div ref="mapEl" style="height: 100%; width: 100%;"></div>
          </div>

          <v-row>
            <v-col cols="6">
              <v-text-field
                v-model.number="form.center_lat"
                label="Center Latitude"
                type="number"
                step="0.0001"
                hint="e.g. 8.9475"
                persistent-hint
                @update:modelValue="syncMarkerFromInputs"
              />
            </v-col>
            <v-col cols="6">
              <v-text-field
                v-model.number="form.center_lng"
                label="Center Longitude"
                type="number"
                step="0.0001"
                hint="e.g. 125.5406"
                persistent-hint
                @update:modelValue="syncMarkerFromInputs"
              />
            </v-col>
          </v-row>

          <!-- Editable residents assigned to this barangay -->
          <div v-if="isEdit" class="mt-4">
            <v-divider class="mb-3" />
            <div class="d-flex align-center justify-space-between mb-2">
              <span class="text-subtitle-2 font-weight-bold">
                Residents in {{ form.name || 'Barangay' }} ({{ barangayResidents.length }})
              </span>
              <v-progress-circular v-if="loadingResidents" indeterminate size="18" width="2" />
            </div>

            <div v-if="!loadingResidents && barangayResidents.length === 0" class="text-caption text-medium-emphasis py-2">
              No residents assigned to this barangay yet.
            </div>

            <v-list v-else density="compact" class="pa-0 border rounded-lg" style="max-height: 180px; overflow-y: auto;">
              <v-list-item
                v-for="res in barangayResidents"
                :key="res.id"
                :title="res.full_name || 'Unnamed Resident'"
                :subtitle="[res.phone, res.address].filter(Boolean).join(' • ') || 'No contact/address set'"
              >
                <template #append>
                  <v-btn
                    icon
                    size="x-small"
                    variant="text"
                    color="primary"
                    title="Edit Resident"
                    @click="openEditResident(res)"
                  >
                    <v-icon size="small">mdi-pencil</v-icon>
                  </v-btn>
                </template>
              </v-list-item>
            </v-list>
          </div>
        </v-form>
      </v-card-text>

      <v-card-actions>
        <v-spacer />
        <v-btn variant="text" @click="$emit('update:modelValue', false)">Cancel</v-btn>
        <v-btn
          color="primary"
          variant="flat"
          :loading="saving"
          :disabled="!valid"
          @click="handleSave"
        >
          {{ isEdit ? 'Update' : 'Create' }}
        </v-btn>
      </v-card-actions>
    </v-card>

    <ResidentFormDialog
      v-model="residentDialogOpen"
      :resident="selectedResident"
      :puroks="puroks"
      @saved="loadBarangayResidents"
    />
  </v-dialog>
</template>

<script setup>
/**
 * Purok (Barangay) create/edit form dialog with interactive Leaflet + OpenStreetMap picker.
 */
import { ref, computed, watch, nextTick, onUnmounted } from 'vue'
import L from 'leaflet'
import { createPurok, updatePurok } from '@/services/purokService.js'
import { fetchResidents } from '@/services/residentService.js'
import { geocodeAddress } from '@/services/geocodingService.js'
import { useSnackbar } from '@/composables/useSnackbar.js'
import ResidentFormDialog from '@/views/Residents/ResidentFormDialog.vue'

const BUTUAN_LAT = 8.9475
const BUTUAN_LNG = 125.5406

const props = defineProps({
  modelValue: Boolean,
  purok: Object,
  puroks: {
    type: Array,
    default: () => [],
  },
})

const emit = defineEmits(['update:modelValue', 'saved'])

const { showSnackbar } = useSnackbar()
const formRef = ref(null)
const mapEl = ref(null)
const valid = ref(false)
const saving = ref(false)
const geocoding = ref(false)
const geocodeError = ref('')
const barangayResidents = ref([])
const loadingResidents = ref(false)
const residentDialogOpen = ref(false)
const selectedResident = ref(null)

const isEdit = computed(() => !!props.purok?.id)

const form = ref({
  name: '',
  description: '',
  center_lat: null,
  center_lng: null,
})

const rules = {
  required: (v) => !!v || 'This field is required',
}

let map = null
let marker = null

function resetForm(val) {
  if (val) {
    form.value = {
      name: val.name || '',
      description: val.description || '',
      center_lat: val.center_lat ?? null,
      center_lng: val.center_lng ?? null,
    }
  } else {
    form.value = { name: '', description: '', center_lat: null, center_lng: null }
  }
  geocodeError.value = ''
}

watch(() => props.purok, (val) => {
  resetForm(val)
}, { immediate: true })

watch(() => props.modelValue, async (open) => {
  if (open) {
    resetForm(props.purok)
    if (props.purok?.id) {
      loadBarangayResidents()
    } else {
      barangayResidents.value = []
    }
    await nextTick()
    await nextTick()
    setTimeout(initMap, 200)
  } else {
    destroyMap()
  }
})

async function loadBarangayResidents() {
  if (!props.purok?.id) return
  loadingResidents.value = true
  try {
    const { data } = await fetchResidents({ purokId: props.purok.id, perPage: 50 })
    barangayResidents.value = data
  } catch (err) {
    console.error('Failed to load residents:', err)
  } finally {
    loadingResidents.value = false
  }
}

function openEditResident(resident) {
  selectedResident.value = { ...resident }
  residentDialogOpen.value = true
}

function setMarker(lat, lng, zoom = null) {
  if (!map) return
  if (marker) map.removeLayer(marker)
  marker = L.marker([lat, lng], { draggable: true }).addTo(map)
  marker.on('dragend', (e) => {
    const pos = e.target.getLatLng()
    form.value.center_lat = Number(pos.lat.toFixed(6))
    form.value.center_lng = Number(pos.lng.toFixed(6))
  })
  if (zoom) {
    map.setView([lat, lng], zoom)
  }
}

function initMap() {
  if (!mapEl.value || map) return

  const hasCoords = Number.isFinite(form.value.center_lat) && Number.isFinite(form.value.center_lng)
  const lat = hasCoords ? form.value.center_lat : BUTUAN_LAT
  const lng = hasCoords ? form.value.center_lng : BUTUAN_LNG

  map = L.map(mapEl.value).setView([lat, lng], hasCoords ? 15 : 13)
  L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
    attribution: '&copy; OpenStreetMap',
    maxZoom: 19,
  }).addTo(map)

  if (hasCoords) {
    setMarker(lat, lng)
  }

  map.on('click', (e) => {
    const clickedLat = Number(e.latlng.lat.toFixed(6))
    const clickedLng = Number(e.latlng.lng.toFixed(6))
    form.value.center_lat = clickedLat
    form.value.center_lng = clickedLng
    setMarker(clickedLat, clickedLng)
  })

  setTimeout(() => map?.invalidateSize(), 100)
}

function destroyMap() {
  if (map) {
    map.remove()
    map = null
    marker = null
  }
}

function syncMarkerFromInputs() {
  if (!map) return
  const lat = Number(form.value.center_lat)
  const lng = Number(form.value.center_lng)
  if (Number.isFinite(lat) && Number.isFinite(lng) && lat !== 0 && lng !== 0) {
    setMarker(lat, lng, 15)
  }
}

async function handleLocateBarangay() {
  if (!form.value.name || !form.value.name.trim()) {
    geocodeError.value = 'Enter a barangay name first'
    return
  }
  geocoding.value = true
  geocodeError.value = ''
  try {
    const query = form.value.name.toLowerCase().includes('butuan')
      ? form.value.name
      : `${form.value.name}, Butuan City`
    const result = await geocodeAddress(query)
    if (!result) {
      geocodeError.value = 'Location not found via Nominatim'
      return
    }
    form.value.center_lat = Number(result.lat.toFixed(6))
    form.value.center_lng = Number(result.lng.toFixed(6))
    setMarker(form.value.center_lat, form.value.center_lng, 15)
    showSnackbar('Barangay located on map', 'info')
  } catch (err) {
    geocodeError.value = err.message
  } finally {
    geocoding.value = false
  }
}

async function handleSave() {
  const { valid: isValid } = await formRef.value.validate()
  if (!isValid) return

  saving.value = true
  try {
    const payload = {
      name: form.value.name,
      description: form.value.description,
      center_lat: Number.isFinite(Number(form.value.center_lat)) && form.value.center_lat !== '' ? Number(form.value.center_lat) : null,
      center_lng: Number.isFinite(Number(form.value.center_lng)) && form.value.center_lng !== '' ? Number(form.value.center_lng) : null,
    }
    if (isEdit.value) {
      await updatePurok(props.purok.id, payload)
      showSnackbar('Barangay updated successfully')
    } else {
      const created = await createPurok(payload)
      const plate = created?.autoSetup?.truck?.plate_no
      const routeName = created?.autoSetup?.route?.name
      showSnackbar(
        plate && routeName
          ? `Barangay created with truck ${plate}, ${routeName}, and weekly schedules!`
          : 'Barangay created successfully'
      )
    }
    emit('saved')
  } catch (err) {
    showSnackbar(err.message, 'error')
  } finally {
    saving.value = false
  }
}

onUnmounted(destroyMap)
</script>
