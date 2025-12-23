<template>
  <div style="display: grid; gap: 14px;">
    <div class="card">
      <div class="row">
        <div style="font-weight: 800; font-size: 18px;">供应商（增强版）</div>
        <div class="spacer" />
        <button class="btn" @click="load" :disabled="loading">{{ loading ? '加载中...' : '刷新' }}</button>
      </div>
      <div style="color: var(--muted); margin-top: 8px;">接口：<span class="pill">GET /api/suppliers</span> / <span class="pill">POST /api/suppliers</span></div>
    </div>

    <div class="card">
      <div class="row" style="gap: 10px;">
        <div style="min-width: 240px; flex: 1;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">名称</div>
          <input class="input" v-model="form.name" placeholder="Supplier name" />
        </div>
        <div style="min-width: 200px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">信用额度</div>
          <input class="input" v-model.number="form.creditLimit" type="number" />
        </div>
        <div style="min-width: 200px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">账期（天）</div>
          <input class="input" v-model.number="form.payTermDays" type="number" />
        </div>
        <div style="min-width: 160px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">状态</div>
          <select class="select" v-model="form.status">
            <option value="ACTIVE">ACTIVE</option>
            <option value="INACTIVE">INACTIVE</option>
          </select>
        </div>
        <div style="align-self: end;">
          <button class="btn primary" @click="create" :disabled="creating">{{ creating ? '提交中...' : '新增' }}</button>
        </div>
      </div>
    </div>

    <div class="card">
      <table class="table">
        <thead>
          <tr>
            <th style="width: 80px;">ID</th>
            <th>名称</th>
            <th style="width: 120px;">状态</th>
            <th style="width: 140px;">信用额度</th>
            <th style="width: 110px;">账期(天)</th>
            <th style="width: 220px;">更新时间</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="s in list" :key="s.id">
            <td>{{ s.id }}</td>
            <td>{{ s.name }}</td>
            <td>
              <span class="badge" :class="s.status === 'ACTIVE' ? 'ok' : 'warn'">{{ s.status }}</span>
            </td>
            <td>{{ s.creditLimit }}</td>
            <td>{{ s.payTermDays }}</td>
            <td style="color: var(--muted); font-family: var(--mono);">{{ s.updatedAt }}</td>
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

type Supplier = {
  id: number
  name: string
  status: string
  creditLimit: number
  payTermDays: number
  updatedAt: string
}

const ui = useUiStore()
const loading = ref(false)
const creating = ref(false)
const list = ref<Supplier[]>([])

const form = reactive({
  name: '',
  creditLimit: 50000,
  payTermDays: 30,
  status: 'ACTIVE'
})

async function load() {
  loading.value = true
  try {
    list.value = await unwrap(api.get('/api/suppliers'))
  } catch (e: any) {
    ui.toast('danger', '加载失败', extractMsg(e))
  } finally {
    loading.value = false
  }
}

async function create() {
  if (!form.name.trim()) return ui.toast('warn', '提示', '请输入供应商名称')
  creating.value = true
  try {
    await unwrap(api.post('/api/suppliers', { ...form }))
    ui.toast('ok', '成功', '已创建供应商')
    form.name = ''
    await load()
  } catch (e: any) {
    ui.toast('danger', '创建失败', extractMsg(e))
  } finally {
    creating.value = false
  }
}

onMounted(load)
</script>









