# 报表 PDF 中文字体

系统导出 PDF 需要加载中文字体（PDFBox 默认字体不支持中文）。

## 你需要做什么

- 把一个中文字体文件放到本目录，例如：
  - `NotoSansSC-Regular.otf`（推荐）
  - `msyh.ttc`（Windows 微软雅黑，推荐用于快速验证）
  - 或 `SimHei.ttf`（黑体）
- 在 Docker 部署时，`docker-compose.yml`/`docker-compose.rds.yml` 已将本目录挂载到容器内：
  - 容器内路径：`/opt/finance-system/deploy/fonts`
- 环境变量 `REPORT_PDF_FONT_PATH` 指向容器内字体文件路径，例如：
  - `/opt/finance-system/deploy/fonts/NotoSansSC-Regular.otf`
  - `/opt/finance-system/deploy/fonts/msyh.ttc`

## 常见问题

- 如果导出时报错“PDF 导出需要中文字体文件/字体文件不存在”
  - 说明字体文件未放到本目录，或 `.env` 中 `REPORT_PDF_FONT_PATH` 配置错误。


