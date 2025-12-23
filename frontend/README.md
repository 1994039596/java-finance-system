## 前端启动（开发模式）

### 1) 安装 Node.js

建议 Node 18+ 或 20+。

### 2) 安装依赖并启动

```bash
cd frontend
npm install
npm run dev
```

浏览器打开：`http://localhost:5173`

### 3) 与后端联调

后端默认：`http://localhost:8081`

前端已在 `vite.config.ts` 配置了代理：
- `/api` -> 后端
- `/order` `/supplier` -> 后端









