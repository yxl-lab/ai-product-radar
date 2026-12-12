function header() {
  document.documentElement.lang = s.lang ? "en" : "zh-CN";
  document.title = ui("AI Product Radar · AI 产品雷达", "AI Product Radar");
  const schedule = s.interval ? ui(`每 ${s.interval / 60} 小时检查`, `Every ${s.interval / 60}h`) : ui("仅手动", "Manual only");
  $("header").innerHTML =
    `<div class="cap"><span class="lights" aria-hidden="true"><i></i><i></i><i></i></span><button class="cap-label" data-act="preferences" title="${ui("检查频率", "Check interval")}">${sym("clock-3")} ${schedule}</button>${iconBtn("menu", "panel-left", ui("侧边栏", "Toggle sidebar"))}</div>
 <div class="top"><div class="breadcrumb">${iconBtn("refresh", "refresh-cw", ui("刷新所有来源", "Refresh sources"), busy ? "busy" : "")}<button data-act="coverage">${busy ? ui("正在更新…", "Checking…") : s.lastCheck ? ui("上次检查 ", "Checked ") + new Date(s.lastCheck).toLocaleTimeString(locale(s.lang), { hour: "2-digit", minute: "2-digit" }) : ui("检查来源", "Check sources")}</button></div>
 <label id="find">${sym("search")}<input aria-label="${ui("搜索动态", "Search updates")}" id="query" value="${escape(view.q)}" placeholder="${ui("搜索产品、功能、发布人…", "Search products, features, authors…")}">${view.q ? iconBtn("clear", "x", ui("清空", "Clear")) : "<kbd>⌘ K</kbd>"}</label>
 <div class="lang"><button class="btn quickadd" data-act="add" title="${ui('录入链接','Add link')} · ⌘N">${sym("clipboard-plus")}${ui("录入链接", "Add link")}</button>${seg(
   "lang",
   [
     [0, "中"],
     [1, "EN"],
   ],
   s.lang,
 )}${iconBtn("preferences", "settings-2", ui("语言与偏好", "Language & preferences"))}</div></div>`;
}
function sidebar() {
  const items = allFollowed(),
    pending = items.filter(unread).filter(inWeek).length;
  const line = (cmd, ic, txt, n, on) =>
    `<button class="line ${on ? "chosen" : ""}" data-act="${cmd}" aria-current="${on ? "page" : "false"}">${ic}<span>${txt}</span>${n !== "" ? `<small>${n}</small>` : ""}</button>`;
  const plain = view.page === "feed" && !view.area && !view.product;
  const { ok, total, failed } = health();
  $("aside").innerHTML = `
 <div class="brand"><img src="brand.png" alt="" width="40" height="40"><div><b>AI Product Radar</b><small>${ui("AI 产品雷达", "AI coding & productivity")}</small></div></div>
 <nav>
 ${line("page:feed", sym("inbox"), ui("情报收件箱", "Inbox"), pending, plain)}
 ${line("page:saved", sym("bookmark"), ui("我的收藏", "Saved"), s.saved.length || "", view.page === "saved")}
 ${line("page:report", sym("newspaper"), ui("每周简报", "Weekly brief"), s.week.length, view.page === "report")}
  ${line("page:examples", sym("book-open"), ui("双语案例", "Casebook"), "", view.page === "examples")}
 <h4>${ui("关注领域", "Sectors")}</h4>
 ${Object.entries(theme)
   .map(([a, n]) =>
     line(
       "area:" + a,
       sym(a === "code" ? "square-terminal" : "briefcase-business"),
       n[s.lang],
       "",
       view.area === a,
     ),
   )
   .join("")}
 <h4>${ui("关注的产品", "Watchlist")}${iconBtn("products", "plus", ui("管理关注", "Manage watchlist"))}</h4>
 ${Object.keys(products)
   .filter((p) => !s.muted.includes(p))
   .map((p) =>
     line(
       "product:" + p,
       logo(p),
       name(p),
       items.filter((e) => e.product === p).length || "",
       view.product === p,
     ),
   )
   .join("")}
 </nav><div class="foot">${line("page:sources", sym("radio-tower"), ui("信源与团队", "Sources & teams"), "", view.page === "sources")}
 <button data-act="coverage" class="offline ${total && ok === total ? "healthy" : ""}">
  <span><i></i>${busy ? ui("正在检查…", "Checking…") : counts()}${sym("chevron-right")}</span>
  <svg aria-hidden="true" viewBox="0 0 200 3" preserveAspectRatio="none">
    <rect width="200" height="3" rx="1.5" fill="currentColor" opacity=".16"/>
    <rect width="${total ? 200 * ok / total : 0}" height="3" rx="1.5" fill="#22a37d"/>
    <rect x="${total ? 200 * (1 - failed / total) : 200}" width="${total ? 200 * failed / total : 0}" height="3" rx="1.5" fill="#f99462"/>
  </svg>
 </button></div>`;
}
function sources() {
  let body;
  if (view.tab === "social") body = socialPage();
  if (view.tab === "products")
    body = `<p class="hint">${ui("选择想要自动检查的产品。取消关注会隐藏收件箱中的对应事件，保留收藏与周报。", "Choose which products to check for updates. Unfollowing leaves your saved items and brief intact.")}</p>
 ${Object.keys(products)
   .map((p) => {
     let count = s.cache.filter((e) => e.product === p).length;
     let tip = {
       wk: ui("保留独立历史，关联千问办公", "Separate history, linked to QwenWork"),
       build: ui("含 Cursor 历史名称", "Includes the former Cursor name"),
       db: ui("亦可搜索「豆包办公」", "Also indexed as 豆包办公"),
       cc: ui("桌面端与通用更新分开核对", "Verify desktop coverage separately"),
       bolt: ui("独立的应用构建产品", "Independent app builder"),
     }[p];
     return `<div class="sourceLine">${logo(p)}<div class="fill"><b>${name(p)}</b><small>${tip || (count ? ui(count + " 条记录", count + (count === 1 ? " item" : " items")) : ui("暂无记录", "No items yet"))}</small></div>
 ${url(products[p][4], ui("官网", "Official"))}${btn("follow:" + p, s.muted.includes(p) ? "plus" : "check", s.muted.includes(p) ? ui("关注", "Follow") : ui("已关注", "Following"), s.muted.includes(p) ? "" : "tinted")}</div>`;
   })
   .join("")}`;
  if (view.tab === "teams")
    body = `<p class="hint">${ui("职务以发表时为准。列为候选仅在本机保存，订阅账号可在「社交订阅」中管理。", "Roles reflect the cited publication. Shortlists are local. Manage account subscriptions in Social feeds.")}</p>
 ${s.authors
   .map((key, i) => {
     const p = key.split("|")[0];
     return `<div class="sourceLine">${logo(p)}<button class="fill" data-act="byline:${i}"><b>${escape(key.slice(key.indexOf("|") + 1))}</b><small>${name(p)} · ${ui("优先阅读这位发布人的动态", "Prioritize this byline")}</small></button>${btn("untrack:" + i, null, ui("取消关注", "Unfollow"))}</div>`;
   })
   .join("")}
 ${candidates.map(([p, n, z, en, href], i) => `<div class="sourceLine">${logo(p)}<div class="fill"><b>${n}</b><small>${name(p)} · ${ui(z, en)}</small></div>${url(href, ui("身份出处", "Byline"))}${btn("person:" + i, s.people.includes(i) ? "check" : "plus", s.people.includes(i) ? ui("已选", "Listed") : ui("列为候选", "Shortlist"), s.people.includes(i) ? "tinted" : "")}</div>`).join("")}
 ${xSuggestions()}`;

  if (view.tab === "feeds") body = coverage();
  const standalone = view.tab === "social" || view.tab === "feeds";
  return `<div class="scroll full"><div class="page sources"><div class="row spread mast"><h1>${sym("radio-tower")}${ui("信源与团队", "Sources & teams")}</h1>
 ${btn("socialAdd:wechat", "plus", ui("添加订阅", "Add subscription"), "primary")}</div>
 <div class="tabs big">${[
   ["social", ui("社交订阅", "Social feeds")],
   ["products", ui("关注产品", "Products")],
   ["teams", ui("团队与 X", "Teams & X")],
   ["feeds", ui("接入情况", "Coverage")],
 ]
   .map(([v, t]) => `<button data-act="tab:${v}" aria-pressed="${v === view.tab}">${t}</button>`)
   .join("")}</div>${standalone ? body : `<div class="directory">${body}</div>`}</div></div>`;
}
