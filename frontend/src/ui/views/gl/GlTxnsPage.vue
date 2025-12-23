<template>
  <div style="display: grid; gap: 14px;">
    <div class="card">
      <div class="row">
        <div style="font-weight: 800; font-size: 18px;">凭证/分录</div>
        <div class="spacer" />
        <button class="btn" @click="load" :disabled="loading">{{ loading ? '加载中...' : '刷新' }}</button>
      </div>
      <div style="color: var(--muted); margin-top: 8px;">
        接口：<span class="pill">GET /api/gl/txns?bookId=</span> / <span class="pill">POST /api/gl/txns</span> / <span class="pill">POST /api/gl/txns/{id}/post</span>
      </div>
    </div>

    <div class="card">
      <div class="row" style="gap: 10px;">
        <div style="min-width: 200px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">账套 bookId</div>
          <input class="input" v-model.number="bookId" type="number" />
        </div>
        <div style="flex: 1; min-width: 260px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">描述</div>
          <input class="input" v-model="desc" placeholder="Txn description" />
        </div>
        <div style="min-width: 180px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">借方科目ID</div>
          <input class="input" v-model.number="drAccountId" type="number" />
        </div>
        <div style="min-width: 180px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">贷方科目ID</div>
          <input class="input" v-model.number="crAccountId" type="number" />
        </div>
        <div style="min-width: 160px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">金额</div>
          <input class="input" v-model.number="amount" type="number" />
        </div>
        <div style="align-self: end;">
          <button class="btn primary" @click="create" :disabled="creating">{{ creating ? '提交中...' : '创建(借贷各1行)' }}</button>
        </div>
      </div>
      <div style="color: var(--muted); font-size: 12px; margin-top: 8px;">
        科目ID 可在「会计科目」页查询（默认 1001/5001 会存在）。
      </div>
    </div>

    <div class="card">
      <table class="table">
        <thead>
          <tr>
            <th style="width: 80px;">ID</th>
            <th style="width: 150px;">日期</th>
            <th style="width: 120px;">状态</th>
            <th>描述</th>
            <th style="width: 160px;">操作</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="t in list" :key="t.id">
            <td>{{ t.id }}</td>
            <td style="font-family: var(--mono); color: var(--muted);">{{ t.txnDate }}</td>
            <td><span class="badge" :class="t.status === 'POSTED' ? 'ok' : 'warn'">{{ t.status }}</span></td>
            <td style="color: var(--muted);">{{ t.description }}</td>
            <td class="row" style="gap: 8px;">
              <button class="btn" @click="view(t.id)">详情</button>
              <button class="btn primary" @click="post(t.id)" :disabled="t.status === 'POSTED'">过账</button>
            </td>
          </tr>
          <tr v-if="!list.length">
            <td colspan="5" style="color: var(--muted);">暂无数据</td>
          </tr>
        </tbody>
      </table>
    </div>

    <div v-if="detail" class="card">
      <div class="row">
        <div style="font-weight: 800;">凭证详情 #{{ detail.id }}</div>
        <div class="spacer" />
        <button class="btn" @click="detail = null">关闭</button>
      </div>
      <pre style="margin: 10px 0 0; font-family: var(--mono); font-size: 12px; background: rgba(255,255,255,0.03); padding: 10px; border-radius: 12px; border: 1px solid var(--border); overflow: auto;">{{ JSON.stringify(detail, null, 2) }}</pre>
    </div>
  </div>
</template>

<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { api } from '../../api'
import { extractMsg, unwrap } from '../../lib/http'
import { useUiStore } from '../../stores/ui'

type TxnListItem = { id: number; bookId: number; txnDate: string; description: string; status: string }
type TxnDetail = any

const ui = useUiStore()
const bookId = ref(1)
const list = ref<TxnListItem[]>([])
const detail = ref<TxnDetail | null>(null)
const loading = ref(false)
const creating = ref(false)

const desc = ref('GL txn from UI')
const drAccountId = ref(1) // default 1001
const crAccountId = ref(4) // default 5001
const amount = ref(100)

async function load() {
  loading.value = true
  try {
    list.value = await unwrap(api.get('/api/gl/txns', { params: { bookId: bookId.value } }))
  } catch (e: any) {
    ui.toast('danger', '加载失败', extractMsg(e))
  } finally {
    loading.value = false
  }
}

async function create() {
  if (!drAccountId.value || !crAccountId.value) return ui.toast('warn', '提示', '请输入借/贷科目ID')
  creating.value = true
  try {
    await unwrap(
      api.post('/api/gl/txns', {
        bookId: bookId.value,
        description: desc.value,
        splits: [
          { accountId: drAccountId.value, summary: 'DR', side: 'DR', amount: amount.value },
          { accountId: crAccountId.value, summary: 'CR', side: 'CR', amount: amount.value }
        ]
      })
    )
    ui.toast('ok', '成功', '已创建凭证（草稿）')
    await load()
  } catch (e: any) {
    ui.toast('danger', '创建失败', extractMsg(e))
  } finally {
    creating.value = false
  }
}

async function post(id: number) {
  try {
    await unwrap(api.post(`/api/gl/txns/${id}/post`))
    ui.toast('ok', '成功', `已过账 #${id}`)
    await load()
  } catch (e: any) {
    ui.toast('danger', '过账失败', extractMsg(e))
  }
}

async function view(id: number) {
  try {
    detail.value = await unwrap(api.get(`/api/gl/txns/${id}`))
  } catch (e: any) {
    ui.toast('danger', '加载失败', extractMsg(e))
  }
}

onMounted(load)
</script>









