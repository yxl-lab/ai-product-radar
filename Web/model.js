"use strict";
const native = Boolean(window.webkit?.messageHandlers?.relay);
const post = (action, data = {}) => window.webkit?.messageHandlers?.relay?.postMessage({ action, ...data });
const currentLocale = () => (navigator.language?.startsWith("zh") ? 0 : 1);
const defaultState = () => ({
  lang: currentLocale(),
  readLang: "auto",
  reportLang: "both",
  interval: 120,
  asRead: [],
  saved: [],
  week: [],
  muted: [],
  paused: [],
  notes: {},
  translations: {},
  people: [],
  authors: [],
  sort: "top",
  cache: [],
  health: {},
  lastCheck: 0,
});
let s = defaultState(),
  feeds = [],
  busy = false,
  preview = false,
  canTranslate = false,
  translating = "",
  writeBlocked = false;
let view = {
  page: "feed",
  selected: "",
  area: "",
  product: "",
  filter: "",
  day: "7",
  q: "",
  mobileDetail: false,
  unread: false,
  tab: "products",
  dialog: "",
  limit: 75,
};
const locale = (l) => (l ? "en-US" : "zh-CN");
const id = (k) => s.cache.find((e) => e.id === k);
const sourceFor = (e) => feeds.find((f) => f.id === e.sourceID);
const sourceName = (e, l = s.lang) =>
  e.manual ? (l ? "Manual link" : "手动录入") : sourceFor(e)?.[l ? "nameEN" : "nameZH"] || name(e.product, l);
const enabled = () => feeds.filter((f) => !s.muted.includes(f.product) && !s.paused.includes(f.id));
const stamp = (t, l = s.lang) =>
  new Date(t).toLocaleString(locale(l), { month: "short", day: "numeric", hour: "2-digit", minute: "2-digit" });
const eventDate = (e) =>
  new Date(e.published.endsWith("T00:00:00Z") ? e.published.slice(0, 10) + "T12:00:00" : e.published);
const dayLabel = (e, l = s.lang, full = false) =>
  eventDate(e).toLocaleDateString(locale(l), {
    month: "short",
    day: "numeric",
    year: full ? "numeric" : undefined,
  });
const since = (days) => {
  const d = new Date();
  d.setHours(0, 0, 0, 0);
  d.setDate(d.getDate() - Number(days) + 1);
  return d.getTime();
};
const unread = (e) => !s.asRead.includes(e.id);
const allFollowed = () => s.cache.filter((e) => !s.muted.includes(e.product));
const within = (e, days) => days === "all" || eventDate(e).getTime() >= since(days);
const orderByTime = (a, b) => Date.parse(b.published) - Date.parse(a.published);
const inWeek = (e) => within(e, "7");
const health = () => {
  let active = enabled(),
    ok = 0,
    failed = 0;
  for (let f of active) {
    let check = s.health[f.id];
    if (check?.error) failed++;
    else if (check?.lastSuccess) ok++;
  }
  return { ok, failed, total: active.length };
};
const counts = (l = s.lang) => {
  const { ok, total } = health();
  return l ? `${ok}/${total} sources checked` : `${ok}/${total} 个来源已检查`;
};
function status() {
  const items = allFollowed().filter(unread).filter(inWeek);
  post("status", {
    lang: s.lang,
    interval: s.interval,
    count: items.length,
    sources: enabled().map((f) => f.id),
    headlines: items.slice(0, 3).map((e) => ({ title: name(e.product) + " · " + e.title, id: e.id })),
  });
}
function write() {
  if (writeBlocked || preview) return;
  const data = JSON.stringify(s);
  if (native) post("save", { data });
  else
    try {
      localStorage.setItem("relaywatch-v1", data);
    } catch {
      notify(ui("保存失败", "Unable to save"));
    }
}
function updateList(key, v) {
  s[key] = s[key].includes(v) ? s[key].filter((i) => i !== v) : [...s[key], v];
}
function safeURL(raw) {
  try {
    const u = new URL(raw);
    return u.protocol === "https:" && !u.username && !u.password && u.hostname && u.href.length <= 2048
      ? u.href
      : "";
  } catch {
    return "";
  }
}
function validEntry(e) {
  return (
    Object.hasOwn(products, e.product) &&
    /^[a-zA-Z0-9_-]{1,90}$/.test(e.id) &&
    typeof e.title === "string" &&
    typeof e.summary === "string" &&
    safeURL(e.url) &&
    Object.hasOwn(kind, e.lens) &&
    Number.isFinite(Date.parse(e.published))
  );
}
function receive(results) {
  const now = Date.now(),
    map = new Map(s.cache.map((e) => [e.id, e]));
  let added = 0;
  for (const r of results) {
    const last = s.health[r.id];
    s.health[r.id] = {
      lastSuccess: r.error ? last?.lastSuccess : now,
      error: r.error || "",
      size: r.entries.length,
      attempt: now,
    };
    if (r.error) continue;
    for (const e of r.entries.filter(validEntry)) {
      const old = map.get(e.id);
      if (!old) added++;
      else if (e.title !== old.title || e.summary !== old.summary) {
        delete s.translations[e.id];
        s.asRead = s.asRead.filter((k) => k !== e.id);
        e.revised = true;
      } else if (old.revised) e.revised = true;
      map.set(e.id, e);
    }
  }
  const pinned = new Set([...s.saved, ...s.week, ...Object.keys(s.notes)]);
  s.cache = [...map.values()].sort(orderByTime).filter((e, i) => i < 1000 || pinned.has(e.id) || e.manual);
  const retained = new Set(s.cache.map((e) => e.id));
  s.asRead = s.asRead.filter((k) => retained.has(k));
  for (let k of Object.keys(s.translations)) if (!retained.has(k)) delete s.translations[k];
  s.lastCheck = now;
  return added;
}
function originalLanguage(e) {
  const str = e.title + " " + e.summary.slice(0, 420);
  return (str.match(/[\u3400-\u9fff]/g) || []).length >= 3 ? 0 : 1;
}
function reading(e, l = content()) {
  const translated = s.translations[e.id];
  return translated?.lang === l ? translated : e;
}
const prompts = [
  [
    /视频模型|生成视频|video generation|text.to.video|绘图|image generation/i,
    ["内容生成", "Creative tools"],
    [
      "使用同一份分镜与参考素材，对比生成效果、局部修改次数与导出成本。",
      "Use the same storyboard and references. Compare output quality, revisions and export costs.",
    ],
  ],
  [
    /point and chat|指向屏幕|窗口共享|screen sharing/i,
    ["屏幕上下文", "Screen context"],
    [
      "对比截图上传和直接指向的耗时，检查能否在发送前看清共享范围。",
      "Compare screenshots with pointing. Check how clearly the selection is shown before sharing.",
    ],
  ],
  [
    /retire|deprecat|停用|下线|停止服务|移除|migration|迁移/i,
    ["迁移与停用", "Migration & retirement"],
    [
      "先核实哪些旧任务会受影响，记录生效日期和数据迁移路径。",
      "Check which existing tasks are affected, when the change takes effect and how data can move.",
    ],
  ],
  [
    /quota|price|credits?|discount|billing|订阅|折扣|免费|额度|套餐|优惠/i,
    ["价格与权益", "Pricing & access"],
    [
      "分别核对新老用户、地区和截止日期，再按同一任务估算实际费用。",
      "Check account eligibility, regions and expiry before comparing the cost of the same task.",
    ],
  ],
  [
    /tool|agent|workflows?|自动|任务|工具|智能体|审批|触发|协作/i,
    ["任务执行", "Agent workflows"],
    [
      "用一项真实工作比较启动、接手和失败恢复，记录需要人工介入的步骤。",
      "Run a representative task and compare setup, handoff and recovery. Count manual interventions.",
    ],
  ],
  [
    /review|pull request|diff|评审|审查|审阅|提交/i,
    ["代码审查", "Code review"],
    [
      "对同一组改动做中断后继续审阅，比较恢复时间和漏检情况。",
      "Interrupt the same review and compare recovery time and missed edits.",
    ],
  ],
];
const defaults = {
  p: [
    ["产品体验", "Product experience"],
    [
      "确认适用客户端和开放范围，再记录完成相同任务的步骤数。",
      "Confirm platform and rollout, then compare the number of steps for the same task.",
    ],
  ],
  t: [
    ["工程验证", "Technical validation"],
    [
      "核对版本和运行条件。使用同一份输入复现结果，记录耗时与失败率。",
      "Check versions and conditions. Reproduce with the same input and measure duration and failure rate.",
    ],
  ],
  o: [
    ["运营观察", "Go-to-market"],
    [
      "核对目标人群、参与条件及有效期，观察活动结束后的持续使用。",
      "Verify the audience, terms and duration. Look for repeat use after the campaign.",
    ],
  ],
};
const question = (e) =>
  (prompts.find(([rx]) => rx.test(e.title)) || prompts.find(([rx]) => rx.test(e.summary.slice(0, 160))))?.slice(
    1,
  ) || defaults[e.lens];
