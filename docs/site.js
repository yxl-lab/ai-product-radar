(() => {
  "use strict";
  const root = document.documentElement;
  const byId = id => document.getElementById(id);
  const preference = window.matchMedia("(prefers-color-scheme: dark)");
  const params = new URLSearchParams(location.search);

  function setting(key, value) {
    try {
      if (value) localStorage.setItem("relaywatch.site." + key, value);
      return localStorage.getItem("relaywatch.site." + key);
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
    document.title = zh ? "Relaywatch 观澜 · Mac 上的 AI 产品动态收件箱" : "Relaywatch — AI product updates for Mac";
    if (!byId("close")) return;
    const image = byId("preview");
    image.alt = zh ? "Relaywatch 中文版动态收件箱" : "Relaywatch inbox in English";
    image.src = zh ? "assets/app-zh.png" : "assets/app-en.png";
    const feeds = byId("feed-preview");
    feeds.alt = zh ? "观澜中文界面下的社交订阅管理" : "Manage social feeds in Relaywatch";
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
      if (params.has("lang")) {
        params.set("lang", language);
        history.replaceState({}, "", "?" + params.toString() + location.hash);
      }
      localize();
    });
    byId("appearance").addEventListener("click", () => {
      theme = isDark() ? "light" : "dark";
      setting("theme", theme);
      localize();
      drawCoast();
    });
    preference.addEventListener("change", () => {
      localize();
      drawCoast();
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
    let timeout;
    new ResizeObserver(() => {
      clearTimeout(timeout);
      timeout = setTimeout(drawCoast, 80);
    }).observe(byId("coast"));
    drawCoast();
  });

  // A fixed seed keeps the same shoreline when switching between day and night.
  function drawCoast() {
    const canvas = byId("coast");
    const ctx = canvas.getContext("2d");
    if (!ctx) return;
    const w = canvas.clientWidth, h = canvas.clientHeight;
    if (!(w && h)) return;
    const scale = Math.min(window.devicePixelRatio || 1, 2, 3000 / w);
    const dark = isDark();
    canvas.width = w * scale;
    canvas.height = h * scale;
    ctx.scale(scale, scale);
    let seed = 8216;
    const random = () => {
      seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
      return seed / 4294967296;
    };
    const horizon = h * .288;
    const sun = document.querySelector(".orb").offsetLeft;
    const blend = (top, bottom, c1, c2) => {
      const paint = ctx.createLinearGradient(0, top, 0, bottom);
      paint.addColorStop(0, c1);
      paint.addColorStop(1, c2);
      return paint;
    };
    // Distant wisps and small birds over the far bank.
    ctx.fillStyle = dark ? "#ffdba965" : "#fffffba6";
    for (let i = 0; i < 46; i++) {
      const x = i % 3 ? sun + (random() - .5) * w * .31 : random() * w * .26;
      const y = (.15 + random() * .105) * h;
      ctx.beginPath();
      ctx.ellipse(x, y, random() * w * .052, (.12 + random()) * h / 710, -.045, 0, Math.PI * 2);
      ctx.fill();
    }
    if (dark) {
      const daylightSeed = seed;
      for (let i = 0; i < 65; i++) {
        ctx.fillRect(random() * w, random() * h * .24, random() * 1.45, 1.2);
      }
      seed = daylightSeed;
    }
    for (const [u, v, size, rotation] of [[.124,.125,.9,-.18],[.15,.103,.58,.19],[.171,.12,.63,.14],[.107,.157,.46,-.15]]) {
      const k = Math.max(.44, w / 1400) * size;
      ctx.save();
      ctx.translate(u * w, v * h);
      ctx.rotate(rotation);
      ctx.scale(k, k);
      ctx.fillStyle = dark ? "#a9ccc7" : "#41746c";
      ctx.beginPath();
      ctx.moveTo(-14,-4);
      ctx.quadraticCurveTo(-6,-5,0,0);
      ctx.quadraticCurveTo(7,-6,16,-3);
      ctx.quadraticCurveTo(7,-4,0,3);
      ctx.quadraticCurveTo(-5,-3,-14,-4);
      ctx.fill();
      ctx.restore();
    }
    // Midpoint displacement traces the rough edge of each ridge.
    function ridge(knots, roughness, fill, texture = false) {
      const line = [];
      function edge(x1,y1,x2,y2,r) {
        if (x2 - x1 < 1.35) {
          line.push([x2,y2]);
          return;
        }
        const x = (x1 + x2) / 2;
        const y = (y1 + y2) / 2 + (random() - .5) * r;
        edge(x1,y1,x,y,r * .61);
        edge(x,y,x2,y2,r * .61);
      }
      line.push([knots[0][0] * w, knots[0][1] * h]);
      for (let n = 1; n < knots.length; n++) {
        const [xa,ya] = knots[n-1], [xb,yb] = knots[n];
        edge(xa*w,ya*h,xb*w,yb*h, Math.min(roughness*h,(xb-xa)*w*.28));
      }
      ctx.save();
      ctx.beginPath();
      ctx.moveTo(...line[0]);
      for (const [x,y] of line) ctx.lineTo(x,y);
      ctx.lineTo(line.at(-1)[0], h);
      ctx.lineTo(line[0][0], h);
      ctx.closePath();
      ctx.fillStyle = fill;
      ctx.fill();
      if (texture) {
        ctx.clip();
        ctx.strokeStyle = dark ? "#ace9e118" : "#d2f3da54";
        ctx.lineWidth = .7;
        for (let t = 0; t < 58; t++) {
          ctx.beginPath();
          line.forEach(([x,y], j) => {
            if (j%4 === 0) ctx.lineTo(x, y + t * h / 186 + 2*Math.sin(.03*x+.1*t));
          });
          ctx.stroke();
        }
      }
      ctx.restore();
    }
    ridge([[0,.197],[.044,.163],[.131,.222],[.192,.204],[.234,.229],[.257,.227],[.371,.295],[.526,.301],[.67,.298],[.742,.254],[.781,.27],[.874,.227],[.91,.245],[1,.152]], .026,
      blend(.16*h,horizon,dark?"#2f565f":"#8cc1af",dark?"#6d7971":"#e7e6c7"));
    ridge([[0,.202],[.041,.226],[.107,.195],[.168,.246],[.202,.238],[.248,.27],[.353,.307],[.656,.31],[.798,.272],[.832,.279],[.925,.231],[.96,.242],[1,.204]], .022,
      blend(.19*h,horizon,dark?"#194452":"#549d91",dark?"#55706b":"#b3d3bc"));
    ridge([[0,.224],[.059,.249],[.104,.239],[.155,.269],[.216,.281],[.343,.316],[.69,.319],[.822,.291],[.929,.261],[1,.233]], .016,
      blend(.22*h,horizon,dark?"#0c353d":"#327972",dark?"#2c5859":"#7ab3a9"));
    ctx.fillStyle = blend(horizon,.86*h,dark?"#295553":"#92c8ba", dark?"#112423":"#d3e9df");
    ctx.fillRect(0,horizon,w,h);
    const shine = ctx.createRadialGradient(sun,horizon,0,sun,horizon,w*.205);
    shine.addColorStop(0,dark?"#ffd89e88":"#fff2bb");
    shine.addColorStop(1,dark?"#e3c68900":"#fff2bb00");
    ctx.fillStyle = shine;
    ctx.fillRect(0,horizon,w,h);
    for (let i = 0; i < w * 3; i++) {
      const x = random()*w;
      const y = horizon + random() ** 2 * h * .61;
      ctx.fillStyle = i%3 ? "#dcfff02d":"#256c6628";
      ctx.fillRect(x,y,random()*w*.044,.28+random()*.82);
    }
    for (let i = 0; i < 126; i++) {
      const d = random() ** 1.4;
      ctx.fillStyle = dark ? "#fff8d535" : "#fffada99";
      ctx.fillRect(sun + (random()-.54)*w*(.045+d*.096),horizon + .27*h*d,random()*w*.021,.4 + random() * 1.3);
    }
    ridge([[0,.236],[.065,.299],[.089,.309],[.177,.365],[.221,.40],[.22,.405],[.10,.366],[0,.342]],.016,
      blend(.233*h,.38*h,dark?"#102c32":"#26695f",dark?"#154544":"#6eae99"),true);
    ridge([[.844,.45],[.889,.36],[.951,.33],[1,.273],[1,.4],[.925,.403],[.88,.435],[.844,.459]],.014,
      blend(.265*h,.391*h,dark?"#0d3032":"#25665f",dark?"#214546":"#609989"),true);
    // Fine paper grain to soften flat vector gradients.
    const noise = document.createElement("canvas");
    noise.width = noise.height = 192;
    const paper = noise.getContext("2d"), pixels = paper.createImageData(192,192);
    for (let i=0; i<pixels.data.length; i+=4) {
      const tone = random() > .5 ? 255 : 0;
      pixels.data[i] = pixels.data[i+1] = pixels.data[i+2] = tone;
      pixels.data[i+3] = random() * 12;
    }
    paper.putImageData(pixels,0,0);
    ctx.scale(1/scale,1/scale);
    ctx.fillStyle = ctx.createPattern(noise,"repeat");
    ctx.fillRect(0,0,canvas.width,canvas.height);
  }
})();
