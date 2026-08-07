(() => {
  const root = document.documentElement;
  const storageKey = "contract-beast-site-theme";

  const config = {
    // 公开分发仓（主仓库闭源私有，安装包发到这里）
    owner: "Marimo-z",
    repo: "contract-beast-releases",
    // 可选直链；留空则自动取最新 Release 的 .apk
    apkUrl: "",
    githubHome: "https://github.com/Marimo-z",
  };

  function preferredTheme() {
    const saved = localStorage.getItem(storageKey);
    if (saved === "light" || saved === "dark") return saved;
    return window.matchMedia("(prefers-color-scheme: dark)").matches
      ? "dark"
      : "light";
  }

  function applyTheme(theme) {
    root.setAttribute("data-theme", theme);
    localStorage.setItem(storageKey, theme);
    const btn = document.getElementById("theme-toggle");
    if (btn) {
      btn.setAttribute(
        "aria-label",
        theme === "dark" ? "切换为明亮主题" : "切换为暗色主题",
      );
    }
  }

  applyTheme(preferredTheme());
  document.getElementById("theme-toggle")?.addEventListener("click", () => {
    applyTheme(root.getAttribute("data-theme") === "dark" ? "light" : "dark");
  });

  for (const id of ["github-home", "footer-github"]) {
    const el = document.getElementById(id);
    if (el) el.href = config.githubHome;
  }

  const releasesPage = `https://github.com/${config.owner}/${config.repo}/releases/latest`;
  const downloadLink = document.getElementById("download-link");
  const statusEl = document.getElementById("download-status");

  function setStatus(text) {
    if (!statusEl) return;
    if (!text) {
      statusEl.hidden = true;
      statusEl.textContent = "";
      return;
    }
    statusEl.hidden = false;
    statusEl.textContent = text;
  }

  async function resolveApkUrl() {
    if (config.apkUrl) return config.apkUrl;
    const api = `https://api.github.com/repos/${config.owner}/${config.repo}/releases/latest`;
    const res = await fetch(api, {
      headers: { Accept: "application/vnd.github+json" },
    });
    if (!res.ok) throw new Error(`release ${res.status}`);
    const data = await res.json();
    const apk = (data.assets || []).find((asset) =>
      /\.apk$/i.test(asset.name || ""),
    );
    if (!apk?.browser_download_url) throw new Error("no apk asset");
    return apk.browser_download_url;
  }

  if (downloadLink) {
    downloadLink.href = releasesPage;
    downloadLink.addEventListener("click", async (event) => {
      event.preventDefault();
      if (downloadLink.dataset.busy === "1") return;
      downloadLink.dataset.busy = "1";
      const label = downloadLink.textContent;
      downloadLink.textContent = "准备下载…";
      setStatus("");
      try {
        const url = await resolveApkUrl();
        setStatus("已开始下载安装包");
        window.location.href = url;
      } catch {
        setStatus("暂未找到可下载的安装包，正在打开发布页…");
        window.location.href = releasesPage;
      } finally {
        downloadLink.textContent = label;
        downloadLink.dataset.busy = "0";
      }
    });
  }
})();
