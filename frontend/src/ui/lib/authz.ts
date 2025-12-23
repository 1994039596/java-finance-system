import { useAuthStore } from '../stores/auth'

export function hasPerm(perm: string): boolean {
  const auth = useAuthStore()
  return auth.authorities.includes('ROLE_ADMIN') || auth.authorities.includes(perm) || auth.authorities.includes(`ROLE_${perm}`)
}









