<script setup lang="ts">
import { ref } from 'vue'
import { VueFlow, type Node, type Edge } from '@vue-flow/core'
import '@vue-flow/core/dist/style.css'
import '@vue-flow/core/dist/theme-default.css'

const nodes = ref<Node[]>([
  { id: 'start', type: 'input', position: { x: 70, y: 70 }, data: { label: '开始' } },
  { id: 'retrieval', position: { x: 260, y: 70 }, data: { label: '知识检索（规划）' } },
  { id: 'end', type: 'output', position: { x: 450, y: 70 }, data: { label: '结束' } },
])
const edges = ref<Edge[]>([
  { id: 'start-retrieval', source: 'start', target: 'retrieval' },
  { id: 'retrieval-end', source: 'retrieval', target: 'end' },
])
</script>

<template>
  <section class="panel">
    <p class="eyebrow">S0 · 组件接入示例</p>
    <h1>Studio</h1>
    <p>下面仅用于验证 Vue Flow 的基本渲染与拖拽，未接入工作流调度、保存或执行接口。</p>
    <div class="flow"><VueFlow v-model:nodes="nodes" v-model:edges="edges" :nodes-connectable="false" /></div>
  </section>
</template>
