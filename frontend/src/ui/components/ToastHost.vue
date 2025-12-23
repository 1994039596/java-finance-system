<template>
  <div class="toast-host">
    <div v-for="t in ui.toasts" :key="t.id" class="toast" :class="t.type" @click="ui.dismiss(t.id)">
      <div class="t">{{ t.title }}</div>
      <div class="m">{{ t.message }}</div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { useUiStore } from '../stores/ui'
const ui = useUiStore()
</script>









