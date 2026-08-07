# 契约兽宣传站（静态页）

本目录是官网源码。线上托管在公开分发仓（与 APK Releases 同仓）：

**https://marimo-z.github.io/contract-beast-releases/**

公开仓：https://github.com/Marimo-z/contract-beast-releases

> 旧仓 `contract-beast-site` 已改为跳转到上述地址，可之后归档删除。

## 本地预览

```bash
npx --yes serve site
```

## 更新线上官网

改完本仓库 `site/` 后同步到公开仓：

```powershell
# 在项目根目录执行
$credOut = echo "protocol=https`nhost=github.com`n`n" | git credential fill
# 或直接在 GitHub 网页编辑 contract-beast-releases

$deploy = "$env:TEMP\contract-beast-releases-web"
Remove-Item $deploy -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $deploy | Out-Null
Copy-Item -Recurse -Force site\* $deploy\
New-Item -ItemType File -Force -Path "$deploy\.nojekyll" | Out-Null
# 保留公开仓 README 说明时可另行合并
Push-Location $deploy
git init -b main
git add -A
git commit -m "deploy: update site"
git remote add origin https://github.com/Marimo-z/contract-beast-releases.git
git push -u origin main --force
Pop-Location
```

注意：`git push --force` 只会更新分支上的网页文件，**不会删除已有 Releases / Tag**。

## 绑定自己的域名

当前域名：`beast.marimo.top`（已写入 `site/CNAME`，发版同步时会一并推送，避免 Pages 设置被清空）。

若需更换域名：

1. 改 `site/CNAME` 为一行新域名  
2. 同步到公开仓  
3. 阿里云 DNS：`CNAME` → 主机记录 `beast`，记录值 `marimo-z.github.io`  
4. Pages 设置里确认 Custom domain，并勾选 **Enforce HTTPS**

> 注意：若部署时覆盖了公开仓且**没有**带上 `CNAME`，GitHub 会清掉自定义域名。务必始终同步整个 `site/`（含 `CNAME`）。

## 可改配置

编辑 `site/main.js` 顶部 `config`：

- `owner` / `repo`：默认 `Marimo-z/contract-beast-releases`
- `apkUrl`：可选直链
- `githubHome`：开发者主页

截图区 `#gallery` 当前隐藏。顶栏可切换明暗主题。
