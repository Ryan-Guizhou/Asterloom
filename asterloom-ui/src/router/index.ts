import { createRouter, createWebHashHistory } from 'vue-router'
import ClientHome from '../client/views/ClientHome.vue'
import StudioHome from '../studio/views/StudioHome.vue'

export default createRouter({
  history: createWebHashHistory(),
  routes: [
    { path: '/', redirect: '/client' },
    { path: '/client', component: ClientHome },
    { path: '/studio', component: StudioHome },
  ],
})
