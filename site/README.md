# 契约兽宣传站（静态页）

本目录是官网源码，由本仓库 GitHub Actions 部署到 Pages：

**https://beast.marimo.top/**

仓库：https://github.com/Marimo-z/contract-beast

## 本地预览

```bash
npx --yes serve site
```

## 更新线上官网

改完 `site/` 后推送到 `main`，Actions 会自动发布 Pages。无需再向其它仓库 force push。

手动触发：GitHub → Actions → Deploy site → Run workflow。

发新版时同步改 `site/releases.json`（官网历史列表与「下载最新版」直链都读它），并更新 `site/index.html` 里下载按钮的兜底 `href`。

## 绑定自己的域名

当前域名：`beast.marimo.top`（已写入 `site/CNAME`）。

若需更换域名：

1. 改 `site/CNAME` 为一行新域名
2. 推送到 `main` 让 Actions 部署
3. 阿里云 DNS：`CNAME` → 主机记录 `beast`，记录值 `marimo-z.github.io`
4. 仓库 Settings → Pages → Custom domain，并勾选 **Enforce HTTPS**

## 可改配置

编辑 `site/main.js` 顶部 `config`：

- `owner` / `repo`：默认 `Marimo-z/contract-beast`
- `releasesJson`：默认 `./releases.json`
- `githubHome`：仓库主页

截图区 `#gallery` 当前隐藏。顶栏可切换明暗主题。
