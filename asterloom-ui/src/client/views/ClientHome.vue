<script setup lang="ts">
import { ref, onMounted, nextTick } from 'vue'
import { api, attempt, settings, refreshFlows, workflows, type Run } from '../../api/workspace'

const model = ref(settings.value!.models[0])
const threads = ref<{ id: string; title: string }[]>([])
const runs = ref<Run[]>([])
const question = ref('')
const thread = ref<string>(crypto.randomUUID())
const busy = ref(false)
const mode = ref<string>('chat')
const stream = ref<HTMLElement>()
const states: Record<string, string> = {
  RUNNING: '运行中，请稍后刷新',
  FAILED: '执行失败',
  INTERRUPTED: '服务重启，执行中断',
}

async function refresh() {
  threads.value = await api('conversations')
}
let opening = 0
async function open(id: string) {
  const version = ++opening
  const data = await api<Run[]>('conversations/' + id)
  if (version !== opening) return
  thread.value = id
  runs.value = data
  await nextTick()
  if (stream.value) stream.value.scrollTop = stream.value.scrollHeight
}
function reset() {
  opening++
  thread.value = crypto.randomUUID()
  question.value = ''
  runs.value = []
}
async function send() {
  if (!question.value.trim() || busy.value) return
  busy.value = true
  const id = thread.value
  await attempt(async () => {
    try {
      await api('runs', {
        id: crypto.randomUUID(),
        conversationId: id,
        question: question.value,
        retrieval: mode.value === 'knowledge',
        model: model.value,
        workflowId: ['chat', 'knowledge'].includes(mode.value) ? null : mode.value,
      })
      question.value = ''
    } finally {
      await refresh()
      await open(id)
    }
  })
  busy.value = false
}
function remove() {
  if (confirm('删除当前会话、证据快照和执行记录？'))
    void attempt(async () => {
      await api('conversations/' + thread.value, undefined, 'DELETE')
      reset()
      await refresh()
    })
}
onMounted(() =>
  attempt(async () => {
    await refreshFlows()
    await refresh()
  }),
)
</script>

<template>
  <div class="workspace">
    <aside>
      <button class="primary" :disabled="busy" @click="reset">＋ 新对话</button>
      <small>历史会话</small>
      <button
        v-for="t in threads"
        :key="t.id"
        :disabled="busy"
        :class="{ selected: thread === t.id }"
        @click="attempt(() => open(t.id))"
      >
        {{ t.title }}
      </button>
    </aside>
    <section class="chat">
      <div class="bar">
        <select v-model="model" aria-label="模型" :disabled="busy">
          <option v-for="m in settings?.models" :key="m">{{ m }}</option>
        </select>
        <select v-model="mode" aria-label="模式" :disabled="busy">
          <option value="chat">通用对话</option>
          <option value="knowledge">知识问答</option>
          <option v-for="w in workflows" :key="w.id" :value="w.id">{{ w.name }} · v{{ w.version }}</option>
        </select>
        <button v-if="runs.length" :disabled="busy" @click="attempt(() => open(thread))">刷新</button>
        <button v-if="runs.length" :disabled="busy" @click="remove">删除</button>
      </div>
      <div class="messages" ref="stream">
        <div v-if="!runs.length" class="intro">
          <i>✦</i>
          <h1>今天想解决什么问题？</h1>
          <p>直接提问，或在工作室导入资料、发布工作流。</p>
          <RouterLink to="/studio">打开工作室 ↗</RouterLink>
        </div>
        <article v-for="run in runs" :key="run.id">
          <p class="bubble">{{ run.question }}</p>
          <small>✦ {{ run.model }} · {{ new Date(run.createdAt).toLocaleString() }}</small>
          <p>{{ run.answer || states[run.state] }}</p>
          <details v-for="(item, index) in run.evidence" :key="index">
            <summary>[{{ index + 1 }}] {{ item.name }} · 偏移 {{ item.position }}</summary>
            <p>{{ item.text }}</p>
          </details>
          <details>
            <summary>执行追踪 · {{ run.state }}</summary>
            <small>{{ run.id }} {{ workflows.find((w) => w.id === run.workflowId)?.name }}</small>
            <div v-for="s in run.steps" :key="s.node">
              {{ s.success ? '✓' : '×' }} {{ s.node }} · {{ s.millis }} ms · {{ s.tokens }} tokens
            </div>
          </details>
        </article>
        <p v-if="busy" role="status">正在执行…</p>
      </div>
      <form class="composer panel" @submit.prevent="send">
        <textarea
          v-model="question"
          maxlength="4000"
          required
          :disabled="busy"
          @keydown.ctrl.enter.prevent="send"
          placeholder="输入问题，Ctrl + Enter 发送"
        ></textarea>
        <div class="bar">
          <small>内容会发送至配置的模型服务</small
          ><button class="primary" :disabled="busy || !question.trim()">发送 ↑</button>
        </div>
      </form>
    </section>
  </div>
</template>
