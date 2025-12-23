<template>
  <div style="min-height: 100vh; display: grid; place-items: center; padding: 18px;">
    <div class="card" style="width: min(460px, 100%); padding: 18px;">
      <div class="brand" style="box-shadow: none;">
        <div class="dot" />
        <div>
          <div class="title">财务系统</div>
          <div class="sub">开放注册 · 默认角色 VIEWER</div>
        </div>
      </div>

      <div style="margin-top: 14px; font-weight: 900; font-size: 18px;">注册</div>
      <div style="color: var(--muted); margin-top: 6px;">
        注册后会自动登录，并默认分配 <span class="pill">VIEWER</span>（只读）。
      </div>

      <div style="margin-top: 14px; display: grid; gap: 10px;">
        <div>
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">用户名</div>
          <input v-model="username" class="input" placeholder="e.g. user001" />
        </div>
        <div>
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">显示名（可选）</div>
          <input v-model="displayName" class="input" placeholder="e.g. 张三" />
        </div>
        <div>
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">密码（至少 6 位）</div>
          <input v-model="password" class="input" type="password" />
        </div>
        <div>
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">确认密码</div>
          <input v-model="password2" class="input" type="password" />
        </div>

        <button class="btn primary" @click="onRegister" :disabled="loading">
          {{ loading ? '注册中...' : '注册并登录' }}
        </button>

        <div v-if="err" style="color: var(--danger); white-space: pre-wrap;">{{ err }}</div>

        <div class="row" style="justify-content: space-between;">
          <RouterLink class="btn" to="/login">返回登录</RouterLink>
          <span style="color: var(--muted); font-size: 12px;">管理员可在数据库中分配更高权限</span>
        </div>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '../stores/auth'
import { useUiStore } from '../stores/ui'

const router = useRouter()
const auth = useAuthStore()
const ui = useUiStore()

const username = ref('')
const displayName = ref('')
const password = ref('')
const password2 = ref('')
const loading = ref(false)
const err = ref('')

async function onRegister() {
  err.value = ''
  if (!username.value.trim()) return (err.value = '请输入用户名')
  if (password.value.length < 6) return (err.value = '密码至少 6 位')
  if (password.value !== password2.value) return (err.value = '两次密码不一致')

  loading.value = true
  try {
    await auth.register(username.value.trim(), password.value, displayName.value.trim() || undefined)
    ui.toast('ok', '成功', '注册成功，已自动登录（VIEWER）')
    await router.replace('/dashboard')
  } catch (e: any) {
    err.value = e?.message || '注册失败'
    ui.toast('danger', '失败', err.value)
  } finally {
    loading.value = false
  }
}
</script>






