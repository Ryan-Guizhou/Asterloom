import { defineStore } from 'pinia'
import { ref } from 'vue'

export const useBootstrapStore = defineStore('bootstrap', () => {
  const health = ref<'checking' | 'up' | 'unavailable'>('checking')
  async function refresh() {
    health.value = 'checking'
    try {
      const response = await fetch('/actuator/health', { signal: AbortSignal.timeout(5000) })
      const payload: unknown = response.ok ? await response.json() : null
      health.value = payload !== null && typeof payload === 'object'
        && 'status' in payload && payload.status === 'UP' ? 'up' : 'unavailable'
    } catch {
      health.value = 'unavailable'
    }
  }
  return { health, refresh }
})
