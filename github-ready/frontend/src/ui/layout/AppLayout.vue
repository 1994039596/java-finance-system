<template>
  <div class="layout">
    <aside class="sidebar">
      <div class="brand">
        <div class="dot" />
        <div>
          <div class="title">财务系统</div>
          <div class="sub">同域部署 · API 前缀 /api</div>
        </div>
      </div>

      <nav class="nav">
        <div v-for="g in filteredGroups" :key="g.title" class="nav-group">
          <div class="nav-group-title">{{ g.title }}</div>
          <RouterLink
            v-for="it in g.items"
            :key="it.to"
            class="nav-link"
            :class="{ active: isActive(it.to) }"
            :to="it.to"
          >
            <span>{{ it.label }}</span><span class="pill">{{ it.pill }}</span>
          </RouterLink>
        </div>
      </nav>
    </aside>

    <main class="main">
      <div class="topbar">
        <div class="meta">
          <div class="h">{{ pageTitle }}</div>
          <div class="d">当前用户：{{ auth.username || 'admin' }} · 权限数：{{ auth.authorities.length }}</div>
        </div>
        <div class="row">
          <button class="btn" @click="goSmoke">一键自测</button>
          <button class="btn danger" @click="logout">退出</button>
        </div>
      </div>

      <div class="content">
        <RouterView />
      </div>

      <ToastHost />
    </main>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '../stores/auth'
import ToastHost from '../components/ToastHost.vue'
import { useUiStore } from '../stores/ui'
import { hasPerm } from '../lib/authz'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const ui = useUiStore()

const pageTitle = computed(() => (route.meta?.title as string) || '财务会计系统')

type NavItem = { to: string; label: string; pill: string; perm?: string }
type NavGroup = { title: string; items: NavItem[] }

const groups = computed<NavGroup[]>(() => [
  { title: '总览', items: [{ to: '/dashboard', label: '仪表盘', pill: 'home' }] },
  {
    title: '采购',
    items: [
      { to: '/purchase/orders', label: '采购订单', pill: 'PO', perm: 'purchase:order:list' },
      { to: '/payments', label: '采购支付', pill: 'PAY', perm: 'payment:list' }
    ]
  },
  {
    title: '主数据',
    items: [
      { to: '/suppliers', label: '供应商', pill: 'SUP', perm: 'supplier:fin:list' },
      { to: '/customers', label: '客户', pill: 'CUS', perm: 'customer:list' }
    ]
  },
  {
    title: '总账',
    items: [
      { to: '/gl/accounts', label: '会计科目', pill: 'COA', perm: 'gl:account:list' },
      { to: '/gl/txns', label: '凭证/分录', pill: 'GL', perm: 'gl:txn:list' }
    ]
  },
  {
    title: '财务运营',
    items: [
      { to: '/bank/reconciliation', label: '银行对账', pill: 'BANK', perm: 'bank:statement:list' },
      { to: '/reports', label: '报表', pill: 'REP', perm: 'report:view' },
      { to: '/tax/adjustments', label: '税率调整', pill: 'TAX', perm: 'tax:adjust:list' },
      { to: '/hr', label: '员工/薪资', pill: 'HR', perm: 'hr:employee:list' }
    ]
  }
])

const filteredGroups = computed(() =>
  groups.value
    .map((g) => ({
      ...g,
      items: g.items.filter((it) => !it.perm || hasPerm(it.perm))
    }))
    .filter((g) => g.items.length > 0)
)

function isActive(prefix: string) {
  return route.path === prefix || route.path.startsWith(prefix + '/')
}

function logout() {
  auth.logout()
  router.push('/login')
}

async function goSmoke() {
  ui.toast('ok', '提示', '后端 smoke_test.ps1 在服务器/本机执行；前端这里提供快捷入口。')
  await router.push('/dashboard')
}

onMounted(async () => {
  // 页面刷新后恢复用户名/权限
  if (auth.token && auth.authorities.length === 0) {
    try {
      await auth.fetchMe()
    } catch {
      // ignore，路由守卫会处理
    }
  }
})
</script>


