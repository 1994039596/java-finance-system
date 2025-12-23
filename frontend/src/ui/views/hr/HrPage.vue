<template>
  <div style="display: grid; gap: 14px;">
    <div class="card">
      <div class="row">
        <div style="font-weight: 800; font-size: 18px;">员工/薪资</div>
        <div class="spacer" />
        <button class="btn" @click="loadEmployees" :disabled="loading">{{ loading ? '加载中...' : '刷新员工' }}</button>
      </div>
      <div style="color: var(--muted); margin-top: 8px;">
        最小闭环：创建员工 → 配置薪资(period) → 发放(产生 hr_salary_payment)。
      </div>
    </div>

    <div class="card">
      <div style="font-weight: 800; margin-bottom: 10px;">创建员工</div>
      <div class="row" style="gap: 10px;">
        <div style="min-width: 220px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">姓名</div>
          <input class="input" v-model="empName" />
        </div>
        <div style="min-width: 220px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">部门</div>
          <input class="input" v-model="department" />
        </div>
        <div style="min-width: 220px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">岗位</div>
          <input class="input" v-model="position" />
        </div>
        <div style="align-self: end;">
          <button class="btn primary" @click="createEmployee">新增员工</button>
        </div>
      </div>
    </div>

    <div class="card">
      <div class="row">
        <div style="font-weight: 800;">员工列表</div>
        <div class="spacer" />
        <div style="color: var(--muted); font-size: 12px;">点击某行进入“薪资配置/发放”</div>
      </div>
      <table class="table" style="margin-top: 10px;">
        <thead>
          <tr>
            <th style="width: 80px;">ID</th>
            <th>姓名</th>
            <th style="width: 160px;">部门</th>
            <th style="width: 160px;">岗位</th>
            <th style="width: 160px;">状态</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="e in employees" :key="e.id" @click="selectEmployee(e)" style="cursor: pointer;">
            <td>{{ e.id }}</td>
            <td>{{ e.name }}</td>
            <td style="color: var(--muted);">{{ e.department }}</td>
            <td style="color: var(--muted);">{{ e.position }}</td>
            <td><span class="badge ok">{{ e.status }}</span></td>
          </tr>
          <tr v-if="!employees.length">
            <td colspan="5" style="color: var(--muted);">暂无数据</td>
          </tr>
        </tbody>
      </table>
    </div>

    <div v-if="selected" class="card">
      <div class="row">
        <div style="font-weight: 800;">薪资配置 / 发放（employeeId={{ selected.id }}）</div>
        <div class="spacer" />
        <button class="btn" @click="loadPayments">刷新发放记录</button>
      </div>

      <div class="row" style="gap: 10px; margin-top: 12px;">
        <div style="min-width: 200px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">period (YYYYMM)</div>
          <input class="input" v-model="period" />
        </div>
        <div style="min-width: 200px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">basicSalary</div>
          <input class="input" v-model.number="basicSalary" type="number" />
        </div>
        <div style="min-width: 200px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">bonus</div>
          <input class="input" v-model.number="bonus" type="number" />
        </div>
        <div style="min-width: 200px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">deduction</div>
          <input class="input" v-model.number="deduction" type="number" />
        </div>
        <div style="align-self: end;">
          <button class="btn" @click="upsertSalaryInfo">保存薪资</button>
        </div>
        <div style="align-self: end;">
          <button class="btn primary" @click="pay">发放</button>
        </div>
      </div>

      <div style="margin-top: 12px;">
        <div style="font-weight: 800;">发放记录</div>
        <table class="table" style="margin-top: 10px;">
          <thead>
            <tr>
              <th style="width: 80px;">ID</th>
              <th style="width: 160px;">salaryId</th>
              <th style="width: 220px;">bankAccount</th>
              <th style="width: 180px;">arrivalStatus</th>
              <th>paymentTime</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="p in payments" :key="p.id">
              <td>{{ p.id }}</td>
              <td style="font-family: var(--mono);">{{ p.salaryId }}</td>
              <td style="font-family: var(--mono); color: var(--muted);">{{ p.bankAccount }}</td>
              <td><span class="badge ok">{{ p.arrivalStatus }}</span></td>
              <td style="font-family: var(--mono); color: var(--muted);">{{ p.paymentTime }}</td>
            </tr>
            <tr v-if="!payments.length">
              <td colspan="5" style="color: var(--muted);">暂无数据</td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { api } from '../../api'
import { extractMsg, unwrap } from '../../lib/http'
import { ymNow } from '../../lib/format'
import { useUiStore } from '../../stores/ui'

const ui = useUiStore()
const loading = ref(false)

const empName = ref('Employee-A')
const department = ref('FIN')
const position = ref('Accountant')

const employees = ref<any[]>([])
const selected = ref<any | null>(null)

const period = ref(ymNow())
const basicSalary = ref(10000)
const bonus = ref(500)
const deduction = ref(0)

const payments = ref<any[]>([])

async function loadEmployees() {
  loading.value = true
  try {
    employees.value = await unwrap(api.get('/api/hr/employees'))
  } catch (e: any) {
    ui.toast('danger', '加载失败', extractMsg(e))
  } finally {
    loading.value = false
  }
}

async function createEmployee() {
  if (!empName.value.trim()) return ui.toast('warn', '提示', '请输入姓名')
  try {
    const e = await unwrap(api.post('/api/hr/employees', { name: empName.value, department: department.value, position: position.value, hireDate: new Date().toISOString().slice(0, 19) }))
    ui.toast('ok', '成功', `已创建员工 #${e.id}`)
    await loadEmployees()
  } catch (e: any) {
    ui.toast('danger', '失败', extractMsg(e))
  }
}

function selectEmployee(e: any) {
  selected.value = e
  payments.value = []
}

async function upsertSalaryInfo() {
  if (!selected.value) return
  try {
    await unwrap(
      api.post('/api/hr/salary-info', {
        employeeId: selected.value.id,
        period: period.value,
        basicSalary: basicSalary.value,
        bonus: bonus.value,
        deduction: deduction.value
      })
    )
    ui.toast('ok', '成功', '已保存薪资信息')
  } catch (e: any) {
    ui.toast('danger', '失败', extractMsg(e))
  }
}

async function pay() {
  if (!selected.value) return
  try {
    await unwrap(api.post('/api/hr/salary-payments', { employeeId: selected.value.id, period: period.value, bankAccount: 'TEST-ACCOUNT' }))
    ui.toast('ok', '成功', '已发放')
    await loadPayments()
  } catch (e: any) {
    ui.toast('danger', '失败', extractMsg(e))
  }
}

async function loadPayments() {
  if (!selected.value) return
  try {
    payments.value = await unwrap(api.get('/api/hr/salary-payments', { params: { employeeId: selected.value.id } }))
  } catch (e: any) {
    ui.toast('danger', '失败', extractMsg(e))
  }
}

onMounted(loadEmployees)
</script>









