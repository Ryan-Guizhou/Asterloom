<script setup lang="ts">
import { computed, onMounted } from 'vue'
import { RouterLink, RouterView } from 'vue-router'
import { useBootstrapStore } from './stores/bootstrap'

const bootstrap = useBootstrapStore()
const healthLabel = computed(() => ({ checking: '检查中', up: '后端健康', unavailable: '后端未连接' })[bootstrap.health])
onMounted(() => { void bootstrap.refresh() })
</script>

<template>
  <header class="topbar">
    <strong>Agent Platform</strong>
    <nav aria-label="平台入口">
      <RouterLink to="/client">AI Client</RouterLink>
      <RouterLink to="/studio">Studio</RouterLink>
    </nav>
    <button type="button" class="health" @click="bootstrap.refresh()">{{ healthLabel }} · 刷新</button>
  </header>
  <main class="content"><RouterView /></main>
</template>
