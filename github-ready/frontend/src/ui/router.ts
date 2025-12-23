import { createRouter, createWebHistory } from 'vue-router'
import { useAuthStore } from './stores/auth'
import LoginPage from './views/LoginPage.vue'
import RegisterPage from './views/RegisterPage.vue'
import AppLayout from './layout/AppLayout.vue'

import DashboardPage from './views/DashboardPage.vue'
import PurchaseOrdersPage from './views/purchase/PurchaseOrdersPage.vue'
import PaymentsPage from './views/payment/PaymentsPage.vue'
import SuppliersPage from './views/supplier/SuppliersPage.vue'
import CustomersPage from './views/customer/CustomersPage.vue'
import GlAccountsPage from './views/gl/GlAccountsPage.vue'
import GlTxnsPage from './views/gl/GlTxnsPage.vue'
import BankReconciliationPage from './views/bank/BankReconciliationPage.vue'
import ReportsPage from './views/report/ReportsPage.vue'
import TaxAdjustmentsPage from './views/tax/TaxAdjustmentsPage.vue'
import HrPage from './views/hr/HrPage.vue'

export const router = createRouter({
  history: createWebHistory(),
  routes: [
    { path: '/login', component: LoginPage },
    { path: '/register', component: RegisterPage },
    {
      path: '/',
      component: AppLayout,
      children: [
        { path: '', redirect: '/dashboard' },
        { path: 'dashboard', component: DashboardPage, meta: { title: '仪表盘' } },
        { path: 'purchase/orders', component: PurchaseOrdersPage, meta: { title: '采购订单', perm: 'purchase:order:list' } },
        { path: 'payments', component: PaymentsPage, meta: { title: '采购支付', perm: 'payment:list' } },
        { path: 'suppliers', component: SuppliersPage, meta: { title: '供应商', perm: 'supplier:fin:list' } },
        { path: 'customers', component: CustomersPage, meta: { title: '客户', perm: 'customer:list' } },
        { path: 'gl/accounts', component: GlAccountsPage, meta: { title: '会计科目', perm: 'gl:account:list' } },
        { path: 'gl/txns', component: GlTxnsPage, meta: { title: '凭证/分录', perm: 'gl:txn:list' } },
        { path: 'bank/reconciliation', component: BankReconciliationPage, meta: { title: '银行对账', perm: 'bank:statement:list' } },
        { path: 'reports', component: ReportsPage, meta: { title: '报表', perm: 'report:view' } },
        { path: 'tax/adjustments', component: TaxAdjustmentsPage, meta: { title: '税率调整', perm: 'tax:adjust:list' } },
        { path: 'hr', component: HrPage, meta: { title: '员工/薪资', perm: 'hr:employee:list' } }
      ]
    }
  ]
})

router.beforeEach(async (to) => {
  const auth = useAuthStore()
  if (to.path !== '/login' && to.path !== '/register' && !auth.token) return '/login'
  if ((to.path === '/login' || to.path === '/register') && auth.token) return '/dashboard'

  // 刷新页面时，token 在但 authorities 为空：主动拉取 /me 以恢复菜单/权限
  if (auth.token && auth.authorities.length === 0 && to.path !== '/login' && to.path !== '/register') {
    try {
      await auth.fetchMe()
    } catch {
      auth.logout()
      return '/login'
    }
  }

  const perm = (to.meta?.perm as string) || ''
  if (perm) {
    const ok = auth.authorities.includes('ROLE_ADMIN') || auth.authorities.includes(perm)
    if (!ok) return '/dashboard'
  }
  return true
})


