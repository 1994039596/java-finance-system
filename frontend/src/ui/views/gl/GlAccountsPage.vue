<template>
  <div style="display: grid; gap: 14px;">
    <div class="card">
      <div class="row">
        <div style="font-weight: 800; font-size: 18px;">会计科目</div>
        <div class="spacer" />
        <button class="btn" @click="load" :disabled="loading">{{ loading ? '加载中...' : '刷新' }}</button>
      </div>
      <div style="color: var(--muted); margin-top: 8px;">
        接口：<span class="pill">GET /api/gl/accounts?bookId=</span>
      </div>
    </div>

    <div class="card">
      <div class="row" style="gap: 10px;">
        <div style="min-width: 200px;">
          <div style="font-size: 12px; color: var(--muted); margin-bottom: 6px;">账套 bookId</div>
          <input class="input" v-model.number="bookId" type="number" />
        </div>
        <div style="align-self: end;">
          <button class="btn primary" @click="load" :disabled="loading">{{ loading ? '加载中...' : '查询科目' }}</button>
        </div>
      </div>
    </div>

    <div class="card">
      <table class="table">
        <thead>
          <tr>
            <th style="width: 80px;">ID</th>
            <th style="width: 120px;">编码</th>
            <th>名称</th>
            <th style="width: 140px;">类型</th>
            <th style="width: 120px;">常态方向</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="a in list" :key="a.id">
            <td>{{ a.id }}</td>
            <td style="font-family: var(--mono);">{{ a.code }}</td>
            <td>{{ a.name }}</td>
            <td><span class="pill">{{ a.type }}</span></td>
            <td>{{ a.normalSide }}</td>
          </tr>
          <tr v-if="!list.length">
            <td colspan="5" style="color: var(--muted);">暂无数据</td>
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

type Account = { id: number; code: string; name: string; type: string; normalSide: string }

const ui = useUiStore()
const bookId = ref(1)
const list = ref<Account[]>([])
const loading = ref(false)

async function load() {
  loading.value = true
  try {
    list.value = await unwrap(api.get('/api/gl/accounts', { params: { bookId: bookId.value } }))
  } catch (e: any) {
    ui.toast('danger', '加载失败', extractMsg(e))
  } finally {
    loading.value = false
  }
}

onMounted(load)
</script>









