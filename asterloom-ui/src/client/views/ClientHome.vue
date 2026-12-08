<template>
  <section class="panel">
    <p class="eyebrow">S0 · 工程初始化</p>
    <h1>AI Client</h1>
    <p>对话客户端入口。当前仅验证 Vue 路由与后端健康检查，不提供实际模型对话。</p>
    <div class="modes" aria-label="规划的工作方式">
      <span v-for="mode in ['Auto', 'Chat', 'Plan', 'Agent', 'Workflow']" :key="mode">{{ mode }}</span>
    </div>
    <p class="muted">提示词补全、规则、知识引用和任务执行将在对应研发阶段实现。</p>
  </section>
</template>
