<template>
  <div style="display: grid; gap: 14px;">
    <div class="card">
      <div class="row">
        <div style="font-weight: 800; font-size: 18px;">采购支付</div>
        <div class="spacer" />
        <button class="btn" @click="loadPayments" :disabled="loading">{{ loading ? '加载中...' : '刷新' }}</button>
      </div>
      <div style="color: var(--muted); margin-top: 8px;">接口：<span class="pill">POST /api/payments</span> / <span class="pill">GET /api/payments?poId=</span></div>
    </div>

    <div class="card">
      <div class="row" style="gap: 10px;">
        <div style="min-width: 220px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">采购订单ID (poId)</div>
          <input class="input" v-model.number="poId" type="number" />
        </div>
        <div style="min-width: 220px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">金额</div>
          <input class="input" v-model.number="amount" type="number" />
        </div>
        <div style="min-width: 180px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">方式</div>
          <select class="select" v-model="method">
            <option value="BANK">BANK</option>
            <option value="CASH">CASH</option>
            <option value="ALIPAY">ALIPAY</option>
            <option value="WX">WX</option>
          </select>
        </div>
        <div style="min-width: 260px; flex: 1;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">银行账号（可选）</div>
          <input class="input" v-model="bankAccount" placeholder="TEST-ACCOUNT" />
        </div>
        <div style="align-self: end;">
          <button class="btn primary" @click="createPayment" :disabled="creating">{{ creating ? '提交中...' : '创建支付' }}</button>
        </div>
      </div>
    </div>

    <div class="card">
      <table class="table">
        <thead>
          <tr>
            <th style="width: 80px;">ID</th>
            <th style="width: 160px;">支付号</th>
            <th style="width: 120px;">订单ID</th>
            <th style="width: 120px;">供应商ID</th>
            <th style="width: 120px;">金额</th>
            <th style="width: 120px;">方式</th>
            <th style="width: 160px;">状态</th>
            <th style="width: 220px;">时间</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="p in list" :key="p.id">
            <td>{{ p.id }}</td>
            <td style="font-family: var(--mono);">{{ p.paymentNo }}</td>
            <td>{{ p.poId }}</td>
            <td>{{ p.supplierId }}</td>
            <td>{{ p.amount }}</td>
            <td><span class="pill">{{ p.method }}</span></td>
            <td><span class="badge ok">{{ p.status }}</span></td>
            <td style="color: var(--muted); font-family: var(--mono);">{{ p.payDate }}</td>
          </tr>
          <tr v-if="!list.length">
            <td colspan="8" style="color: var(--muted);">暂无数据（请输入 poId 并刷新）</td>
          </tr>
        </tbody>
      </table>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { api } from '../../api'
import { extractMsg, unwrap } from '../../lib/http'
import { useUiStore } from '../../stores/ui'

type Payment = {
  id: number
  paymentNo: string
  poId: number
  supplierId: number
  amount: number
  method: string
  status: string
  payDate: string
}

const ui = useUiStore()
const poId = ref<number>(1)
const amount = ref<number>(10)
const method = ref('BANK')
const bankAccount = ref('TEST-ACCOUNT')

const loading = ref(false)
const creating = ref(false)
const list = ref<Payment[]>([])

async function loadPayments() {
  if (!poId.value) return ui.toast('warn', '提示', '请输入 poId')
  loading.value = true
  try {
    list.value = await unwrap(api.get('/api/payments', { params: { poId: poId.value } }))
  } catch (e: any) {
    ui.toast('danger', '加载失败', extractMsg(e))
  } finally {
    loading.value = false
  }
}

async function createPayment() {
  if (!poId.value) return ui.toast('warn', '提示', '请输入 poId')
  if (!amount.value || amount.value <= 0) return ui.toast('warn', '提示', '金额必须 > 0')
  creating.value = true
  try {
    await unwrap(
      api.post('/api/payments', {
        poId: poId.value,
        amount: amount.value,
        method: method.value,
        bankAccount: bankAccount.value,
        remark: 'from UI'
      })
    )
    ui.toast('ok', '成功', '支付已创建（并自动生成/过账凭证）')
    await loadPayments()
  } catch (e: any) {
    ui.toast('danger', '创建失败', extractMsg(e))
  } finally {
    creating.value = false
  }
}
</script>