// Prefer launches and consequential changes. Do not reward a high-volume release bot.
const bylineKey = (e) => e.product + "|" + e.author;
function importance(e) {
  let score = unread(e) ? 3 : 0;
  if (e.author && s.authors.includes(bylineKey(e))) score += 6;
  if (e.manual) return score - 3;
  if (/\[bot\]|test\(|chore\(/i.test((e.author || "") + e.title)) score -= 5;
  if (originalLanguage(e) === content()) score += 2;
  if (/retired|retirement of|deadline|停用|涨价|停止服务|下线/i.test(e.title)) score += 4;
  if (
    /now available|desktop|macOS|桌面|客户端|发布|推出|新增|点选|上线|公测|Point and Chat|code review/i.test(
      e.title,
    )
  )
    score += 2;
  if (e.title.length < 70) score++;
  if (e.lens === "p") score++;
  return score;
}
function rows() {
  let data = view.page === "saved" ? s.cache.filter((e) => s.saved.includes(e.id)) : allFollowed();
  if (view.area) data = data.filter((e) => [view.area, "both"].includes(e.segment));
  if (view.product) data = data.filter((e) => e.product === view.product);
  if (view.filter) data = data.filter((e) => e.lens === view.filter);
  data = data.filter((e) => within(e, view.day));
  if (view.byline) data = data.filter((e) => bylineKey(e) === view.byline);
  if (view.unread) data = data.filter(unread);
  if (view.q)
    data = data.filter((e) =>
      includes(
        [
          products[e.product].slice(1, 4),
          e.title,
          e.summary,
          e.author,
          sourceName(e, 0),
          sourceName(e, 1),
          s.translations[e.id]?.title,
          kind[e.lens],
          e.url,
          question(e)[0],
        ]
          .flat(3)
          .join(" "),
        view.q,
      ),
    );
  data.sort(orderByTime);
  if (s.sort === "top" && !view.q && data.length) {
    const seen = new Set(),
      top = [];
    for (let e of data.filter(inWeek).sort((a, b) => importance(b) - importance(a) || orderByTime(a, b))) {
      if (!seen.has(e.product) && top.length < 3) {
        seen.add(e.product);
        top.push(e);
      }
    }
    return { list: top.concat(data.filter((e) => !top.includes(e))), priority: top.length };
  }
  return { list: data, priority: 0 };
}
