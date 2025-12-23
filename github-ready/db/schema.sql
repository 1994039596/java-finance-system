-- 财务会计系统 MySQL 8 建表脚本（工程化增强版）
-- 说明：
-- 1) 金额统一 DECIMAL(18,2)，避免 float 精度问题
-- 2) 统一审计字段：created_at/created_by/updated_at/updated_by/is_deleted
-- 3) 文档中的 Transaction/Split/Account/Tax 等表名在 MySQL 中可能与关键字冲突，
--    这里使用前缀 gl_/fin_ 进行规避；你也可以按团队规范改名。

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- 如果你在客户端里未手动选中数据库，会报 1046(No database selected)
-- 这里默认使用 supermarket_finance，你也可以改成自己的库名
CREATE DATABASE IF NOT EXISTS supermarket_finance DEFAULT CHARSET utf8mb4;
USE supermarket_finance;

-- ----------------------------
-- 兼容表（用于当前已有的 OrderEntity/SupplierEntity）
-- 说明：现有代码使用 @TableName("t_order")/@TableName("t_supplier")
--      字段映射依赖 mybatis-plus 的下划线转驼峰配置：
--      orderNo -> order_no, supplierId -> supplier_id, totalAmount -> total_amount, createTime -> create_time
-- ----------------------------
CREATE TABLE IF NOT EXISTS t_supplier (
  id            BIGINT PRIMARY KEY AUTO_INCREMENT,
  supplier_name VARCHAR(255) NOT NULL,
  contact_phone VARCHAR(64)  NULL,
  address       VARCHAR(255) NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS t_order (
  id           BIGINT PRIMARY KEY AUTO_INCREMENT,
  order_no     VARCHAR(64)  NOT NULL,
  supplier_id  BIGINT       NOT NULL,
  total_amount DECIMAL(18,2) NOT NULL DEFAULT 0.00,
  create_time  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  KEY idx_order_no (order_no),
  KEY idx_order_supplier (supplier_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ----------------------------
-- 0. RBAC（权限）
-- ----------------------------
CREATE TABLE IF NOT EXISTS sys_user (
  id            BIGINT PRIMARY KEY AUTO_INCREMENT,
  username      VARCHAR(64)  NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  display_name  VARCHAR(64)  NOT NULL,
  phone         VARCHAR(32)  NULL,
  email         VARCHAR(128) NULL,
  status        TINYINT      NOT NULL DEFAULT 1, -- 1启用 0停用
  last_login_at DATETIME     NULL,
  created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by    BIGINT       NULL,
  updated_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by    BIGINT       NULL,
  is_deleted    TINYINT      NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS sys_role (
  id         BIGINT PRIMARY KEY AUTO_INCREMENT,
  code       VARCHAR(64)  NOT NULL UNIQUE,
  name       VARCHAR(64)  NOT NULL,
  created_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by BIGINT       NULL,
  updated_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by BIGINT       NULL,
  is_deleted TINYINT      NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS sys_perm (
  id         BIGINT PRIMARY KEY AUTO_INCREMENT,
  code       VARCHAR(128) NOT NULL UNIQUE, -- 如 purchase:order:create
  name       VARCHAR(128) NOT NULL,
  created_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by BIGINT       NULL,
  updated_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by BIGINT       NULL,
  is_deleted TINYINT      NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS sys_user_role (
  id         BIGINT PRIMARY KEY AUTO_INCREMENT,
  user_id    BIGINT NOT NULL,
  role_id    BIGINT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by BIGINT NULL,
  UNIQUE KEY uk_user_role (user_id, role_id),
  KEY idx_ur_user (user_id),
  KEY idx_ur_role (role_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS sys_role_perm (
  id         BIGINT PRIMARY KEY AUTO_INCREMENT,
  role_id    BIGINT NOT NULL,
  perm_id    BIGINT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by BIGINT NULL,
  UNIQUE KEY uk_role_perm (role_id, perm_id),
  KEY idx_rp_role (role_id),
  KEY idx_rp_perm (perm_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ----------------------------
-- 1. 账簿 / 科目（总账核心）
-- ----------------------------
CREATE TABLE IF NOT EXISTS fin_book (
  id          BIGINT PRIMARY KEY AUTO_INCREMENT,
  name        VARCHAR(128) NOT NULL,
  book_date   DATETIME     NOT NULL,
  base_ccy    VARCHAR(16)  NOT NULL DEFAULT 'CNY',
  status      TINYINT      NOT NULL DEFAULT 1,
  created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by  BIGINT       NULL,
  updated_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by  BIGINT       NULL,
  is_deleted  TINYINT      NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS gl_account (
  id           BIGINT PRIMARY KEY AUTO_INCREMENT,
  book_id      BIGINT       NOT NULL,
  code         VARCHAR(64)  NOT NULL,
  name         VARCHAR(128) NOT NULL,
  type         VARCHAR(32)  NOT NULL, -- ASSET/LIABILITY/EQUITY/REVENUE/COST/EXPENSE/CASHFLOW
  parent_id    BIGINT       NULL,
  normal_side  VARCHAR(8)   NOT NULL DEFAULT 'DR', -- DR/CR
  status       TINYINT      NOT NULL DEFAULT 1, -- 1启用 0停用
  created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by   BIGINT       NULL,
  updated_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by   BIGINT       NULL,
  is_deleted   TINYINT      NOT NULL DEFAULT 0,
  UNIQUE KEY uk_account_book_code (book_id, code),
  KEY idx_account_book_parent (book_id, parent_id),
  KEY idx_account_book_type (book_id, type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 凭证/交易（对应文档 Transaction）
CREATE TABLE IF NOT EXISTS gl_txn (
  id            BIGINT PRIMARY KEY AUTO_INCREMENT,
  book_id       BIGINT NOT NULL,
  source_type   VARCHAR(32) NULL,   -- PURCHASE_ORDER / PAYMENT / MANUAL / SALES_ORDER...
  source_id     BIGINT NULL,
  txn_date      DATETIME NOT NULL,
  description   VARCHAR(255) NULL,
  status        VARCHAR(16) NOT NULL DEFAULT 'DRAFT', -- DRAFT/POSTED/REVERSED
  posted_at     DATETIME NULL,
  posted_by     BIGINT NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by    BIGINT NULL,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by    BIGINT NULL,
  is_deleted    TINYINT NOT NULL DEFAULT 0,
  KEY idx_txn_book_date (book_id, txn_date),
  KEY idx_txn_source (source_type, source_id),
  KEY idx_txn_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 分录行（对应文档 Split）
CREATE TABLE IF NOT EXISTS gl_split (
  id           BIGINT PRIMARY KEY AUTO_INCREMENT,
  txn_id       BIGINT NOT NULL,
  account_id   BIGINT NOT NULL,
  summary      VARCHAR(255) NOT NULL,
  side         VARCHAR(2)   NOT NULL, -- DR/CR
  quantity     DECIMAL(18,4) NOT NULL DEFAULT 1.0000,
  price        DECIMAL(18,6) NOT NULL DEFAULT 0.000000,
  amount       DECIMAL(18,2) NOT NULL, -- 金额（本位币）
  created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by   BIGINT NULL,
  updated_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by   BIGINT NULL,
  is_deleted   TINYINT NOT NULL DEFAULT 0,
  KEY idx_split_txn (txn_id),
  KEY idx_split_account (account_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 税（对应文档 Tax/TaxLine），按分录行挂接
CREATE TABLE IF NOT EXISTS fin_tax (
  id         BIGINT PRIMARY KEY AUTO_INCREMENT,
  split_id   BIGINT NOT NULL,
  name       VARCHAR(64) NOT NULL,
  tax_date   DATETIME NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by BIGINT NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by BIGINT NULL,
  is_deleted TINYINT NOT NULL DEFAULT 0,
  KEY idx_tax_split (split_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS fin_tax_line (
  id        BIGINT PRIMARY KEY AUTO_INCREMENT,
  tax_id    BIGINT NOT NULL,
  name      VARCHAR(64) NOT NULL,
  tax_rate  DECIMAL(9,6) NOT NULL, -- 0.070000
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by BIGINT NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by BIGINT NULL,
  is_deleted TINYINT NOT NULL DEFAULT 0,
  KEY idx_taxline_tax (tax_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 原始凭证/附件（发票、回单、资质文件等统一存）
CREATE TABLE IF NOT EXISTS fin_attachment (
  id           BIGINT PRIMARY KEY AUTO_INCREMENT,
  biz_type     VARCHAR(32) NOT NULL, -- TXN/PO/PAYMENT/SUPPLIER/CUSTOMER/TAX_ADJ/EMPLOYEE...
  biz_id       BIGINT NOT NULL,
  file_name    VARCHAR(255) NOT NULL,
  file_path    VARCHAR(512) NOT NULL, -- 本地路径或 MinIO/OSS key
  file_type    VARCHAR(32) NULL,      -- pdf/jpg/png/xlsx...
  uploaded_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  uploaded_by  BIGINT NULL,
  created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by   BIGINT NULL,
  updated_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by   BIGINT NULL,
  is_deleted   TINYINT NOT NULL DEFAULT 0,
  KEY idx_attach_biz (biz_type, biz_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ----------------------------
-- 2. 供应商 / 采购订单 / 支付
-- ----------------------------
CREATE TABLE IF NOT EXISTS fin_supplier (
  id            BIGINT PRIMARY KEY AUTO_INCREMENT,
  name          VARCHAR(255) NOT NULL,
  type          VARCHAR(64)  NULL,
  credit_code   VARCHAR(64)  NULL, -- 社会信用代码
  region        VARCHAR(64)  NULL,
  status        VARCHAR(16)  NOT NULL DEFAULT 'ACTIVE', -- ACTIVE/INACTIVE/PENDING_REVIEW
  credit_limit  DECIMAL(18,2) NOT NULL DEFAULT 0.00,
  pay_term_days INT          NOT NULL DEFAULT 0, -- 账期天数
  bank_name     VARCHAR(128) NULL,
  bank_account  VARCHAR(64)  NULL,
  bank_holder   VARCHAR(128) NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by    BIGINT NULL,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by    BIGINT NULL,
  is_deleted    TINYINT NOT NULL DEFAULT 0,
  KEY idx_supplier_name (name),
  KEY idx_supplier_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS fin_purchase_order (
  id            BIGINT PRIMARY KEY AUTO_INCREMENT,
  order_no      VARCHAR(64)  NOT NULL UNIQUE,
  supplier_id   BIGINT       NOT NULL,
  book_id       BIGINT       NULL,
  period        VARCHAR(32)  NULL, -- 账期/期间
  project       VARCHAR(128) NULL,
  customer_id   BIGINT       NULL,
  description   VARCHAR(255) NULL,
  order_date    DATETIME     NOT NULL,
  total_amount  DECIMAL(18,2) NOT NULL DEFAULT 0.00,
  paid_amount   DECIMAL(18,2) NOT NULL DEFAULT 0.00,
  status        VARCHAR(16)  NOT NULL DEFAULT 'DRAFT', -- DRAFT/SUBMITTED/APPROVED/REJECTED/WAIT_PAY/PART_PAID/PAID/CLOSED
  approved_by   BIGINT       NULL,
  approved_at   DATETIME     NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by    BIGINT NULL,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by    BIGINT NULL,
  is_deleted    TINYINT NOT NULL DEFAULT 0,
  KEY idx_po_supplier_date (supplier_id, order_date),
  KEY idx_po_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS fin_purchase_order_line (
  id            BIGINT PRIMARY KEY AUTO_INCREMENT,
  po_id         BIGINT NOT NULL,
  product_code  VARCHAR(64)  NULL,
  product_name  VARCHAR(255) NOT NULL,
  quantity      DECIMAL(18,4) NOT NULL,
  price         DECIMAL(18,6) NOT NULL,
  amount        DECIMAL(18,2) NOT NULL,
  tax_rate      DECIMAL(9,6)  NOT NULL DEFAULT 0.070000,
  expense_account_id BIGINT NULL, -- 支出科目（会计科目）
  expected_arrival_date DATETIME NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by    BIGINT NULL,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by    BIGINT NULL,
  is_deleted    TINYINT NOT NULL DEFAULT 0,
  KEY idx_pol_po (po_id),
  KEY idx_pol_product (product_name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 供应商资质（对应文档 SupplierQualification）
CREATE TABLE IF NOT EXISTS fin_supplier_qualification (
  id          BIGINT PRIMARY KEY AUTO_INCREMENT,
  supplier_id BIGINT NOT NULL,
  file_path   VARCHAR(512) NOT NULL,
  expiry_date DATETIME NOT NULL,
  status      VARCHAR(16) NOT NULL DEFAULT 'VALID', -- VALID/EXPIRED/PENDING_REVIEW
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by  BIGINT NULL,
  updated_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by  BIGINT NULL,
  is_deleted  TINYINT NOT NULL DEFAULT 0,
  KEY idx_sq_supplier (supplier_id),
  KEY idx_sq_expiry (expiry_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 采购支付（对应 UC006）
CREATE TABLE IF NOT EXISTS fin_payment (
  id            BIGINT PRIMARY KEY AUTO_INCREMENT,
  payment_no    VARCHAR(64) NOT NULL UNIQUE,
  po_id         BIGINT NOT NULL,
  supplier_id   BIGINT NOT NULL,
  cashier_id    BIGINT NULL,
  pay_date      DATETIME NOT NULL,
  amount        DECIMAL(18,2) NOT NULL,
  method        VARCHAR(32) NOT NULL, -- BANK/ALIPAY/WX/CASH
  bank_account  VARCHAR(64) NULL,
  status        VARCHAR(16) NOT NULL DEFAULT 'SUCCESS', -- PENDING/SUCCESS/FAILED
  remark        VARCHAR(255) NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by    BIGINT NULL,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by    BIGINT NULL,
  is_deleted    TINYINT NOT NULL DEFAULT 0,
  KEY idx_pay_po (po_id),
  KEY idx_pay_supplier (supplier_id),
  KEY idx_pay_date (pay_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ----------------------------
-- 3. 客户管理（信用额度/交易）
-- ----------------------------
CREATE TABLE IF NOT EXISTS fin_customer (
  id          BIGINT PRIMARY KEY AUTO_INCREMENT,
  type        VARCHAR(16)  NOT NULL, -- PERSONAL/BUSINESS
  name        VARCHAR(255) NOT NULL,
  id_number   VARCHAR(64)  NOT NULL,
  status      VARCHAR(16)  NOT NULL DEFAULT 'ACTIVE',
  create_time DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by  BIGINT       NULL,
  updated_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by  BIGINT       NULL,
  is_deleted  TINYINT      NOT NULL DEFAULT 0,
  UNIQUE KEY uk_customer_idnum (id_number),
  KEY idx_customer_name (name),
  KEY idx_customer_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS fin_customer_account (
  id          BIGINT PRIMARY KEY AUTO_INCREMENT,
  customer_id BIGINT NOT NULL,
  bank        VARCHAR(255) NOT NULL,
  account_no  VARCHAR(64)  NOT NULL,
  balance     DECIMAL(18,2) NOT NULL DEFAULT 0.00,
  status      VARCHAR(16)  NOT NULL DEFAULT 'ACTIVE',
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by  BIGINT NULL,
  updated_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by  BIGINT NULL,
  is_deleted  TINYINT NOT NULL DEFAULT 0,
  KEY idx_ca_customer (customer_id),
  UNIQUE KEY uk_ca_account (account_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS fin_customer_credit (
  id               BIGINT PRIMARY KEY AUTO_INCREMENT,
  customer_id      BIGINT NOT NULL,
  credit_limit     DECIMAL(18,2) NOT NULL DEFAULT 0.00,
  current_payable  DECIMAL(18,2) NOT NULL DEFAULT 0.00,
  repayment_history TEXT NULL,
  adjustment_record TEXT NULL,
  created_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by       BIGINT NULL,
  updated_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by       BIGINT NULL,
  is_deleted       TINYINT NOT NULL DEFAULT 0,
  UNIQUE KEY uk_cc_customer (customer_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS fin_customer_txn (
  id                 BIGINT PRIMARY KEY AUTO_INCREMENT,
  customer_id        BIGINT NOT NULL,
  customer_account_id BIGINT NOT NULL,
  order_id           BIGINT NULL,
  amount             DECIMAL(18,2) NOT NULL,
  type               VARCHAR(32) NOT NULL, -- RECEIVABLE/PAYMENT/REFUND/ADJUSTMENT
  txn_time           DATETIME NOT NULL,
  created_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by         BIGINT NULL,
  updated_at         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by         BIGINT NULL,
  is_deleted         TINYINT NOT NULL DEFAULT 0,
  KEY idx_ct_customer_time (customer_id, txn_time),
  KEY idx_ct_account (customer_account_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ----------------------------
-- 4. 银行对账
-- ----------------------------
CREATE TABLE IF NOT EXISTS fin_bank_statement (
  id              BIGINT PRIMARY KEY AUTO_INCREMENT,
  account_no      VARCHAR(64) NOT NULL,
  period          VARCHAR(32) NOT NULL,
  transaction_date DATETIME NOT NULL,
  bank_flow_no    VARCHAR(64) NOT NULL,
  summary         VARCHAR(255) NOT NULL,
  debit           DECIMAL(18,2) NOT NULL DEFAULT 0.00,
  credit          DECIMAL(18,2) NOT NULL DEFAULT 0.00,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by      BIGINT NULL,
  updated_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by      BIGINT NULL,
  is_deleted      TINYINT NOT NULL DEFAULT 0,
  KEY idx_bs_period_acc (period, account_no),
  KEY idx_bs_flow (bank_flow_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS fin_enterprise_journal (
  id              BIGINT PRIMARY KEY AUTO_INCREMENT,
  account_no      VARCHAR(64) NOT NULL,
  voucher_no      VARCHAR(64) NOT NULL,
  transaction_date DATETIME NOT NULL,
  summary         VARCHAR(255) NOT NULL,
  type            VARCHAR(32) NOT NULL,
  amount          DECIMAL(18,2) NOT NULL,
  posted          TINYINT NOT NULL DEFAULT 1,
  created_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by      BIGINT NULL,
  updated_at      DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by      BIGINT NULL,
  is_deleted      TINYINT NOT NULL DEFAULT 0,
  KEY idx_ej_period_acc (transaction_date, account_no),
  KEY idx_ej_voucher (voucher_no)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS fin_reconciliation (
  id             BIGINT PRIMARY KEY AUTO_INCREMENT,
  period         VARCHAR(32) NOT NULL,
  account_no     VARCHAR(64) NOT NULL,
  match_rate     DECIMAL(9,6) NOT NULL DEFAULT 0.000000,
  matched_count  INT NOT NULL DEFAULT 0,
  unmatched_count INT NOT NULL DEFAULT 0,
  auditor        VARCHAR(64) NULL,
  audited_at     DATETIME NULL,
  status         VARCHAR(16) NOT NULL DEFAULT 'DRAFT', -- DRAFT/SUBMITTED/APPROVED
  created_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by     BIGINT NULL,
  updated_at     DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by     BIGINT NULL,
  is_deleted     TINYINT NOT NULL DEFAULT 0,
  KEY idx_rec_period_acc (period, account_no),
  KEY idx_rec_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS fin_reconciliation_item (
  id                  BIGINT PRIMARY KEY AUTO_INCREMENT,
  reconciliation_id   BIGINT NOT NULL,
  bank_statement_id   BIGINT NOT NULL,
  enterprise_journal_id BIGINT NOT NULL,
  match_type          VARCHAR(16) NOT NULL DEFAULT 'AUTO', -- AUTO/MANUAL
  match_basis         VARCHAR(255) NULL, -- 流水号/日期+金额+摘要
  confirmed           TINYINT NOT NULL DEFAULT 0,
  created_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by          BIGINT NULL,
  updated_at          DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by          BIGINT NULL,
  is_deleted          TINYINT NOT NULL DEFAULT 0,
  KEY idx_ri_rec (reconciliation_id),
  KEY idx_ri_bs (bank_statement_id),
  KEY idx_ri_ej (enterprise_journal_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS fin_uncleared_item (
  id                BIGINT PRIMARY KEY AUTO_INCREMENT,
  reconciliation_id BIGINT NOT NULL,
  amount            DECIMAL(18,2) NOT NULL,
  reason            VARCHAR(255) NOT NULL,
  days              INT NOT NULL DEFAULT 0,
  status            VARCHAR(16) NOT NULL DEFAULT 'OPEN', -- OPEN/CLOSED
  created_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by        BIGINT NULL,
  updated_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by        BIGINT NULL,
  is_deleted        TINYINT NOT NULL DEFAULT 0,
  KEY idx_ui_rec (reconciliation_id),
  KEY idx_ui_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ----------------------------
-- 5. 报表
-- ----------------------------
CREATE TABLE IF NOT EXISTS fin_report (
  id            BIGINT PRIMARY KEY AUTO_INCREMENT,
  type          VARCHAR(32) NOT NULL, -- BS/IS/CF
  period        VARCHAR(32) NOT NULL,
  maker         VARCHAR(64) NOT NULL,
  generate_time DATETIME NOT NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by    BIGINT NULL,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by    BIGINT NULL,
  is_deleted    TINYINT NOT NULL DEFAULT 0,
  UNIQUE KEY uk_report_type_period (type, period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS fin_income_statement (
  id         BIGINT PRIMARY KEY AUTO_INCREMENT,
  report_id  BIGINT NOT NULL,
  period     VARCHAR(32) NOT NULL,
  revenue    DECIMAL(18,2) NOT NULL,
  expense    DECIMAL(18,2) NOT NULL,
  net_profit DECIMAL(18,2) NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by BIGINT NULL,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by BIGINT NULL,
  is_deleted TINYINT NOT NULL DEFAULT 0,
  KEY idx_is_report (report_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS fin_balance_sheet (
  id          BIGINT PRIMARY KEY AUTO_INCREMENT,
  report_id   BIGINT NOT NULL,
  period      VARCHAR(32) NOT NULL,
  assets      DECIMAL(18,2) NOT NULL,
  liabilities DECIMAL(18,2) NOT NULL,
  equity      DECIMAL(18,2) NOT NULL,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by  BIGINT NULL,
  updated_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by  BIGINT NULL,
  is_deleted  TINYINT NOT NULL DEFAULT 0,
  KEY idx_bs_report (report_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS fin_cash_flow_statement (
  id              BIGINT PRIMARY KEY AUTO_INCREMENT,
  report_id        BIGINT NOT NULL,
  period           VARCHAR(32) NOT NULL,
  operating_flow   DECIMAL(18,2) NOT NULL,
  investing_flow   DECIMAL(18,2) NOT NULL,
  financing_flow   DECIMAL(18,2) NOT NULL,
  created_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by       BIGINT NULL,
  updated_at       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by       BIGINT NULL,
  is_deleted       TINYINT NOT NULL DEFAULT 0,
  KEY idx_cf_report (report_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS fin_report_log (
  id            BIGINT PRIMARY KEY AUTO_INCREMENT,
  report_id     BIGINT NOT NULL,
  operator_name VARCHAR(64) NOT NULL,
  operate_time  DATETIME NOT NULL,
  operation     VARCHAR(32) NOT NULL, -- GENERATE/EXPORT/APPROVE
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by    BIGINT NULL,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by    BIGINT NULL,
  is_deleted    TINYINT NOT NULL DEFAULT 0,
  KEY idx_rl_report_time (report_id, operate_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ----------------------------
-- 6. 员工 / 考勤 / 薪资
-- ----------------------------
CREATE TABLE IF NOT EXISTS hr_employee (
  id          BIGINT PRIMARY KEY AUTO_INCREMENT,
  name        VARCHAR(64) NOT NULL,
  department  VARCHAR(64) NOT NULL,
  position    VARCHAR(64) NOT NULL,
  hire_date   DATETIME NOT NULL,
  status      VARCHAR(16) NOT NULL DEFAULT 'ACTIVE', -- ACTIVE/LEFT
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by  BIGINT NULL,
  updated_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by  BIGINT NULL,
  is_deleted  TINYINT NOT NULL DEFAULT 0,
  KEY idx_emp_dept (department),
  KEY idx_emp_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS hr_attendance_record (
  id          BIGINT PRIMARY KEY AUTO_INCREMENT,
  employee_id BIGINT NOT NULL,
  att_date    DATETIME NOT NULL,
  status      VARCHAR(16) NOT NULL, -- PRESENT/ABSENT/LATE/LEAVE
  score       DECIMAL(9,2) NOT NULL DEFAULT 0.00,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by  BIGINT NULL,
  updated_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by  BIGINT NULL,
  is_deleted  TINYINT NOT NULL DEFAULT 0,
  KEY idx_att_emp_date (employee_id, att_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS hr_salary_info (
  id           BIGINT PRIMARY KEY AUTO_INCREMENT,
  employee_id  BIGINT NOT NULL,
  basic_salary DECIMAL(18,2) NOT NULL,
  bonus        DECIMAL(18,2) NOT NULL DEFAULT 0.00,
  deduction    DECIMAL(18,2) NOT NULL DEFAULT 0.00,
  period       VARCHAR(32) NOT NULL,
  created_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by   BIGINT NULL,
  updated_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by   BIGINT NULL,
  is_deleted   TINYINT NOT NULL DEFAULT 0,
  KEY idx_salary_emp_period (employee_id, period)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS hr_salary_payment (
  id            BIGINT PRIMARY KEY AUTO_INCREMENT,
  employee_id   BIGINT NOT NULL,
  salary_id     BIGINT NOT NULL,
  bank_account  VARCHAR(64) NOT NULL,
  payment_time  DATETIME NOT NULL,
  arrival_status VARCHAR(16) NOT NULL DEFAULT 'ARRIVED', -- ARRIVED/PENDING/FAILED
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by    BIGINT NULL,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by    BIGINT NULL,
  is_deleted    TINYINT NOT NULL DEFAULT 0,
  KEY idx_sp_emp_time (employee_id, payment_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- ----------------------------
-- 7. 税率调整（UC012）
-- ----------------------------
CREATE TABLE IF NOT EXISTS fin_tax_adjustment (
  id            BIGINT PRIMARY KEY AUTO_INCREMENT,
  scope         VARCHAR(255) NOT NULL, -- 品类/商品/服务范围描述
  old_rate      DECIMAL(9,6) NOT NULL,
  new_rate      DECIMAL(9,6) NOT NULL,
  effective_date DATETIME NOT NULL,
  reason        VARCHAR(255) NOT NULL,
  status        VARCHAR(16) NOT NULL DEFAULT 'SUBMITTED', -- SUBMITTED/APPROVED/REJECTED/EFFECTIVE
  applicant_id  BIGINT NULL,
  auditor_id    BIGINT NULL,
  audited_at    DATETIME NULL,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  created_by    BIGINT NULL,
  updated_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  updated_by    BIGINT NULL,
  is_deleted    TINYINT NOT NULL DEFAULT 0,
  KEY idx_tax_adj_effect (effective_date),
  KEY idx_tax_adj_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

SET FOREIGN_KEY_CHECKS = 1;


