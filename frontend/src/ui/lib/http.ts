import type { AxiosResponse } from 'axios'

export type ApiResult<T> = { code: number; msg: string; data: T }

export function extractMsg(err: any): string {
  const m =
    err?.response?.data?.msg ??
    err?.response?.data?.message ??
    err?.message ??
    (typeof err === 'string' ? err : '')
  return String(m || '请求失败')
}

export async function unwrap<T>(p: Promise<AxiosResponse<ApiResult<T>>>): Promise<T> {
  const resp = await p
  if (resp.data?.code !== 200) throw new Error(resp.data?.msg || '请求失败')
  return resp.data.data
}









