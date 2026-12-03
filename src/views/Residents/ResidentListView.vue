<template>
  <div>
    <div class="d-flex align-center justify-space-between mb-6">
      <div>
        <h1 class="text-h4 font-weight-bold">Residents</h1>
        <p class="text-medium-emphasis mt-1">Manage resident profiles and barangay assignments</p>
      </div>
      <div class="d-flex ga-2">
        <v-btn variant="tonal" color="primary" prepend-icon="mdi-download" @click="exportCSV">Export CSV</v-btn>
        <v-btn color="primary" prepend-icon="mdi-plus" @click="openCreate">Add Resident</v-btn>
      </div>
    </div>

    <v-card class="mb-4 pa-4">
      <v-row>
        <v-col cols="12" md="6">
          <v-text-field v-model="search" prepend-inner-icon="mdi-magnify" label="Search residents..." clearable hide-details @update:modelValue="debouncedFetch" />
        </v-col>
        <v-col cols="12" md="6">
          <v-select v-model="purokFilter" :items="purokOptions" label="Filter by Barangay" clearable hide-details item-title="name" item-value="id" @update:modelValue="loadResidents" />
        </v-col>
      </v-row>
    </v-card>

    <v-card>
      <v-data-table-server
        :headers="headers"
        :items="residents"
        :items-length="totalCount"
        :loading="loading"
        :page="page"
        :items-per-page="perPage"
        @update:page="page = $event; loadResidents()"
        @update:items-per-page="perPage = $event; page = 1; loadResidents()"
      >
        <template #item.purok="{ item }">
          {{ item.purok?.name || '—' }}
        </template>
        <template #item.phone="{ item }">
          {{ item.phone || '—' }}
        </template>
        <template #item.coords="{ item }">
          <v-chip
            v-if="item.lat && item.lng"
            size="x-small"
            color="success"
            variant="tonal"
            link
            style="cursor: pointer;"
            title="Click to view location on map"
            @click="openLocationMap(item)"
          >
            <v-icon start size="x-small">mdi-map-marker</v-icon>Pinned
          </v-chip>
          <span v-else class="text-caption text-medium-emphasis">Not set</span>
        </template>
        <template #item.actions="{ item }">
          <v-btn icon size="small" variant="text" color="primary" @click="openEdit(item)"><v-icon size="small">mdi-pencil</v-icon></v-btn>
        </template>
        <template #no-data>
          <div class="text-center py-8">
            <v-icon size="64" color="grey-lighten-1" class="mb-4">mdi-account-group</v-icon>
            <p class="text-h6 text-medium-emphasis">No residents found</p>
          </div>
        </template>
      </v-data-table-server>
    </v-card>

    <!-- Map Preview Dialog when clicking Pinned -->
    <v-dialog v-model="mapDialogOpen" max-width="620">
      <v-card v-if="selectedMapResident">
        <v-card-title class="d-flex align-center justify-space-between">
          <div>
            <div class="text-h6">{{ selectedMapResident.full_name }}</div>
            <div class="text-caption text-medium-emphasis">
              {{ selectedMapResident.purok?.name || 'No barangay assigned' }}
              <span v-if="selectedMapResident.address"> • {{ selectedMapResident.address }}</span>
            </div>
          </div>
          <v-chip size="x-small" color="success" variant="tonal">
            {{ selectedMapResident.lat?.toFixed(4) }}, {{ selectedMapResident.lng?.toFixed(4) }}
          </v-chip>
        </v-card-title>

        <v-card-text>
          <div style="height: 340px; border-radius: 12px; overflow: hidden; border: 1px solid rgba(0,0,0,0.12);">
            <div ref="previewMapEl" style="height: 100%; width: 100%;"></div>
          </div>
        </v-card-text>

        <v-card-actions>
          <v-btn variant="tonal" color="primary" prepend-icon="mdi-pencil" @click="editFromMapDialog">
            Edit Location
          </v-btn>
          <v-spacer />
          <v-btn variant="text" @click="mapDialogOpen = false">Close</v-btn>
        </v-card-actions>
      </v-card>
    </v-dialog>

    <ResidentFormDialog v-model="dialogOpen" :resident="selectedResident" :puroks="purokOptions" @saved="onSaved" />
  </div>
</template>

