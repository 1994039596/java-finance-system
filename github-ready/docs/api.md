# API 文档（后端）

## 统一约定

- **统一前缀**：主要业务接口均以 `/api` 开头（老接口 `/order/*`、`/supplier/*` 仍保留，并额外兼容 `/api/order/*`、`/api/supplier/*`）。
- **认证方式**：登录后拿到 JWT，后续请求统一带 Header：
  - `Authorization: Bearer <token>`
- **统一返回**：`Result{ code, msg, data }`

## 认证（Auth）

- `POST /api/auth/login`
- `POST /api/auth/register`（开放注册：默认赋予 VIEWER）
- `GET /api/auth/me`

## 供应商（增强版 fin_supplier）

- `POST /api/suppliers`
- `GET /api/suppliers`
- `GET /api/suppliers/{id}`

## 采购订单（fin_purchase_order）

- `POST /api/purchase/orders`
- `GET /api/purchase/orders`
- `GET /api/purchase/orders/{id}`

## 采购支付（fin_payment）

- `POST /api/payments`
- `GET /api/payments?poId=xxx`

## 总账/分录（gl_txn/gl_split/gl_account）

- `GET /api/gl/accounts?bookId=1`
- `POST /api/gl/txns`
- `GET /api/gl/txns?bookId=1`
- `GET /api/gl/txns/{id}`
- `POST /api/gl/txns/{id}/post`

## 客户管理（fin_customer*）

- `POST /api/customers`
- `GET /api/customers`
- `GET /api/customers/{id}`

## 银行对账（fin_bank_statement/fin_enterprise_journal/fin_reconciliation）

- `POST /api/bank/statements`
- `GET /api/bank/statements?period=YYYYMM&accountNo=xxx`
- `POST /api/bank/journals`
- `POST /api/bank/reconciliations/auto-match?period=YYYYMM&accountNo=xxx`

## 报表（fin_report + IS/BS/CF）

- `POST /api/reports/is?bookId=1&period=YYYYMM&maker=xxx`
- `POST /api/reports/bs?bookId=1&period=YYYYMM&maker=xxx`
- `POST /api/reports/cf?bookId=1&period=YYYYMM&maker=xxx`
- `GET /api/reports/is?period=YYYYMM`
- `GET /api/reports/bs?period=YYYYMM`
- `GET /api/reports/cf?period=YYYYMM`

## 税率调整（fin_tax_adjustment）

- `POST /api/tax/adjustments`
- `GET /api/tax/adjustments`
- `POST /api/tax/adjustments/{id}/approve`
- `POST /api/tax/adjustments/{id}/reject`
- `POST /api/tax/adjustments/{id}/apply`

## 员工/薪资（hr_*）

- `POST /api/hr/employees`
- `GET /api/hr/employees`
- `POST /api/hr/salary-info`
- `GET /api/hr/salary-info?employeeId=xxx`
- `POST /api/hr/salary-payments`
- `GET /api/hr/salary-payments?employeeId=xxx`

## 老接口（兼容保留）

- 订单：`/order/add`、`/order/list`（也可用 `/api/order/add`、`/api/order/list`）
- 供应商：`/supplier/add`、`/supplier/list`（也可用 `/api/supplier/add`、`/api/supplier/list`）


