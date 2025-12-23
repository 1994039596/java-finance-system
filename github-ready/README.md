## 财务会计系统（finance-system）

一个面向中小型超市/小微企业的**简易财务会计系统**：前后端分离，支持**双分录总账**、采购与往来、银行对账、税率调整，以及三大报表（资产负债表/利润表/现金流量表）并可导出 **中文 PDF**。

> 本仓库为“GitHub 提交版”：只保留源码与部署配置，默认不包含构建产物（jar、前端打包目录、字体文件等）。

---

### 功能概览

- **账号与权限**
  - 登录 / 开放注册（新用户默认 `VIEWER` 只读角色）
  - RBAC 权限控制（菜单与接口均按权限点过滤）
- **采购与往来**
  - 供应商档案（增强版）
  - 采购订单、采购支付
  - 客户档案（往来信息）
- **总账（双分录）**
  - 会计科目（初始化一套更完整科目：资产/负债/权益/收入/成本/费用）
  - 凭证录入、分录、过账（借贷平衡校验）
- **银行对账**
  - 对账单/企业日记账录入
  - 自动匹配与对账结果
- **税率调整**
  - 提交 → 审核（approve/reject）→ 生效执行
- **报表**
  - 资产负债表 / 利润表 / 现金流量表
  - 报表明细行展示（按科目汇总）
  - 导出 PDF（支持中文字体、自动分页）

---

### 技术栈

- **后端**：Java 21、Spring Boot、Spring Security + JWT、MyBatis-Plus、PDFBox
- **前端**：Vue 3、TypeScript、Vite、Pinia、Vue Router
- **基础设施**：MySQL 8、Redis 7、Docker Compose、Nginx

---

### 目录结构

- `backend/`：后端源码（Spring Boot）
- `frontend/`：前端源码（Vue3）
- `db/schema.sql`：数据库建表脚本
- `deploy/`：Docker Compose + Nginx 部署目录（运行时会用到 `deploy/app`、`deploy/web`、`deploy/fonts`）
- `docs/`：文档（部署、API、权限点等）
- `scripts/`：开发/自测脚本（含一键 smoke test）

---

### 快速开始（推荐：Docker Compose 一键启动）

> 说明：`deploy/docker-compose.yml` 需要在 `deploy/` 目录下运行（使用相对路径挂载 `./app`、`./web`、`./fonts`）。

#### 1）准备构建产物（本仓库默认不提交）

**后端 jar**

```powershell
cd "<你的仓库目录>"
.\gradlew clean bootJar
mkdir .\deploy\app -Force | Out-Null
copy .\build\libs\*.jar .\deploy\app\finance-system.jar -Force
```

**前端静态文件（会输出到 `deploy/web/`）**

```powershell
cd "<你的仓库目录>\frontend"
npm install
npm run build
```

#### 2）准备环境变量

复制 `deploy/env.example` 为 `deploy/.env` 并修改其中的密码/密钥（生产环境务必替换）：

- `MYSQL_ROOT_PASSWORD`
- `DB_USERNAME` / `DB_PASSWORD`
- `APP_JWT_SECRET`（至少 32 字符）
- （可选）`REPORT_PDF_FONT_PATH`（PDF 中文字体，见下文）

#### 3）启动

```powershell
cd "<你的仓库目录>\deploy"
docker compose --env-file .env up -d
docker compose ps
```

#### 4）初始化数据库表结构

```powershell
cd "<你的仓库目录>\deploy"
# 把下面两个值改成你 deploy/.env 里的 MYSQL_ROOT_PASSWORD / MYSQL_DATABASE
$MYSQL_ROOT_PASSWORD = "rootpass"
$MYSQL_DATABASE = "supermarket_finance"
docker exec -i finance-mysql mysql -uroot -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE" < ..\db\schema.sql
```

#### 5）访问

- **前端**：`http://localhost/`
- **后端**：`http://localhost:8081/`（Nginx 会把 `/api` 反代到后端）

**默认管理员账号**：`admin / admin123`

---

### PDF 导出中文字体（必看）

PDFBox 默认字体不支持中文，导出 PDF 时需要你提供字体文件：

- 将字体放到：`deploy/fonts/`
- 配置环境变量：`REPORT_PDF_FONT_PATH=/opt/finance-system/deploy/fonts/<字体文件名>`

详细说明见：`deploy/fonts/README.md`

---

### 本地开发（不使用 Docker）

- **后端**：确保 MySQL 已导入 `db/schema.sql`，然后：

```powershell
cd "<你的仓库目录>"
.\scripts\dev_run.ps1
```

- **前端**：

```powershell
cd "<你的仓库目录>\frontend"
npm install
npm run dev
```

---

### 一键自测（Smoke Test）

启动后端后，在新 PowerShell 窗口执行：

```powershell
cd "<你的仓库目录>"
.\scripts\smoke_test.ps1 -BaseUrl "http://localhost:8081"
```

它会自动完成：登录 → 新增客户/供应商 → 新增采购订单 → 支付 → 创建并过账凭证 → 银行对账自动匹配 → 生成三大报表 → 税率调整流程 → 员工/薪资流程。

---

### 部署到服务器（Docker Compose + Nginx）

更完整的服务器部署步骤（含 RDS 方案）见：`docs/部署.md`  
接口清单见：`docs/api.md`  
权限点清单见：`docs/permissions.md`

---

### 关于本仓库（GitHub 提交版说明）

为了避免把构建产物/大文件/本机依赖提交到 GitHub，本仓库通常**不直接提交**以下内容：

- `build/`（Gradle 编译产物）
- `frontend/node_modules/`（依赖体积巨大）
- `deploy/web/`（前端打包产物，建议由 CI 或本地构建生成）
- `deploy/app/*.jar`（后端打包产物）
- `deploy/fonts/*`（字体文件可能涉及版权，建议部署时手动放置）

---

### 推送到 GitHub

在仓库根目录执行：

```bash
git init
git add .
git commit -m "init: finance-system"
git branch -M main
git remote add origin <你的仓库地址>
git push -u origin main
```
