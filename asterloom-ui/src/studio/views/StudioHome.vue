<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { VueFlow } from '@vue-flow/core'
import '@vue-flow/core/dist/style.css'
import '@vue-flow/core/dist/theme-default.css'
import {
  api,
  attempt,
  settings,
  refreshFlows,
  workflows,
  type Evidence,
  type Workflow,
} from '../../api/workspace'

const documents = ref<{ id: string; name: string; chunks: number }[]>([])
const hits = ref<Evidence[]>([])
const query = ref('')
const status = ref('')
const name = ref('')
const retrieval = ref(false)
const prompts = ref(['请提炼要点，列出可执行的建议。'])
const nodes = computed(() =>
  [
    '输入',
    ...(retrieval.value ? ['检索证据'] : []),
    ...prompts.value.map((_, i) => '模型 ' + (i + 1)),
    '输出',
  ].map((label, i) => ({ id: String(i), position: { x: i * 200, y: 20 }, data: { label } })),
)
const edges = computed(() =>
  nodes.value.slice(1).map((n, i) => ({ id: 'e' + i, source: String(i), target: n.id })),
)
async function refresh() {
  documents.value = await api('documents')
}
async function upload(e: Event) {
  const input = e.target as HTMLInputElement
  const file = input.files?.[0]
  input.value = ''
  if (!file) return
  status.value = '正在建立索引…'
  await attempt(async () => {
    if (file.size > 400000 || !/\.(md|txt)$/i.test(file.name))
      throw Error('请上传不超过 400 KB 的 Markdown 或 TXT')
    const text = new TextDecoder('utf-8', { fatal: true }).decode(await file.arrayBuffer())
    if (text.length > 100000) throw Error('单篇文档最多 10 万字符')
    await api('documents', { name: file.name, text })
    await refresh()
  })
  status.value = ''
}
function remove(id: string) {
  if (confirm('删除文档及索引？历史对话中的证据快照会保留。'))
    void attempt(async () => {
      await api('documents/' + id, undefined, 'DELETE')
      hits.value = []
      await refresh()
    })
}
function load(w: Workflow) {
  name.value = w.name
  retrieval.value = w.definition.retrieval
  prompts.value = [...w.definition.prompts]
}
function publish() {
  void attempt(async () => {
    await api('workflows', {
      name: name.value,
      definition: { retrieval: retrieval.value, prompts: prompts.value },
    })
    await refreshFlows()
  })
}
function search() {
  hits.value = []
  void attempt(async () => {
    hits.value = await api('search', { question: query.value })
    status.value = hits.value.length ? '' : '没有命中资料'
  })
}
onMounted(() =>
  attempt(async () => {
    await refresh()
    await refreshFlows()
  }),
)
</script>

<template>
  <section class="studio">
    <div class="panel">
      <small>01 / KNOWLEDGE</small>
      <h2>知识库</h2>
      <p>{{ settings?.embedding ? '混合检索 · ' + settings.embedding : '关键词检索' }}</p>
      <label class="upload"
        >导入 UTF-8 文档 · MD / TXT
        <input type="file" accept=".txt,.md" @change="upload" />
      </label>
      <div v-for="d in documents" :key="d.id" class="bar">
        <span>{{ d.name }} · {{ d.chunks }} 段</span> <button @click="remove(d.id)">删除</button>
      </div>
      <form @submit.prevent="search">
        <input v-model="query" placeholder="输入关键词测试检索" required maxlength="4000" /><button>
          测试检索
        </button>
      </form>
      <p role="status">{{ status }}</p>
      <details v-for="h in hits" :key="h.documentId + h.position" open>
        <summary>{{ h.name }} · {{ h.position }}</summary>
        <p>{{ h.text }}</p>
      </details>
    </div>
    <div class="panel">
      <small>02 / WORKFLOW</small>
      <h2>工作流</h2>
      <form @submit.prevent="publish">
        <input v-model="name" placeholder="工作流名称" required maxlength="100" />
        <label><input type="checkbox" v-model="retrieval" /> 执行前检索知识库</label>
        <div class="flow">
          <VueFlow
            :key="nodes.length"
            :nodes="nodes"
            :edges="edges"
            fit-view-on-init
            :nodes-connectable="false"
            :nodes-draggable="false"
          />
        </div>
        <div v-for="(_, i) in prompts" :key="i">
          <div class="bar">
            <label :for="'step' + i">步骤 {{ i + 1 }} · 模型指令</label>
            <button type="button" v-if="prompts.length > 1" @click="prompts.splice(i, 1)">移除</button>
          </div>
          <textarea :id="'step' + i" v-model="prompts[i]" required maxlength="2000"></textarea>
        </div>
        <div class="bar">
          <button type="button" :disabled="prompts.length >= 5" @click="prompts.push('')">＋ 添加步骤</button>
          <button class="primary">发布新版本</button>
        </div>
      </form>
      <h3>已发布版本</h3>
      <p>点击版本载入编辑，在对话页选择版本运行。</p>
      <button v-for="w in workflows" :key="w.id" @click="load(w)">{{ w.name }} · v{{ w.version }}</button>
    </div>
  </section>
</template>
