<template>
  <div class="page">
    <div class="card">
      <div class="row">
        <div>
          <div class="h1">财务报表</div>
          <div class="sub">支持：利润表 / 资产负债表 / 现金流量表（按已过账分录自动汇总）</div>
        </div>
        <div class="spacer" />
        <button class="btn" @click="loadAll" :disabled="loading">{{ loading ? '加载中...' : '查询' }}</button>
      </div>
    </div>

    <div class="card">
      <div class="form-grid">
        <div>
          <div class="label">账簿ID（bookId）</div>
          <input class="input" v-model.number="bookId" type="number" />
        </div>
        <div>
          <div class="label">期间（YYYYMM）</div>
          <input class="input" v-model="period" />
        </div>
        <div>
          <div class="label">制表人（maker）</div>
          <input class="input" v-model="maker" />
        </div>
        <div class="actions">
          <button class="btn primary" @click="generateAll" :disabled="loading">生成三张报表</button>
          <button class="btn" @click="exportPdf" :disabled="loading">导出 PDF</button>
        </div>
      </div>
      <div class="hint">
        提示：如果 PDF 导出提示“缺少中文字体”，请按部署文档把字体放到服务器的 <b>deploy/fonts</b> 并配置 <b>REPORT_PDF_FONT_PATH</b>。
      </div>
    </div>

    <div class="summary-grid">
      <div class="card">
        <div class="card-title">利润表（IS）</div>
        <div class="kv">
          <div>营业收入：<b>{{ is?.revenue ?? '-' }}</b></div>
          <div>成本/费用：<b>{{ is?.expense ?? '-' }}</b></div>
          <div>净利润：<b>{{ is?.netProfit ?? '-' }}</b></div>
        </div>
      </div>
      <div class="card">
        <div class="card-title">资产负债表（BS）</div>
        <div class="kv">
          <div>资产合计：<b>{{ bs?.assets ?? '-' }}</b></div>
          <div>负债合计：<b>{{ bs?.liabilities ?? '-' }}</b></div>
          <div>所有者权益：<b>{{ bs?.equity ?? '-' }}</b></div>
          <div v-if="bs?.cashAndBankBegin != null">
            货币资金：期初 <b>{{ bs?.cashAndBankBegin }}</b>，期末 <b>{{ bs?.cashAndBankEnd }}</b>，变动 <b>{{ bs?.cashAndBankChange }}</b>
          </div>
        </div>
      </div>
      <div class="card">
        <div class="card-title">现金流量表（CF）</div>
        <div class="kv">
          <div>经营活动现金流：<b>{{ cf?.operatingFlow ?? '-' }}</b></div>
          <div>投资活动现金流：<b>{{ cf?.investingFlow ?? '-' }}</b></div>
          <div>筹资活动现金流：<b>{{ cf?.financingFlow ?? '-' }}</b></div>
          <div v-if="cf?.cashAndBankBegin != null">
            货币资金：期初 <b>{{ cf?.cashAndBankBegin }}</b>，期末 <b>{{ cf?.cashAndBankEnd }}</b>，变动 <b>{{ cf?.cashAndBankChange }}</b>
          </div>
        </div>
      </div>
    </div>

    <div class="card">
      <div class="card-title">利润表明细（按科目汇总）</div>
      <div class="detail-grid">
        <div>
          <div class="detail-title">收入</div>
          <table class="tbl">
            <thead><tr><th style="width: 110px;">科目编码</th><th>科目名称</th><th style="width: 140px; text-align: right;">金额</th></tr></thead>
            <tbody>
              <tr v-for="(r, i) in (is?.revenueLines || [])" :key="'rev-'+i">
                <td class="mono">{{ r.accountCode }}</td>
                <td>{{ r.accountName }}</td>
                <td class="num">{{ r.amount }}</td>
              </tr>
              <tr v-if="!is?.revenueLines?.length"><td colspan="3" class="empty">暂无数据</td></tr>
            </tbody>
          </table>
        </div>
        <div>
          <div class="detail-title">成本</div>
          <table class="tbl">
            <thead><tr><th style="width: 110px;">科目编码</th><th>科目名称</th><th style="width: 140px; text-align: right;">金额</th></tr></thead>
            <tbody>
              <tr v-for="(r, i) in (is?.costLines || [])" :key="'cost-'+i">
                <td class="mono">{{ r.accountCode }}</td>
                <td>{{ r.accountName }}</td>
                <td class="num">{{ r.amount }}</td>
              </tr>
              <tr v-if="!is?.costLines?.length"><td colspan="3" class="empty">暂无数据</td></tr>
            </tbody>
          </table>
        </div>
        <div>
          <div class="detail-title">费用</div>
          <table class="tbl">
            <thead><tr><th style="width: 110px;">科目编码</th><th>科目名称</th><th style="width: 140px; text-align: right;">金额</th></tr></thead>
            <tbody>
              <tr v-for="(r, i) in (is?.expenseLines || [])" :key="'exp-'+i">
                <td class="mono">{{ r.accountCode }}</td>
                <td>{{ r.accountName }}</td>
                <td class="num">{{ r.amount }}</td>
              </tr>
              <tr v-if="!is?.expenseLines?.length"><td colspan="3" class="empty">暂无数据</td></tr>
            </tbody>
          </table>
        </div>
      </div>
    </div>

    <div class="card">
      <div class="card-title">资产负债表明细（期末余额，按科目汇总）</div>
      <div class="detail-grid">
        <div>
          <div class="detail-title">资产</div>
          <table class="tbl">
            <thead><tr><th style="width: 110px;">科目编码</th><th>科目名称</th><th style="width: 140px; text-align: right;">金额</th></tr></thead>
            <tbody>
              <tr v-for="(r, i) in (bs?.assetLines || [])" :key="'asset-'+i">
                <td class="mono">{{ r.accountCode }}</td>
                <td>{{ r.accountName }}</td>
                <td class="num">{{ r.amount }}</td>
              </tr>
              <tr v-if="!bs?.assetLines?.length"><td colspan="3" class="empty">暂无数据</td></tr>
            </tbody>
          </table>
        </div>
        <div>
          <div class="detail-title">负债</div>
          <table class="tbl">
            <thead><tr><th style="width: 110px;">科目编码</th><th>科目名称</th><th style="width: 140px; text-align: right;">金额</th></tr></thead>
            <tbody>
              <tr v-for="(r, i) in (bs?.liabilityLines || [])" :key="'liab-'+i">
                <td class="mono">{{ r.accountCode }}</td>
                <td>{{ r.accountName }}</td>
                <td class="num">{{ r.amount }}</td>
              </tr>
              <tr v-if="!bs?.liabilityLines?.length"><td colspan="3" class="empty">暂无数据</td></tr>
            </tbody>
          </table>
        </div>
        <div>
          <div class="detail-title">所有者权益</div>
          <table class="tbl">
            <thead><tr><th style="width: 110px;">科目编码</th><th>科目名称</th><th style="width: 140px; text-align: right;">金额</th></tr></thead>
            <tbody>
              <tr v-for="(r, i) in (bs?.equityLines || [])" :key="'eq-'+i">
                <td class="mono">{{ r.accountCode }}</td>
                <td>{{ r.accountName }}</td>
                <td class="num">{{ r.amount }}</td>
              </tr>
              <tr v-if="!bs?.equityLines?.length"><td colspan="3" class="empty">暂无数据</td></tr>
            </tbody>
          </table>
        </div>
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
const bookId = ref(1)
const period = ref(ymNow())
const maker = ref('ui')
const loading = ref(false)

