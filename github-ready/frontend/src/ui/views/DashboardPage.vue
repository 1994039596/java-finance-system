<template>
  <div class="row" style="align-items: stretch; gap: 14px;">
    <div class="card" style="flex: 1; min-width: 320px;">
      <div style="font-weight: 800; font-size: 18px;">欢迎使用财务会计系统</div>
      <div style="color: var(--muted); margin-top: 6px;">同域部署模式：前端与后端同域，通过 <span class="pill">/api</span> 访问后端。</div>
      <div style="margin-top: 12px; display: grid; gap: 8px;">
        <div class="row">
          <span class="badge ok">认证</span>
          <span style="color: var(--muted);">token 已加载：{{ auth.token ? '是' : '否' }}</span>
        </div>
        <div class="row">
          <span class="badge">权限</span>
          <span style="color: var(--muted);">authorities：{{ auth.authorities.length }}</span>
        </div>
        <div class="row">
          <button class="btn primary" @click="loadMe" :disabled="loading">{{ loading ? '加载中...' : '刷新 /api/auth/me' }}</button>
          <div class="spacer" />
          <span v-if="me" class="badge ok">后端联通</span>
        </div>
      </div>
      <div v-if="err" style="margin-top: 10px; color: var(--danger); white-space: pre-wrap;">{{ err }}</div>
    </div>

    <div class="card" style="flex: 1; min-width: 320px;">
      <div style="font-weight: 800; font-size: 18px;">快捷入口</div>
      <div style="color: var(--muted); margin-top: 6px;">建议按模块菜单依次录入基础数据，再做凭证/报表。</div>
      <div style="margin-top: 12px; display: grid; gap: 10px;">
        <div class="row" style="gap: 10px;">
          <RouterLink class="btn" to="/suppliers">供应商</RouterLink>
          <RouterLink class="btn" to="/customers">客户</RouterLink>
          <RouterLink class="btn" to="/purchase/orders">采购订单</RouterLink>
        </div>
        <div class="row" style="gap: 10px;">
          <RouterLink class="btn" to="/gl/txns">凭证/分录</RouterLink>
          <RouterLink class="btn" to="/reports">报表</RouterLink>
          <RouterLink class="btn" to="/bank/reconciliation">银行对账</RouterLink>
        </div>
      </div>
      <div v-if="me" style="margin-top: 12px;">
        <div style="color: var(--muted); font-size: 12px;">/api/auth/me 返回：</div>
        <pre style="margin: 8px 0 0; font-family: var(--mono); font-size: 12px; background: rgba(255,255,255,0.03); padding: 10px; border-radius: 12px; border: 1px solid var(--border); overflow: auto;">{{ me }}</pre>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { api } from '../api'
import { extractMsg } from '../lib/http'
import { useAuthStore } from '../stores/auth'
import { useUiStore } from '../stores/ui'

const auth = useAuthStore()
const ui = useUiStore()
const loading = ref(false)
const me = ref('')
const err = ref('')

async function loadMe() {
  loading.value = true
  err.value = ''
  try {
    const resp = await api.get('/api/auth/me')
    me.value = JSON.stringify(resp.data, null, 2)
    // 同步刷新 Pinia（让顶部/菜单权限即时生效）
    await auth.fetchMe()
    ui.toast('ok', '成功', '已刷新 /api/auth/me')
  } catch (e: any) {
    err.value = extractMsg(e)
    ui.toast('danger', '失败', err.value)
  } finally {
    loading.value = false
  }
}
</script>


