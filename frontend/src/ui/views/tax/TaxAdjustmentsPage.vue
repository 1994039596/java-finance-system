<template>
  <div style="display: grid; gap: 14px;">
    <div class="card">
      <div class="row">
        <div style="font-weight: 800; font-size: 18px;">税率调整</div>
        <div class="spacer" />
        <button class="btn" @click="load" :disabled="loading">{{ loading ? '加载中...' : '刷新' }}</button>
      </div>
      <div style="color: var(--muted); margin-top: 8px;">接口：<span class="pill">/api/tax/adjustments</span></div>
    </div>

    <div class="card">
      <div class="row" style="gap: 10px;">
        <div style="min-width: 220px; flex: 1;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">范围 scope</div>
          <input class="input" v-model="scope" />
        </div>
        <div style="min-width: 160px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">旧税率</div>
          <input class="input" v-model.number="oldRate" type="number" step="0.000001" />
        </div>
        <div style="min-width: 160px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">新税率</div>
          <input class="input" v-model.number="newRate" type="number" step="0.000001" />
        </div>
        <div style="min-width: 220px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">生效时间</div>
          <input class="input" v-model="effectiveDate" placeholder="YYYY-MM-DDTHH:mm:ss" />
        </div>
      </div>
      <div class="row" style="gap: 10px; margin-top: 10px;">
        <div style="flex: 1;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">原因 reason</div>
          <input class="input" v-model="reason" />
        </div>
        <div style="align-self: end;">
          <button class="btn primary" @click="create" :disabled="creating">{{ creating ? '提交中...' : '提交调整' }}</button>
        </div>
      </div>
    </div>

    <div class="card">
      <table class="table">
        <thead>
          <tr>
            <th style="width: 80px;">ID</th>
            <th>scope</th>
            <th style="width: 130px;">old</th>
            <th style="width: 130px;">new</th>
            <th style="width: 200px;">effective</th>
            <th style="width: 140px;">status</th>
            <th style="width: 240px;">操作</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="a in list" :key="a.id">
            <td>{{ a.id }}</td>
            <td style="color: var(--muted);">{{ a.scope }}</td>
            <td>{{ a.oldRate }}</td>
            <td>{{ a.newRate }}</td>
            <td style="font-family: var(--mono); color: var(--muted);">{{ a.effectiveDate }}</td>
            <td><span class="badge" :class="badgeFor(a.status)">{{ a.status }}</span></td>
            <td class="row" style="gap: 8px;">
              <button class="btn" @click="approve(a.id)" :disabled="a.status !== 'SUBMITTED'">Approve</button>
              <button class="btn" @click="reject(a.id)" :disabled="a.status !== 'SUBMITTED'">Reject</button>
              <button class="btn primary" @click="applyAdj(a.id)" :disabled="a.status !== 'APPROVED'">Apply</button>
            </td>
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
import { onMounted, ref } from 'vue'
import { api } from '../../api'
import { extractMsg, unwrap } from '../../lib/http'
import { useUiStore } from '../../stores/ui'

type Adj = any

const ui = useUiStore()
const list = ref<Adj[]>([])
const loading = ref(false)
const creating = ref(false)

const scope = ref('ALL')
const oldRate = ref(0.07)
const newRate = ref(0.06)
const effectiveDate = ref(new Date().toISOString().slice(0, 19))
const reason = ref('from UI')

function badgeFor(s: string) {
  if (s === 'EFFECTIVE') return 'ok'
  if (s === 'APPROVED') return 'warn'
  if (s === 'REJECTED') return 'danger'
  return ''
}

async function load() {
  loading.value = true
  try {
    list.value = await unwrap(api.get('/api/tax/adjustments'))
  } catch (e: any) {
    ui.toast('danger', '加载失败', extractMsg(e))
  } finally {
    loading.value = false
  }
}

async function create() {
  creating.value = true
  try {
    await unwrap(
      api.post('/api/tax/adjustments', {
        scope: scope.value,
        oldRate: oldRate.value,
        newRate: newRate.value,
        effectiveDate: effectiveDate.value,
        reason: reason.value
      })
    )
    ui.toast('ok', '成功', '已提交调整')
    await load()
  } catch (e: any) {
    ui.toast('danger', '失败', extractMsg(e))
  } finally {
    creating.value = false
  }
}

async function approve(id: number) {
  try {
    await unwrap(api.post(`/api/tax/adjustments/${id}/approve`))
    ui.toast('ok', '成功', `已审核通过 #${id}`)
    await load()
  } catch (e: any) {
    ui.toast('danger', '失败', extractMsg(e))
  }
}
async function reject(id: number) {
  try {
    await unwrap(api.post(`/api/tax/adjustments/${id}/reject`))
    ui.toast('ok', '成功', `已驳回 #${id}`)
    await load()
  } catch (e: any) {
    ui.toast('danger', '失败', extractMsg(e))
  }
}
async function applyAdj(id: number) {
  try {
    await unwrap(api.post(`/api/tax/adjustments/${id}/apply`))
    ui.toast('ok', '成功', `已生效 #${id}`)
    await load()
  } catch (e: any) {
    ui.toast('danger', '失败', extractMsg(e))
  }
}

onMounted(load)
</script>









