import { defineStore } from 'pinia'

export type ToastType = 'ok' | 'danger' | 'warn'
export type Toast = { id: string; type: ToastType; title: string; message: string; ts: number }

export const useUiStore = defineStore('ui', {
  state: () => ({
    toasts: [] as Toast[]
  }),
  actions: {
    toast(type: ToastType, title: string, message: string) {
      const id = `${Date.now()}-${Math.random().toString(16).slice(2)}`
      this.toasts.push({ id, type, title, message, ts: Date.now() })
      setTimeout(() => this.dismiss(id), 4500)
    },
    dismiss(id: string) {
      this.toasts = this.toasts.filter((t) => t.id !== id)
    }
  }
})









