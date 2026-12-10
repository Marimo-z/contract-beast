(() => {
  const root = document.documentElement;
  const storageKey = "contract-beast-site-theme";
  const themeDuration = 550;

  const config = {
    owner: "Marimo-z",
    repo: "contract-beast",
    githubHome: "https://github.com/Marimo-z/contract-beast",
    releasesJson: "./releases.json",
  };

  const releasesPage = `https://github.com/${config.owner}/${config.repo}/releases`;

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
      // 过渡被打断时主题已切换即可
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

  function normalizeReleases(raw) {
    if (!Array.isArray(raw)) return [];
    return raw
      .map((row) => {
        const apk = row?.apk;
        const url = apk?.url || apk?.browser_download_url;
        if (!url) return null;
        const version =
          String(row.version || row.tag || "")
            .replace(/^v/i, "")
            .trim() || "unknown";
        return {
          version,
          tag: row.tag || `v${version}`,
          publishedAt: row.publishedAt || row.published_at || "",
          apk: {
            name: apk.name || `contract-beast-${version}.apk`,
            size: apk.size,
            url,
          },
        };
      })
      .filter(Boolean)
      .sort((a, b) => compareVersionDesc(a.version, b.version));
  }

  async function loadReleases() {
    const res = await fetch(config.releasesJson, {
      headers: { Accept: "application/json" },
      cache: "no-cache",
    });
    if (!res.ok) throw new Error(`releases.json ${res.status}`);
    return normalizeReleases(await res.json());
  }

  function startApkDownload(url, filename) {
    const a = document.createElement("a");
    a.href = url;
    a.rel = "noopener noreferrer";
    if (filename) a.setAttribute("download", filename);
    document.body.appendChild(a);
    a.click();
    a.remove();
  }

  function wireDownload(latest) {
    const downloadLink = document.getElementById("download-link");
    if (!downloadLink || !latest) return;

    downloadLink.href = latest.apk.url;
    downloadLink.setAttribute("download", latest.apk.name);
    downloadLink.removeAttribute("target");

    downloadLink.addEventListener("click", (event) => {
      event.preventDefault();
      if (downloadLink.dataset.busy === "1") return;
      downloadLink.dataset.busy = "1";
      const label = downloadLink.textContent;
      downloadLink.textContent = "开始下载…";
      try {
        startApkDownload(latest.apk.url, latest.apk.name);
      } finally {
        window.setTimeout(() => {
          downloadLink.textContent = label;
          downloadLink.dataset.busy = "0";
        }, 800);
      }
    });
  }

  function renderHistory(rows) {
    const list = document.getElementById("history-list");
    if (!list) return;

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
            <a class="btn btn--ghost btn--small" href="${row.apk.url}" download="${row.apk.name}">下载</a>
          </li>`;
      })
      .join("");

    list.querySelectorAll("a[download]").forEach((link) => {
      link.addEventListener("click", (event) => {
        event.preventDefault();
        startApkDownload(link.href, link.getAttribute("download") || "");
      });
    });
  }

  async function boot() {
    try {
      const rows = await loadReleases();
      wireDownload(rows[0]);
      renderHistory(rows);
    } catch {
      const list = document.getElementById("history-list");
      if (list) {
        list.innerHTML =
          `<li class="history-list__empty mono">历史版本加载失败，请打开 <a href="${releasesPage}" target="_blank" rel="noopener noreferrer">GitHub Releases</a></li>`;
      }
    }
  }

  void boot();
})();
