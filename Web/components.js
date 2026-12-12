const $ = (s) => document.querySelector(s);
const escape = (s) =>
  String(s)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");
const sym = (name) => `<span class="i" aria-hidden="true">${icons[name] || ""}</span>`;
let instance = 0;
function logo(p) {
  const n = "prod" + ++instance + "-";
  const svg = brands[products[p][0]]
    ?.replace(' style="flex:none;line-height:1"', '')
    .replaceAll('id="', 'id="' + n)
    .replaceAll("url(#", "url(#" + n)
    .replaceAll('href="#', 'href="#' + n);
  return `<span class="logo" aria-hidden="true">${svg || sym("zap")}</span>`;
}
function matches() {
  if (!view.q.trim()) return "";
  const items = Object.keys(products).filter(
    (p) =>
      includes(products[p].slice(1, 4).join(" "), view.q) ||
      (/^grok\s*bolt$/i.test(view.q.trim()) && ["bot", "build", "bolt"].includes(p)),
  );
  if (!items.length) return "";
  const labels = {
    bot: ui("办公助手", "Work assistant"),
    build: ui("编程 · 原 Cursor", "Coding · Formerly Cursor"),
    bolt: ui("应用构建", "App builder"),
    wk: ui("历史产品", "Product history"),
    db: ui("办公助手", "Work assistant"),
  };
  return `<div class="group">${ui("匹配产品 · 官网", "Matching products · Official sites")}</div>${items.map((p) => url(products[p][4], logo(p) + `<span>${name(p)}<small>${labels[p] || products[p][2]}</small></span>`, "source")).join("")}`;
}

const ui = (zh, en) => (s.lang ? en : zh),
  content = () => (s.readLang === "auto" ? s.lang : Number(s.readLang));
const name = (k, l = s.lang) => products[k][1 + l];
const kind = { p: ["产品", "Product"], t: ["技术", "Engineering"], o: ["运营", "Growth & ops"] };
const theme = { code: ["AI 编程", "AI coding"], work: ["AI 办公", "AI productivity"] };
const url = (href, title, cl = "") =>
  `<a class="${cl}" target="_blank" rel="noopener noreferrer" href="${escape(href)}">${title}${sym("arrow-up-right")}</a>`;
const includes = (str, q) =>
  str
    .normalize("NFKC")
    .toLowerCase()
    .replace(/\s+/g, "")
    .includes(q.normalize("NFKC").toLowerCase().replace(/\s+/g, ""));
const iconBtn = (cmd, icon, label, cls = "") =>
  `<button class="iconbtn ${cls}" data-act="${cmd}" aria-label="${label}" title="${label}">${sym(icon)}</button>`;
const btn = (cmd, icon, txt, cls = "") =>
  `<button class="btn ${cls}" data-act="${cmd}">${icon ? sym(icon) : ""}${txt}</button>`;
function pick(cmd, opts, v, label) {
  return `<label class="select" title="${label}"><select data-select="${cmd}" aria-label="${label}">${opts.map(([n, l]) => `<option value="${n}" ${String(v) === String(n) ? "selected" : ""}>${l}</option>`).join("")}</select>${sym("chevron-down")}</label>`;
}
const seg = (cmd, opts, v) =>
  `<div class="segment">${opts.map(([n, t]) => `<button data-act="${cmd}:${n}" aria-pressed="${v == n}">${t}</button>`).join("")}</div>`;
function notify(msg) {
  $("#notice").textContent = msg;
  $("#notice").classList.add("active");
  clearTimeout(notify.timer);
  notify.timer = setTimeout(() => $("#notice").classList.remove("active"), 2100);
}
function title() {
  return view.area
    ? theme[view.area][s.lang]
    : view.product
      ? name(view.product)
      : view.page === "saved"
        ? ui("我的收藏", "Saved")
        : ui("情报收件箱", "Inbox");
}
function pill(e, l = s.lang) {
  return `<span class="pill ${e.lens}">${kind[e.lens][l]}</span>`;
}
const pinBtn = (k) =>
  btn(
    "week:" + k,
    s.week.includes(k) ? "check" : "plus",
    s.week.includes(k) ? ui("已加入周报", "In brief") : ui("加入周报", "Add to brief"),
    s.week.includes(k) ? "tinted" : "primary",
  );