const is = ref<any>(null)
const bs = ref<any>(null)
const cf = ref<any>(null)

async function loadAll() {
  loading.value = true
  try {
    is.value = await unwrap(api.get('/api/reports/is', { params: { bookId: bookId.value, period: period.value } }))
    bs.value = await unwrap(api.get('/api/reports/bs', { params: { bookId: bookId.value, period: period.value } }))
    cf.value = await unwrap(api.get('/api/reports/cf', { params: { bookId: bookId.value, period: period.value } }))
  } catch (e: any) {
    ui.toast('danger', '失败', extractMsg(e))
  } finally {
    loading.value = false
  }
}

async function generateAll() {
  loading.value = true
  try {
    is.value = await unwrap(api.post('/api/reports/is', null, { params: { bookId: bookId.value, period: period.value, maker: maker.value } }))
    bs.value = await unwrap(api.post('/api/reports/bs', null, { params: { bookId: bookId.value, period: period.value, maker: maker.value } }))
    cf.value = await unwrap(api.post('/api/reports/cf', null, { params: { bookId: bookId.value, period: period.value, maker: maker.value } }))
    ui.toast('ok', '成功', '已生成三张报表')
  } catch (e: any) {
    ui.toast('danger', '失败', extractMsg(e))
  } finally {
    loading.value = false
  }
}

