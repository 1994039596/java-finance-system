<template>
  <div style="display: grid; gap: 14px;">
    <div class="card">
      <div class="row">
        <div style="font-weight: 800; font-size: 18px;">采购订单</div>
        <div class="spacer" />
        <button class="btn" @click="load" :disabled="loading">{{ loading ? '加载中...' : '刷新' }}</button>
      </div>
      <div style="color: var(--muted); margin-top: 8px;">接口：<span class="pill">GET/POST /api/purchase/orders</span></div>
    </div>

    <div class="card">
      <div class="row" style="gap: 10px;">
        <div style="min-width: 240px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">供应商ID</div>
          <input class="input" v-model.number="form.supplierId" type="number" />
        </div>
        <div style="flex: 1; min-width: 260px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">描述</div>
          <input class="input" v-model="form.description" placeholder="PO description" />
        </div>
        <div style="align-self: end;">
          <button class="btn primary" @click="create" :disabled="creating">{{ creating ? '提交中...' : '创建订单(2行)' }}</button>
        </div>
      </div>
      <div style="color: var(--muted); font-size: 12px; margin-top: 8px;">
        提示：此页用最小表单创建 2 条明细（cola/chips）。真实业务可在后续迭代为可编辑明细表格。
      </div>
    </div>

    <div class="card">
      <table class="table">
        <thead>
          <tr>
            <th style="width: 80px;">ID</th>
            <th style="width: 180px;">订单号</th>
            <th style="width: 110px;">供应商ID</th>
            <th style="width: 120px;">总额</th>
            <th style="width: 120px;">已付</th>
            <th style="width: 140px;">状态</th>
            <th>描述</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="o in list" :key="o.id">
            <td>{{ o.id }}</td>
            <td style="font-family: var(--mono);">{{ o.orderNo }}</td>
            <td>{{ o.supplierId }}</td>
            <td>{{ o.totalAmount }}</td>
            <td>{{ o.paidAmount }}</td>
            <td><span class="badge" :class="badgeFor(o.status)">{{ o.status }}</span></td>
            <td style="color: var(--muted);">{{ o.description }}</td>
          </tr>
          <tr v-if="!list.length">
            <td colspan="7" style="color: var(--muted);">暂无数据</td>
          </tr>
        </tbody>
      </table>
    </div>
  </div>
</template>

<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { api } from '../../api'
import { extractMsg, unwrap } from '../../lib/http'
import { useUiStore } from '../../stores/ui'

type PurchaseOrder = {
  id: number
  orderNo: string
  supplierId: number
  totalAmount: number
  paidAmount: number
  status: string
  description: string
}

const ui = useUiStore()
const loading = ref(false)
const creating = ref(false)
const list = ref<PurchaseOrder[]>([])

const form = reactive({
  supplierId: 1,
  description: 'PO from UI'
})

function badgeFor(status: string) {
  if (status === 'PAID') return 'ok'
  if (status === 'PART_PAID') return 'warn'
  return ''
}

async function load() {
  loading.value = true
  try {
    list.value = await unwrap(api.get('/api/purchase/orders'))
  } catch (e: any) {
    ui.toast('danger', '加载失败', extractMsg(e))
  } finally {
    loading.value = false
  }
}

async function create() {
  if (!form.supplierId) return ui.toast('warn', '提示', '请输入 supplierId')
  creating.value = true
  try {
    await unwrap(
      api.post('/api/purchase/orders', {
        supplierId: form.supplierId,
        description: form.description,
        lines: [
          { productName: 'cola', quantity: 10, price: 3.5, taxRate: 0.07 },
          { productName: 'chips', quantity: 5, price: 6, taxRate: 0.07 }
        ]
      })
    )
    ui.toast('ok', '成功', '已创建采购订单')
    await load()
  } catch (e: any) {
    ui.toast('danger', '创建失败', extractMsg(e))
  } finally {
    creating.value = false
  }
}

onMounted(load)
</script>









