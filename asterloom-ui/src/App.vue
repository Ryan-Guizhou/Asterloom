<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { api, attempt, settings, workflows, error, type Settings } from './api/workspace'

const password = ref('')
const checking = ref(true)

async function login() {
  await attempt(async () => {
    await api('login', { password: password.value })
    password.value = ''
    settings.value = await api<Settings>('settings')
  })
}
function logout() {
  void attempt(async () => {
    await api('logout', {})
    settings.value = undefined
    workflows.value = []
  })
}
onMounted(async () => {
  await attempt(async () => {
    settings.value = await api<Settings>('settings')
  })
  if (error.value.includes('密码错误')) error.value = ''
  checking.value = false
})
</script>

<template>
  <header>
    <strong><i>✦</i> Asterloom</strong>
    <nav v-if="settings">
      <RouterLink to="/client">对话</RouterLink><RouterLink to="/studio">工作室</RouterLink>
    </nav>
    <button v-if="settings" @click="logout">退出</button>
  </header>
  <div v-if="error" class="error" role="alert" @click="error = ''">{{ error }} ×</div>
  <main v-if="settings"><RouterView /></main>
  <form v-else-if="!checking" class="panel login" @submit.prevent="login">
    <small>ASTERLOOM / PERSONAL</small>
    <h1>登录个人工作区</h1>
    <label
      >管理密码<input
        type="password"
        v-model="password"
        required
        autocomplete="current-password"
        maxlength="256"
    /></label>
    <button class="primary">登录</button>
  </form>
</template>
