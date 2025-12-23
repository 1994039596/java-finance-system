<template>
  <div style="display: grid; gap: 14px;">
    <div class="card">
      <div class="row">
        <div style="font-weight: 800; font-size: 18px;">客户</div>
        <div class="spacer" />
        <button class="btn" @click="load" :disabled="loading">{{ loading ? '加载中...' : '刷新' }}</button>
      </div>
      <div style="color: var(--muted); margin-top: 8px;">接口：<span class="pill">GET /api/customers</span> / <span class="pill">POST /api/customers</span></div>
    </div>

    <div class="card">
      <div class="row" style="gap: 10px;">
        <div style="min-width: 200px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">类型</div>
          <select class="select" v-model="form.type">
            <option value="BUSINESS">BUSINESS</option>
            <option value="PERSONAL">PERSONAL</option>
          </select>
        </div>
        <div style="min-width: 220px; flex: 1;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">名称</div>
          <input class="input" v-model="form.name" placeholder="Customer name" />
        </div>
        <div style="min-width: 220px; flex: 1;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">证件号/信用代码</div>
          <input class="input" v-model="form.idNumber" placeholder="ID / credit code" />
        </div>
        <div style="min-width: 180px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">信用额度</div>
          <input class="input" v-model.number="form.creditLimit" type="number" />
        </div>
      </div>
      <div class="row" style="gap: 10px; margin-top: 10px;">
        <div style="min-width: 220px; flex: 1;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">开户行（可选）</div>
          <input class="input" v-model="form.bank" placeholder="Bank" />
        </div>
        <div style="min-width: 260px; flex: 1;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">账号（可选）</div>
          <input class="input" v-model="form.accountNo" placeholder="Account No" />
        </div>
        <div style="align-self: end;">
          <button class="btn primary" @click="create" :disabled="creating">{{ creating ? '提交中...' : '新增客户' }}</button>
        </div>
      </div>
    </div>

    <div class="card">
      <table class="table">
        <thead>
          <tr>
            <th style="width: 80px;">ID</th>
            <th style="width: 120px;">类型</th>
            <th>名称</th>
            <th style="width: 220px;">证件号</th>
            <th style="width: 120px;">状态</th>
            <th style="width: 220px;">创建时间</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="c in list" :key="c.id">
            <td>{{ c.id }}</td>
            <td><span class="pill">{{ c.type }}</span></td>
            <td>{{ c.name }}</td>
            <td style="font-family: var(--mono); color: var(--muted);">{{ c.idNumber }}</td>
            <td><span class="badge" :class="c.status === 'ACTIVE' ? 'ok' : 'warn'">{{ c.status }}</span></td>
            <td style="color: var(--muted); font-family: var(--mono);">{{ c.createTime }}</td>
          </tr>
          <tr v-if="!list.length">
            <td colspan="6" style="color: var(--muted);">暂无数据</td>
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

type Customer = {
  id: number
  type: string
  name: string
  idNumber: string
  status: string
  createTime: string
}

const ui = useUiStore()
const loading = ref(false)
const creating = ref(false)
const list = ref<Customer[]>([])

const form = reactive({
  type: 'BUSINESS',
  name: '',
  idNumber: '',
  creditLimit: 50000,
  bank: 'TESTBANK',
  accountNo: ''
})

async function load() {
  loading.value = true
  try {
    list.value = await unwrap(api.get('/api/customers'))
  } catch (e: any) {
    ui.toast('danger', '加载失败', extractMsg(e))
  } finally {
    loading.value = false
  }
}

async function create() {
  if (!form.name.trim()) return ui.toast('warn', '提示', '请输入客户名称')
  if (!form.idNumber.trim()) return ui.toast('warn', '提示', '请输入证件号/信用代码')
  creating.value = true
  try {
    await unwrap(api.post('/api/customers', { ...form }))
    ui.toast('ok', '成功', '已创建客户')
    form.name = ''
    form.idNumber = ''
    form.accountNo = ''
    await load()
  } catch (e: any) {
    ui.toast('danger', '创建失败', extractMsg(e))
  } finally {
    creating.value = false
  }
}

onMounted(load)
</script>









