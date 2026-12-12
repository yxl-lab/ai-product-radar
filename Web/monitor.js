function header() {
  document.documentElement.lang = s.lang ? "en" : "zh-CN";
  document.title = ui("Relaywatch · 观澜", "Relaywatch");
  $("header").innerHTML =
    `<div class="cap"><span class="lights" aria-hidden="true"><i></i><i></i><i></i></span>${btn("add", "clipboard-plus", ui("录入链接", "Add link"), "plain quickadd")}${iconBtn("menu", "panel-left", ui("侧边栏", "Toggle sidebar"))}</div>
 <div class="top"><div class="breadcrumb">${iconBtn("refresh", "refresh-cw", ui("刷新所有来源", "Refresh sources"), busy ? "busy" : "")}<button data-act="coverage">${busy ? ui("正在更新…", "Checking…") : s.lastCheck ? ui("上次检查 ", "Checked ") + new Date(s.lastCheck).toLocaleTimeString(locale(s.lang), { hour: "2-digit", minute: "2-digit" }) : ui("检查来源", "Check sources")}</button></div>
 <label id="find">${sym("search")}<input aria-label="${ui("搜索动态", "Search updates")}" id="query" value="${escape(view.q)}" placeholder="${ui("搜索产品、功能、发布人…", "Search products, features, authors…")}">${view.q ? iconBtn("clear", "x", ui("清空", "Clear")) : "<kbd>⌘ K</kbd>"}</label>
 <div class="lang">${seg(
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
    `<button class="line ${on ? "chosen" : ""}" data-act="${cmd}">${ic}<span>${txt}</span>${n !== "" ? `<small>${n}</small>` : ""}</button>`;
  const plain = view.page === "feed" && !view.area && !view.product;
  $("aside").innerHTML = `
 <div class="brand"><span class="appicon">${sym("radar")}</span>Relaywatch</div>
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
 <h4>${ui("关注的产品", "Watchlist")}${iconBtn("page:sources", "plus", ui("管理关注", "Manage watchlist"))}</h4>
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
 <button data-act="coverage" class="offline ${health().total && health().ok === health().total ? "healthy" : ""}"><i></i>${counts()}</button></div>`;
}
function sources() {
  let body;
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
    body = `<p class="hint">${ui("职务按原文发表时记录。点选可列为关注候选，暂未接入社交账号。", "Roles reflect the cited publication. Shortlist public contributors locally. Social accounts are not connected.")}</p>
 ${s.authors
   .map((key, i) => {
     const p = key.split("|")[0];
     return `<div class="sourceLine">${logo(p)}<button class="fill" data-act="byline:${i}"><b>${escape(key.slice(key.indexOf("|") + 1))}</b><small>${name(p)} · ${ui("优先阅读这位发布人的动态", "Prioritize this byline")}</small></button>${btn("untrack:" + i, null, ui("取消关注", "Unfollow"))}</div>`;
   })
   .join("")}
 ${candidates.map(([p, n, z, en, href], i) => `<div class="sourceLine">${logo(p)}<div class="fill"><b>${n}</b><small>${name(p)} · ${ui(z, en)}</small></div>${url(href, ui("身份出处", "Byline"))}${btn("person:" + i, s.people.includes(i) ? "check" : "plus", s.people.includes(i) ? ui("已选", "Listed") : ui("列为候选", "Shortlist"), s.people.includes(i) ? "tinted" : "")}</div>`).join("")}
 <h3 class="listtitle">${ui("X 官方账号 · 未连接", "Official X accounts · Disconnected")}</h3>
 ${[
   ["codex", "OpenAIDevs"],
   ["bot", "grok"],
   ["qo", "qoder_ai_ide"],
   ["trae", "Trae_ai"],
 ]
   .map(
     ([p, n]) =>
       `<div class="sourceLine">${logo(p)}<div class="fill"><b>${name(p)}</b><small>${ui("未启用 API · 无帖文数据", "API disabled · No posts collected")}</small></div>${url("https://x.com/" + n, "@" + n)}</div>`,
   )
   .join("")}`;

  if (view.tab === "feeds") body = coverage();
  return `<div class="scroll full"><div class="page"><h1>${ui("信源与团队", "Sources & teams")}</h1>
 <div class="tabs big">${[
   ["products", ui("关注产品", "Products")],
   ["teams", ui("团队与 X", "Teams & X")],
   ["feeds", ui("接入情况", "Coverage")],
 ]
   .map(([v, t]) => `<button data-act="tab:${v}" aria-pressed="${v === view.tab}">${t}</button>`)
   .join("")}</div>${body}</div></div>`;
}
