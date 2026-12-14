import { ref } from 'vue'

export type Settings = { models: string[]; embedding: string }
export type Workflow = {
  id: string
  name: string
  version: number
  definition: { retrieval: boolean; prompts: string[] }
}
export type Evidence = { documentId: string; name: string; position: number; text: string }
export type Run = {
  id: string
  question: string
  answer: string
  model: string
  workflowId?: string
  state: string
  createdAt: string
  evidence: Evidence[]
  steps: { node: string; millis: number; tokens: number; success: boolean }[]
}
export const settings = ref<Settings>()
export const error = ref('')
export const workflows = ref<Workflow[]>([])

export async function api<T>(path: string, data?: unknown, method = data ? 'POST' : 'GET'): Promise<T> {
  const response = await fetch('/api/' + path, {
    method,
    headers: { 'Content-Type': 'application/json', 'X-Asterloom': '1' },
    body: data ? JSON.stringify(data) : undefined,
  })
  if (response.status === 401) {
    settings.value = undefined
    workflows.value = []
  }
  if (!response.ok) {
    const messages: Record<number, string> = {
      400: '请检查输入内容和长度',
      401: '密码错误或会话已过期',
      404: '接口未启用，请检查 personal 与 postgres 配置',
      409: '名称重复或会话中已有任务运行',
      429: '请求过于频繁，请稍后重试',
      502: '模型请求失败，请检查服务地址、密钥和模型名称',
    }
    throw Error(messages[response.status] || '请求失败 · HTTP ' + response.status)
  }
  const text = await response.text()
  return (text ? JSON.parse(text) : undefined) as T
}

export async function attempt(action: () => Promise<void>) {
  error.value = ''
  try {
    await action()
  } catch (e) {
    error.value = e instanceof Error ? e.message : '请求失败'
  }
}
export async function refreshFlows() {
  workflows.value = await api<Workflow[]>('workflows')
}
