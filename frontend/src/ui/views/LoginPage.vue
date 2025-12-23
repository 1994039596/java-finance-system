<template>
  <div style="min-height: 100vh; display: grid; place-items: center; padding: 18px;">
    <div class="card" style="width: min(420px, 100%); padding: 18px;">
      <div class="row" style="align-items: center;">
        <div class="brand" style="flex: 1; box-shadow: none;">
          <div class="dot" />
          <div>
            <div class="title">财务系统</div>
            <div class="sub">管理后台 · 同域 /api</div>
          </div>
        </div>
      </div>

      <div style="margin-top: 14px; font-weight: 900; font-size: 18px;">登录</div>
      <div style="color: var(--muted); margin-top: 6px;">使用管理员账号进入系统。</div>

      <div style="margin-top: 14px; display: grid; gap: 10px;">
        <div>
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">用户名</div>
          <input v-model="username" class="input" />
        </div>
        <div>
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">密码</div>
          <input v-model="password" class="input" type="password" />
        </div>
        <button class="btn primary" @click="onLogin" :disabled="loading">
          {{ loading ? '登录中...' : '登录' }}
        </button>
        <div v-if="err" style="color: var(--danger); white-space: pre-wrap;">{{ err }}</div>
        <div style="color: var(--muted); font-size: 12px;">
          初始账号：<span class="pill">admin</span> / <span class="pill">admin123</span>
        </div>
        <div class="row" style="justify-content: space-between;">
          <RouterLink class="btn" to="/register">注册新账号（VIEWER）</RouterLink>
          <span style="color: var(--muted); font-size: 12px;">开放注册已开启</span>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '../stores/auth'

const router = useRouter()
const auth = useAuthStore()

const username = ref('admin')
const password = ref('admin123')
const loading = ref(false)
const err = ref('')

async function onLogin() {
  err.value = ''
  loading.value = true
  try {
    await auth.login(username.value, password.value)
    await router.replace('/')
  } catch (e: any) {
    err.value = e?.message || '登录失败'
  } finally {
    loading.value = false
  }
}
</script>