async function exportPdf() {
  loading.value = true
  try {
    const resp = await api.get('/api/reports/export/pdf', {
      params: { bookId: bookId.value, period: period.value },
      responseType: 'blob'
    })

    const contentType = String(resp.headers?.['content-type'] ?? '')
    if (contentType.includes('application/json')) {
      // 后端返回了 JSON 错误（例如 period 没有报表），这里把 blob 读出来展示
      const txt = await (resp.data as Blob).text()
      try {
        const j = JSON.parse(txt)
        throw new Error(j?.msg || j?.message || '导出失败')
      } catch {
        throw new Error(txt || '导出失败')
      }
    }

    const blob = new Blob([resp.data], { type: 'application/pdf' })
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = `reports-${period.value}.pdf`
    document.body.appendChild(a)
    a.click()
    a.remove()
    URL.revokeObjectURL(url)

    ui.toast('ok', '成功', 'PDF 已开始下载')
  } catch (e: any) {
    ui.toast('danger', '失败', extractMsg(e))
  } finally {
    loading.value = false
  }
}

onMounted(loadAll)
</script>

<style scoped>
.page {
  display: grid;
  gap: 14px;
}
.h1 {
  font-weight: 900;
  font-size: 18px;
}
.sub {
  color: var(--muted);
  margin-top: 6px;
}
.label {
  font-size: 12px;
  color: var(--muted);
  margin-bottom: 6px;
}
.hint {
  margin-top: 10px;
  color: var(--muted);
  font-size: 12px;
}
.form-grid {
  display: grid;
  gap: 10px;
  grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
  align-items: end;
}
.actions {
  display: flex;
  gap: 10px;
  justify-content: flex-end;
  flex-wrap: wrap;
}
.summary-grid {
  display: grid;
  gap: 14px;
  grid-template-columns: repeat(auto-fit, minmax(280px, 1fr));
}
.card-title {
  font-weight: 800;
}
.kv {
  color: var(--muted);
  margin-top: 8px;
  display: grid;
  gap: 6px;
}
.detail-grid {
  display: grid;
  gap: 14px;
  grid-template-columns: repeat(auto-fit, minmax(320px, 1fr));
  margin-top: 12px;
}
.detail-title {
  font-weight: 800;
  margin: 4px 0 8px;
}
.tbl {
  width: 100%;
  border-collapse: separate;
  border-spacing: 0;
  border: 1px solid var(--border);
  border-radius: 12px;
  overflow: hidden;
}
.tbl th,
.tbl td {
  padding: 10px 10px;
  border-bottom: 1px solid var(--border);
}
.tbl thead th {
  background: rgba(255, 255, 255, 0.03);
  color: var(--muted);
  font-weight: 700;
  font-size: 12px;
  text-align: left;
}
.tbl tbody tr:last-child td {
  border-bottom: 0;
}
.mono {
  font-family: var(--mono);
}
.num {
  text-align: right;
  font-variant-numeric: tabular-nums;
}
.empty {
  color: var(--muted);
  text-align: center;
  padding: 14px 10px;
}
</style>





