(() => {
  "use strict";
  const root = document.documentElement;
  const byId = id => document.getElementById(id);
  const preference = window.matchMedia("(prefers-color-scheme: dark)");
  const params = new URLSearchParams(location.search);

  function setting(key, value) {
    try {
      if (value) localStorage.setItem("ai-product-radar.site." + key, value);
      return localStorage.getItem("ai-product-radar.site." + key);
    } catch {
      return null;
    }
  }
  let theme = setting("theme");
  let language = params.get("lang") || setting("lang") || navigator.language;
  const isChinese = () => language.toLowerCase().startsWith("zh");
  const isDark = () => theme ? theme === "dark" : preference.matches;

  // Apply preferences before the initial layout and load only the requested screenshot.
  function localize() {
    const zh = isChinese();
    root.lang = zh ? "zh-CN" : "en";
    root.dataset.theme = isDark() ? "dark" : "light";
    document.title = zh ? "AI 产品雷达 · 在 Mac 上追踪 AI 编程与办公产品动态" : "AI Product Radar — Track AI coding and productivity tools on Mac";
    if (!byId("close")) return;
    describeControl();
    const image = byId("preview");
    image.alt = zh ? "AI Product Radar 中文版动态收件箱" : "AI Product Radar inbox in English";
    image.src = zh ? "assets/app-zh.png" : "assets/app-en.png";
    const feeds = byId("feed-preview");
    feeds.alt = zh ? "AI 产品雷达中文界面下的社交订阅管理" : "Manage social feeds in AI Product Radar";
    feeds.src = zh ? "assets/social-zh.png" : "assets/social-en.png";
    document.querySelector(".feed-options").setAttribute("aria-label", zh ? "订阅方式" : "Subscription methods");
    byId("lang").setAttribute("aria-label", zh ? "EN · Switch to English" : "中文 · 切换到中文");
    byId("appearance").setAttribute("aria-label",
      isDark() ? (zh ? "切换至浅色" : "Switch to light mode") : (zh ? "切换至深色" : "Switch to dark mode"));
    byId("screenshot").setAttribute("aria-label", zh ? "放大应用截图" : "Enlarge app screenshot");
    byId("feed-screenshot").setAttribute("aria-label", zh ? "放大社交订阅截图" : "Enlarge social feeds screenshot");
    byId("close").setAttribute("aria-label", zh ? "关闭预览" : "Close preview");
    byId("toggle").setAttribute("aria-label", zh ? "菜单" : "Menu");
    byId("zoomed").setAttribute("aria-label", zh ? "应用截图" : "App screenshot");
    byId("navigation").setAttribute("aria-label", zh ? "主导航" : "Main navigation");
  }
  localize();

  document.addEventListener("DOMContentLoaded", () => {
    localize();
    byId("lang").addEventListener("click", () => {
      language = isChinese() ? "en" : "zh";
      setting("lang", language);
      if (params.has("lang") && location.protocol !== "file:") {
        params.set("lang", language);
        history.replaceState({}, "", "?" + params.toString() + location.hash);
      }
      localize();
    });
    byId("appearance").addEventListener("click", () => {
      theme = isDark() ? "light" : "dark";
      setting("theme", theme);
      localize();
    });
    preference.addEventListener("change", () => {
      localize();
    });
    const menu = byId("toggle");
    const expanded = () => menu.getAttribute("aria-expanded") === "true";
    document.addEventListener("click", event => {
      menu.setAttribute("aria-expanded", String(menu.contains(event.target) && !expanded()));
    });
    document.addEventListener("keydown", event => {
      if (event.key === "Escape" && expanded()) {
        menu.setAttribute("aria-expanded", "false");
        menu.focus();
      }
    });
    const methods = Array.from(document.querySelectorAll(".feed-options [role=tab]"));
    function choose(tab) {
      for (const option of methods) {
        const active = tab === option;
        option.setAttribute("aria-selected", String(active));
        option.tabIndex = active ? 0 : -1;
        byId(option.getAttribute("aria-controls")).setAttribute("aria-hidden", String(!active));
      }
    }
    choose(methods[0]);
    methods.forEach((tab, index) => {
      tab.addEventListener("click", () => choose(tab));
      tab.addEventListener("keydown", event => {
        const next = { ArrowRight: index + 1, ArrowLeft: index - 1, Home: 0, End: methods.length - 1 }[event.key];
        if (next === undefined) return;
        event.preventDefault();
        const target = methods[(next + methods.length) % methods.length];
        choose(target);
        target.focus();
      });
    });
    const modal = byId("zoomed");
    document.querySelectorAll("button.capture").forEach(button => {
      button.addEventListener("click", () => {
        const image = modal.querySelector("img");
        const preview = button.querySelector("img");
        image.src = preview.src;
        image.alt = preview.alt;
        modal.showModal();
        modal.querySelector(".scroll-image").scrollTo(0, 0);
      });
    });
    modal.addEventListener("click", event => {
      if (event.target === modal || byId("close").contains(event.target)) modal.close();
    });
    const radar = document.querySelector(".radar");
    const motion = window.matchMedia("(prefers-reduced-motion: reduce)");
    function pause(stopped) {
      radar.classList.toggle("paused", stopped);
      describeControl();
    }
    pause(motion.matches);
    motion.addEventListener("change", () => pause(motion.matches));
    byId("sweep-toggle").addEventListener("click", () => pause(!radar.classList.contains("paused")));
    if ("IntersectionObserver" in window) {
      new IntersectionObserver(([entry]) => {
        radar.classList.toggle("offscreen", !entry.isIntersecting);
      }).observe(radar);
    }
    drawDial();
  });

  function describeControl() {
    const paused = document.querySelector(".radar").classList.contains("paused");
    const label = isChinese()
      ? (paused ? "播放雷达动画" : "暂停雷达动画")
      : (paused ? "Play radar animation" : "Pause radar animation");
    byId("sweep-toggle").setAttribute("aria-label", label);
    byId("sweep-toggle").title = label;
  }

  // A repeatable set of echoes and bearing marks, independent of the live desktop data.
  function drawDial() {
    function mark(id, name, attributes) {
      const node = document.createElementNS("http://www.w3.org/2000/svg", name);
      for (const [key, value] of Object.entries(attributes)) node.setAttribute(key, value);
      byId(id).appendChild(node);
    }
    for (let angle = 0; angle < 360; angle += 3) {
      const major = angle % 15 === 0;
      mark("ticks", "path", {
        d: major ? "M0-229V-241" : "M0-235V-241",
        stroke: "var(--ticks)",
        opacity: major ? .54 : .29,
        transform: "rotate(" + angle + ")",
      });
    }
    let seed = 73;
    function random() {
      seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
      return seed / 4294967296;
    }
    for (let i = 0; i < 92; i++) {
      const angle = random() * Math.PI * 2;
      const distance = 34 + Math.sqrt(random()) * 184;
      const prominent = i % 17 === 0;
      const cx = Math.round(Math.sin(angle) * distance);
      const cy = Math.round(Math.cos(angle) * distance);
      const fill = prominent ? "var(--point)" : "var(--trace)";
      mark("echoes", "circle", {
        cx, cy, fill, r: prominent ? 2.5 : .65 + random(), opacity: prominent ? .88 : random() * .35 + .12,
      });
      if (prominent) mark("echoes", "circle", { cx, cy, fill, r: 6, opacity: .15 });
    }
  }
})();
