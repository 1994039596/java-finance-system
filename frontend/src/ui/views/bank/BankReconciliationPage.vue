<template>
  <div style="display: grid; gap: 14px;">
    <div class="card">
      <div class="row">
        <div style="font-weight: 800; font-size: 18px;">银行对账（最小可用）</div>
        <div class="spacer" />
        <button class="btn" @click="loadStatements" :disabled="loading">{{ loading ? '加载中...' : '查询对账单' }}</button>
      </div>
      <div style="color: var(--muted); margin-top: 8px;">
        录入对账单/企业日记账，然后执行自动匹配。
      </div>
    </div>

    <div class="card">
      <div class="row" style="gap: 10px;">
        <div style="min-width: 220px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">期间 period (YYYYMM)</div>
          <input class="input" v-model="period" />
        </div>
        <div style="min-width: 260px; flex: 1;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">账号 accountNo</div>
          <input class="input" v-model="accountNo" />
        </div>
        <div style="align-self: end;">
          <button class="btn primary" @click="autoMatch">自动匹配</button>
        </div>
      </div>
    </div>

    <div class="card">
      <div style="font-weight: 800; margin-bottom: 10px;">快速录入（用于测试）</div>
      <div class="row" style="gap: 10px;">
        <div style="min-width: 220px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">流水号 bankFlowNo / voucherNo</div>
          <input class="input" v-model="flowNo" />
        </div>
        <div style="min-width: 160px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">金额</div>
          <input class="input" v-model.number="amt" type="number" />
        </div>
        <div style="min-width: 160px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">方向</div>
          <select class="select" v-model="dir">
            <option value="DEBIT">DEBIT(借)</option>
            <option value="CREDIT">CREDIT(贷)</option>
          </select>
        </div>
        <div style="align-self: end;">
          <button class="btn" @click="createStatement">录入对账单</button>
        </div>
        <div style="align-self: end;">
          <button class="btn" @click="createJournal">录入日记账</button>
        </div>
      </div>
    </div>

    <div class="card">
      <div class="row">
        <div style="font-weight: 800;">对账单</div>
        <div class="spacer" />
        <span v-if="recon" class="badge ok">MatchRate={{ recon.matchRate }} Matched={{ recon.matchedCount }}</span>
      </div>
      <table class="table" style="margin-top: 10px;">
        <thead>
          <tr>
            <th style="width: 80px;">ID</th>
            <th style="width: 160px;">日期</th>
            <th style="width: 160px;">流水号</th>
            <th>摘要</th>
            <th style="width: 120px;">借</th>
            <th style="width: 120px;">贷</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="s in statements" :key="s.id">
            <td>{{ s.id }}</td>
            <td style="font-family: var(--mono); color: var(--muted);">{{ s.transactionDate }}</td>
            <td style="font-family: var(--mono);">{{ s.bankFlowNo }}</td>
            <td style="color: var(--muted);">{{ s.summary }}</td>
            <td>{{ s.debit }}</td>
            <td>{{ s.credit }}</td>
          </tr>
          <tr v-if="!statements.length">
            <td colspan="6" style="color: var(--muted);">暂无数据</td>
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
import { ymNow } from '../../lib/format'
import { useUiStore } from '../../stores/ui'

type Statement = {
  id: number
  transactionDate: string
  bankFlowNo: string
  summary: string
  debit: number
  credit: number
}

type Recon = { reconciliationId: number; matchRate: string; matchedCount: number; unmatchedCount: number }

const ui = useUiStore()
const period = ref(ymNow())
const accountNo = ref('TEST-ACC-001')
const statements = ref<Statement[]>([])
const loading = ref(false)
const recon = ref<Recon | null>(null)

const flowNo = ref(`FLOW-${Math.random().toString(16).slice(2, 10)}`)
const amt = ref(50)
const dir = ref<'DEBIT' | 'CREDIT'>('DEBIT')

async function loadStatements() {
  loading.value = true
  try {
    statements.value = await unwrap(api.get('/api/bank/statements', { params: { period: period.value, accountNo: accountNo.value } }))
  } catch (e: any) {
    ui.toast('danger', '加载失败', extractMsg(e))
  } finally {
    loading.value = false
  }
}

async function createStatement() {
  try {
    await unwrap(
      api.post('/api/bank/statements', {
        accountNo: accountNo.value,
        period: period.value,
        transactionDate: new Date().toISOString().slice(0, 19),
        bankFlowNo: flowNo.value,
        summary: 'bank in',
        debit: dir.value === 'DEBIT' ? amt.value : 0,
        credit: dir.value === 'CREDIT' ? amt.value : 0
      })
    )
    ui.toast('ok', '成功', '已录入对账单')
    await loadStatements()
  } catch (e: any) {
    ui.toast('danger', '失败', extractMsg(e))
  }
}

async function createJournal() {
  try {
    await unwrap(
      api.post('/api/bank/journals', {
        accountNo: accountNo.value,
        voucherNo: flowNo.value,
        transactionDate: new Date().toISOString().slice(0, 19),
        summary: 'bank in',
        type: dir.value,
        amount: amt.value
      })
    )
    ui.toast('ok', '成功', '已录入企业日记账')
  } catch (e: any) {
    ui.toast('danger', '失败', extractMsg(e))
  }
}

async function autoMatch() {
  try {
    recon.value = await unwrap(api.post('/api/bank/reconciliations/auto-match', null, { params: { period: period.value, accountNo: accountNo.value } }))
    ui.toast('ok', '成功', `自动匹配完成：Matched=${recon.value.matchedCount}`)
    await loadStatements()
  } catch (e: any) {
    ui.toast('danger', '失败', extractMsg(e))
  }
}

onMounted(loadStatements)
</script>









