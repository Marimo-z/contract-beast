(() => {
  const root = document.documentElement;
  const storageKey = "contract-beast-site-theme";
  const themeDuration = 550;

  const config = {
    // 公开分发仓（主仓库闭源私有，安装包发到这里）
    owner: "Marimo-z",
    repo: "contract-beast-releases",
    // 可选直链；留空则自动取最新 Release 的 .apk
    apkUrl: "",
    githubHome: "https://github.com/Marimo-z",
  };

  const apiBase = `https://api.github.com/repos/${config.owner}/${config.repo}`;
  const releasesLatestPage = `https://github.com/${config.owner}/${config.repo}/releases/latest`;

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

  function clickPoint(event, btn) {
    // 键盘触发的 click 常为 (0,0)，改用按钮中心
    if (
      event &&
      typeof event.clientX === "number" &&
      (event.clientX !== 0 || event.clientY !== 0 || event.detail > 0)
    ) {
      return { x: event.clientX, y: event.clientY };
    }
    const rect = btn.getBoundingClientRect();
    return {
      x: rect.left + rect.width / 2,
      y: rect.top + rect.height / 2,
    };
  }

  function canViewTransition() {
    return (
      typeof document.startViewTransition === "function" &&
      !window.matchMedia("(prefers-reduced-motion: reduce)").matches
    );
  }

  async function toggleTheme(event) {
    const btn = document.getElementById("theme-toggle");
    const next =
      root.getAttribute("data-theme") === "dark" ? "light" : "dark";

    if (!btn || !canViewTransition()) {
      applyTheme(next);
      return;
    }

    const { x, y } = clickPoint(event, btn);
    const endRadius = Math.hypot(
      Math.max(x, window.innerWidth - x),
      Math.max(y, window.innerHeight - y),
    );

    const transition = document.startViewTransition(() => {
      applyTheme(next);
    });

    try {
      await transition.ready;
      root.animate(
        {
          clipPath: [
            `circle(0px at ${x}px ${y}px)`,
            `circle(${endRadius}px at ${x}px ${y}px)`,
          ],
        },
        {
          duration: themeDuration,
          easing: "cubic-bezier(0.4, 0, 0.2, 1)",
          pseudoElement: "::view-transition-new(root)",
        },
      );
      await transition.finished;
    } catch {
      // 过渡被打断或浏览器不支持伪元素动画时，主题已切换即可
    }
  }

  applyTheme(preferredTheme());
  document.getElementById("theme-toggle")?.addEventListener("click", (event) => {
    void toggleTheme(event);
  });

  for (const id of ["github-home", "footer-github"]) {
    const el = document.getElementById(id);
    if (el) el.href = config.githubHome;
  }

  function findApk(assets) {
    return (assets || []).find((asset) => /\.apk$/i.test(asset.name || ""));
  }

  async function fetchReleases() {
    const res = await fetch(`${apiBase}/releases?per_page=30`, {
      headers: { Accept: "application/vnd.github+json" },
    });
    if (!res.ok) throw new Error(`releases ${res.status}`);
    return res.json();
  }

  async function resolveLatestApkUrl() {
    if (config.apkUrl) return config.apkUrl;
    const res = await fetch(`${apiBase}/releases/latest`, {
      headers: { Accept: "application/vnd.github+json" },
    });
    if (!res.ok) throw new Error(`release ${res.status}`);
    const data = await res.json();
    const apk = findApk(data.assets);
    if (!apk?.browser_download_url) throw new Error("no apk asset");
    return apk.browser_download_url;
  }

  const downloadLink = document.getElementById("download-link");
  if (downloadLink) {
    downloadLink.href = releasesLatestPage;
    downloadLink.addEventListener("click", async (event) => {
      event.preventDefault();
      if (downloadLink.dataset.busy === "1") return;
      downloadLink.dataset.busy = "1";
      const label = downloadLink.textContent;
      downloadLink.textContent = "准备下载…";
      try {
        window.location.href = await resolveLatestApkUrl();
      } catch {
        window.location.href = releasesLatestPage;
      } finally {
        downloadLink.textContent = label;
        downloadLink.dataset.busy = "0";
      }
    });
  }

  function formatSize(bytes) {
    if (!bytes && bytes !== 0) return "";
    const mb = bytes / (1024 * 1024);
    return `${mb.toFixed(1)} MB`;
  }

  function formatDate(iso) {
    if (!iso) return "";
    const d = new Date(iso);
    if (Number.isNaN(d.getTime())) return "";
    const y = d.getFullYear();
    const m = String(d.getMonth() + 1).padStart(2, "0");
    const day = String(d.getDate()).padStart(2, "0");
    return `${y}-${m}-${day}`;
  }

  function parseVersion(tag) {
    const raw = String(tag || "").replace(/^v/i, "");
    const parts = raw.split(".").map((n) => Number.parseInt(n, 10) || 0);
    return { raw, parts };
  }

  function compareVersionDesc(a, b) {
    const pa = parseVersion(a).parts;
    const pb = parseVersion(b).parts;
    const len = Math.max(pa.length, pb.length);
    for (let i = 0; i < len; i += 1) {
      const da = pa[i] || 0;
      const db = pb[i] || 0;
      if (da !== db) return db - da;
    }
    return 0;
  }

  async function renderHistory() {
    const list = document.getElementById("history-list");
    if (!list) return;

    try {
      const releases = await fetchReleases();
      const rows = releases
        .map((rel) => {
          const apk = findApk(rel.assets);
          if (!apk) return null;
          const version = (rel.tag_name || "").replace(/^v/i, "") || rel.name;
          return {
            version,
            tag: rel.tag_name,
            apk,
            publishedAt: rel.published_at,
          };
        })
        .filter(Boolean)
        .sort((a, b) => compareVersionDesc(a.version, b.version));

      if (!rows.length) {
        list.innerHTML =
          '<li class="history-list__empty mono">暂无历史版本</li>';
        return;
      }

      list.innerHTML = rows
        .map((row, index) => {
          const latest = index === 0;
          const badge = latest
            ? '<span class="history-badge">最新</span>'
            : "";
          const meta = [formatDate(row.publishedAt), formatSize(row.apk.size)]
            .filter(Boolean)
            .join(" · ");
          return `<li class="history-item">
            <div class="history-item__main">
              <span class="history-item__ver mono">v${row.version}</span>
              ${badge}
              <span class="history-item__meta mono">${meta}</span>
            </div>
            <a class="btn btn--ghost btn--small" href="${row.apk.browser_download_url}">下载</a>
          </li>`;
        })
        .join("");
    } catch {
      list.innerHTML =
        '<li class="history-list__empty mono">历史版本加载失败，请稍后重试</li>';
    }
  }

  renderHistory();
})();
