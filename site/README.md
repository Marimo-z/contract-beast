# 契约兽宣传站（静态页）

纯静态站点。当前已托管：

**https://marimo-z.github.io/contract-beast-site/**

源码同步仓（公开）：https://github.com/Marimo-z/contract-beast-site

## 本地预览

```bash
npx --yes serve site
```

## 更新网站内容

改完本仓库 `site/` 后，把文件同步到公开仓并推送即可更新线上：

```powershell
# 在项目根目录
$deploy = "$env:TEMP\contract-beast-site-deploy"
Remove-Item $deploy -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $deploy | Out-Null
Copy-Item -Recurse -Force site\* $deploy\
New-Item -ItemType File -Force -Path "$deploy\.nojekyll" | Out-Null
Push-Location $deploy
git init -b main
git add -A
git commit -m "deploy: update site"
git remote add origin https://github.com/Marimo-z/contract-beast-site.git
git push -u origin main --force
Pop-Location
```

或在 GitHub 网页上直接编辑 `contract-beast-site` 仓库。

## 绑定自己的域名

1. 打开 https://github.com/Marimo-z/contract-beast-site/settings/pages  
2. **Custom domain** 填入你的域名（如 `beast.example.com`）并保存  
3. 按 GitHub 提示，到域名 DNS 添加记录：
   - **子域名**（推荐）：`CNAME` → `marimo-z.github.io`
   - **根域名**：按 GitHub 提示添加 `A` 记录  
4. 勾选 **Enforce HTTPS**（证书签发可能要几分钟）

仓库根目录也可放 `CNAME` 文件（内容仅一行域名），与设置里保持一致。

## 可改配置

编辑 `site/main.js` 顶部 `config`：

- `owner` / `repo`：公开分发仓库（默认 `Marimo-z/contract-beast-releases`），用于抓取最新 `.apk`
- `apkUrl`：可选直链；留空则自动取最新 Release 附件
- `githubHome`：开发者 GitHub 主页

> 主仓库可保持私有闭源；安装包发到公开的 `contract-beast-releases`，宣传站即可匿名直链下载。

「下载最新版」会直链下载最新 APK。

截图区 `#gallery` 当前隐藏，有图后去掉 `hidden` 即可。

顶栏图标切换明暗主题。
