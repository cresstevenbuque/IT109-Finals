/**
 * Purok Service — CRUD operations for puroks (barangays) table.
 * Automatically provisions a dedicated truck, collection route, initial map stop,
 * and uniform weekly schedules whenever a new barangay is created.
 * @module services/purokService
 */
import { supabase } from '@/services/supabaseClient.js'

const ROUTE_COLORS = ['#4CAF50', '#2196F3', '#FF9800', '#9C27B0', '#009688', '#E91E63', '#3F51B5', '#795548']

/**
 * Strip "Barangay " / "Brgy. " prefix for clean route/stop naming.
 * @param {string} name
 * @returns {string}
 */
function shortBarangayName(name) {
  return String(name || '')
    .trim()
    .replace(/^(barangay|brgy\.?)\s+/i, '')
    .trim() || 'Barangay'
}

/**
 * Pick the next available AGN-24xx plate number so every barangay gets a unique truck.
 * @returns {Promise<string>}
 */
async function generateNextTruckPlate() {
  const { data } = await supabase.from('trucks').select('plate_no')
  const existing = new Set((data || []).map((t) => String(t.plate_no || '').toUpperCase()))
  let num = 2409
  while (existing.has(`AGN-${num}`)) {
    num += 1
  }
  return `AGN-${num}`
}

/**
 * Auto-provision a dedicated truck, collection route, initial stop, and
 * uniform weekly schedules for a newly created barangay.
 * @param {Object} newPurok
 * @returns {Promise<{truck: Object|null, route: Object|null}>}
 */
async function provisionBarangayResources(newPurok) {
  const shortName = shortBarangayName(newPurok.name)

  // 1. Create dedicated active garbage truck
  const plateNo = await generateNextTruckPlate()
  const { data: truck, error: truckErr } = await supabase
    .from('trucks')
    .insert({ plate_no: plateNo, capacity: '6 cubic meters', status: 'active' })
    .select()
    .single()
  if (truckErr) throw truckErr

  // 2. Pick color and create dedicated collection route
  const { count: routeCount } = await supabase.from('routes').select('id', { count: 'exact', head: true })
  const color = ROUTE_COLORS[(routeCount || 0) % ROUTE_COLORS.length]

  const { data: route, error: routeErr } = await supabase
    .from('routes')
    .insert({
      name: `${shortName} Collection Route`,
      purok_id: newPurok.id,
      truck_id: truck.id,
      color,
    })
    .select()
    .single()
  if (routeErr) throw routeErr

  // 3. Create a 4-stop neighborhood loop around the barangay's pinned center so OSRM draws a road route immediately
  if (Number.isFinite(newPurok.center_lat) && Number.isFinite(newPurok.center_lng)) {
    const lat = Number(newPurok.center_lat)
    const lng = Number(newPurok.center_lng)
    await supabase.from('route_stops').insert([
      { route_id: route.id, stop_order: 1, label: `${shortName} North Junction`, lat: Number((lat + 0.0018).toFixed(6)), lng: Number((lng - 0.0014).toFixed(6)) },
      { route_id: route.id, stop_order: 2, label: `${shortName} Barangay Hall`, lat, lng },
      { route_id: route.id, stop_order: 3, label: `${shortName} East Road`, lat: Number((lat + 0.0012).toFixed(6)), lng: Number((lng + 0.0018).toFixed(6)) },
      { route_id: route.id, stop_order: 4, label: `${shortName} South Residential`, lat: Number((lat - 0.0016).toFixed(6)), lng: Number((lng + 0.0010).toFixed(6)) },
    ])
  }

  // 4. Add uniform weekly schedules (balanced between Mon-Thu and Fri-Sun groups)
  const { data: existingSchedules } = await supabase.from('schedules').select('day_of_week')
  const monCount = (existingSchedules || []).filter((s) => s.day_of_week === 1).length
  const friCount = (existingSchedules || []).filter((s) => s.day_of_week === 5).length

  const scheduleRows = friCount <= monCount
    ? [
        { route_id: route.id, day_of_week: 5, start_time: '07:00', end_time: '10:00', waste_type: 'biodegradable', active: true },
        { route_id: route.id, day_of_week: 6, start_time: '07:00', end_time: '10:00', waste_type: 'non_biodegradable', active: true },
        { route_id: route.id, day_of_week: 0, start_time: '07:00', end_time: '10:00', waste_type: 'recyclable', active: true },
      ]
    : [
        { route_id: route.id, day_of_week: 1, start_time: '07:00', end_time: '10:00', waste_type: 'biodegradable', active: true },
        { route_id: route.id, day_of_week: 2, start_time: '07:00', end_time: '10:00', waste_type: 'non_biodegradable', active: true },
        { route_id: route.id, day_of_week: 3, start_time: '07:00', end_time: '10:00', waste_type: 'recyclable', active: true },
        { route_id: route.id, day_of_week: 4, start_time: '07:00', end_time: '10:00', waste_type: 'residual', active: true },
      ]

  await supabase.from('schedules').insert(scheduleRows)

  return { truck, route }
}

/**
 * Fetch all puroks, optionally filtered by search query.
 * @param {Object} [options]
 * @param {string} [options.search] - Filter by name
 * @param {number} [options.page=1] - Page number (1-indexed)
 * @param {number} [options.perPage=20] - Items per page
 * @returns {Promise<{data: Array, count: number}>}
 */
export async function fetchPuroks({ search = '', page = 1, perPage = 20 } = {}) {
  let query = supabase
    .from('puroks')
    .select('*', { count: 'exact' })
    .order('name')

  if (search) {
    query = query.ilike('name', `%${search}%`)
  }

  const from = (page - 1) * perPage
  const to = from + perPage - 1
  query = query.range(from, to)

  const { data, error, count } = await query
  if (error) throw error
  return { data: data || [], count: count || 0 }
}

/**
 * Fetch a single purok by ID.
 * @param {string} id
 * @returns {Promise<Object>}
 */
export async function fetchPurok(id) {
  const { data, error } = await supabase
    .from('puroks')
    .select('*')
    .eq('id', id)
    .single()
  if (error) throw error
  return data
}

/**
 * Create a new purok (barangay) and auto-provision its truck, route, stop, and schedules.
 * @param {Object} purok - { name, description, center_lat, center_lng }
 * @returns {Promise<Object>}
 */
export async function createPurok(purok) {
  const { data, error } = await supabase
    .from('puroks')
    .insert(purok)
    .select()
    .single()
  if (error) throw error

  const autoSetup = await provisionBarangayResources(data)
  return { ...data, autoSetup }
}

/**
 * Update an existing purok.
 * @param {string} id
 * @param {Object} updates
 * @returns {Promise<Object>}
 */
export async function updatePurok(id, updates) {
  const { data, error } = await supabase
    .from('puroks')
    .update(updates)
    .eq('id', id)
    .select()
    .single()
  if (error) throw error
  return data
}

/**
 * Delete a purok.
 * @param {string} id
 */
export async function deletePurok(id) {
  const { error } = await supabase.from('puroks').delete().eq('id', id)
  if (error) throw error
}