<script setup>
import { ref, watch, nextTick, onMounted, onUnmounted } from 'vue'
import L from 'leaflet'
import { fetchResidents } from '@/services/residentService.js'
import { fetchPuroks } from '@/services/purokService.js'
import { useSnackbar } from '@/composables/useSnackbar.js'
import Papa from 'papaparse'
import ResidentFormDialog from '@/views/Residents/ResidentFormDialog.vue'

const { showSnackbar } = useSnackbar()
const residents = ref([])
const totalCount = ref(0)
const loading = ref(false)
const search = ref('')
const purokFilter = ref(null)
const page = ref(1)
const perPage = ref(10)
const dialogOpen = ref(false)
const selectedResident = ref(null)
const purokOptions = ref([])

const mapDialogOpen = ref(false)
const selectedMapResident = ref(null)
const previewMapEl = ref(null)
let previewMap = null

const headers = [
  { title: 'Full Name', key: 'full_name', sortable: false },
  { title: 'Phone', key: 'phone', sortable: false },
  { title: 'Address', key: 'address', sortable: false },
  { title: 'Barangay', key: 'purok', sortable: false },
  { title: 'Location', key: 'coords', sortable: false },
  { title: 'Actions', key: 'actions', sortable: false, align: 'end', width: '80px' },
]

let searchTimeout
function debouncedFetch() { clearTimeout(searchTimeout); searchTimeout = setTimeout(() => { page.value = 1; loadResidents() }, 400) }

async function loadResidents() {
  loading.value = true
  try {
    const result = await fetchResidents({ search: search.value, purokId: purokFilter.value || '', page: page.value, perPage: perPage.value })
    residents.value = result.data
    totalCount.value = result.count
  } catch (err) { showSnackbar(err.message, 'error') }
  finally { loading.value = false }
}

function openCreate() { selectedResident.value = null; dialogOpen.value = true }
function openEdit(r) { selectedResident.value = { ...r }; dialogOpen.value = true }
function onSaved() { dialogOpen.value = false; loadResidents() }

function openLocationMap(resident) {
  selectedMapResident.value = resident
  mapDialogOpen.value = true
}

function editFromMapDialog() {
  const r = selectedMapResident.value
  mapDialogOpen.value = false
  if (r) openEdit(r)
}

function destroyPreviewMap() {
  if (previewMap) {
    previewMap.remove()
    previewMap = null
  }
}

function initPreviewMap() {
  const r = selectedMapResident.value
  if (!previewMapEl.value || !r?.lat || !r?.lng) return
  destroyPreviewMap()

  previewMap = L.map(previewMapEl.value).setView([r.lat, r.lng], 16)
  L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
    attribution: '&copy; OpenStreetMap',
    maxZoom: 19,
  }).addTo(previewMap)

  const popupEl = document.createElement('div')
  const titleEl = document.createElement('strong')
  titleEl.textContent = r.full_name || 'Resident'
  popupEl.appendChild(titleEl)
  popupEl.appendChild(document.createElement('br'))
  popupEl.appendChild(document.createTextNode(r.address || r.purok?.name || ''))
  L.marker([r.lat, r.lng]).addTo(previewMap).bindPopup(popupEl).openPopup()

  setTimeout(() => previewMap?.invalidateSize(), 100)
}

watch(mapDialogOpen, async (open) => {
  if (open) {
    await nextTick()
    await nextTick()
    setTimeout(initPreviewMap, 150)
  } else {
    destroyPreviewMap()
  }
})

function exportCSV() {
  const csv = Papa.unparse(residents.value.map(r => ({
    Name: r.full_name, Phone: r.phone || '', Address: r.address || '',
    Purok: r.purok?.name || '', Lat: r.lat || '', Lng: r.lng || '',
  })))
  const blob = new Blob([csv], { type: 'text/csv' })
  const url = URL.createObjectURL(blob)
  const a = document.createElement('a')
  a.href = url; a.download = 'residents.csv'; a.click()
  URL.revokeObjectURL(url)
  showSnackbar('CSV exported')
}

onMounted(async () => {
  loadResidents()
  try { const { data } = await fetchPuroks({ perPage: 100 }); purokOptions.value = data } catch (_) {}
})

onUnmounted(destroyPreviewMap)
</script>
