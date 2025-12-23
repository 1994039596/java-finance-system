import { defineStore } from 'pinia'
import { api } from '../api'

type LoginResp = {
  code: number
  msg: string
  data: {
    token: string
    authorities: string[]
  }
}

type MeResp = {
  code: number
  msg: string
  data: {
    username: string
    authorities: string[]
  }
}

export const useAuthStore = defineStore('auth', {
  state: () => ({
    token: localStorage.getItem('token') || '',
    authorities: [] as string[],
    username: ''
  }),
  actions: {
    async login(username: string, password: string) {
      const resp = await api.post<LoginResp>('/api/auth/login', { username, password })
      if (resp.data.code !== 200) throw new Error(resp.data.msg || '登录失败')
      this.token = resp.data.data.token
      this.authorities = resp.data.data.authorities || []
      this.username = username
      localStorage.setItem('token', this.token)
    },
    async register(username: string, password: string, displayName?: string) {
      const resp = await api.post<LoginResp>('/api/auth/register', { username, password, displayName })
      if (resp.data.code !== 200) throw new Error(resp.data.msg || '注册失败')
      this.token = resp.data.data.token
      this.authorities = resp.data.data.authorities || []
      this.username = username
      localStorage.setItem('token', this.token)
    },
    async fetchMe() {
      if (!this.token) return
      const resp = await api.get<MeResp>('/api/auth/me')
      if (resp.data.code !== 200) throw new Error(resp.data.msg || '获取用户信息失败')
      this.username = resp.data.data.username
      this.authorities = resp.data.data.authorities || []
    },
    logout() {
      this.token = ''
      this.authorities = []
      this.username = ''
      localStorage.removeItem('token')
    }
  }
})


