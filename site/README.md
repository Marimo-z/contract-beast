# 契约兽宣传站（静态页）

纯静态站点，可免费托管于 **GitHub Pages** 或 **Cloudflare Pages**，并绑定自有域名。

## 本地预览

```bash
npx --yes serve site
```

浏览器打开提示的本地地址即可。也可直接打开 `site/index.html`。

## 托管建议

### Cloudflare Pages（推荐，自有域名友好）

1. 连接本仓库，构建命令留空，**输出目录填 `site`**
2. 在 Cloudflare 绑定你的域名

### GitHub Pages

GitHub 原生 Pages 只支持仓库根目录或 `/docs`。可选：

- 用 GitHub Action 把 `site/` 部署到 `gh-pages` 分支；或
- 把本目录内容复制/同步到专门的 `username.github.io` 仓库

## 可改配置

编辑 `site/main.js` 顶部 `config`：

- `owner` / `repo`：公开分发仓库（默认 `Marimo-z/contract-beast-releases`），用于抓取最新 `.apk`
- `apkUrl`：可选直链；留空则自动取最新 Release 附件
- `githubHome`：开发者 GitHub 主页

> 主仓库可保持私有闭源；安装包发到公开的 `contract-beast-releases`，宣传站即可匿名直链下载。

「下载最新版」会直链下载最新 APK。

截图区 `#gallery` 当前隐藏，有图后去掉 `hidden` 即可。

顶栏图标切换明暗主题。
