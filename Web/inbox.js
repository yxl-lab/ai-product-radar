function coverage() {
  const items = feeds
    .map((f) => {
      const c = s.health[f.id],
        off = s.paused.includes(f.id),
        muted = s.muted.includes(f.product);
      const note = muted
        ? ui("产品未关注", "Not followed")
        : off
          ? ui("已暂停", "Paused")
          : c?.error
            ? ui("未能检查 · ", "Failed · ") + escape(f.kind ? socialError(c.error) : c.error)
            : c?.lastSuccess
              ? ui(`${c.size} 条匹配`, `${c.size} matched`)
              : ui("等待检查", "Pending");
      return `<div class="sourceLine">${logo(f.product)}<div class="fill"><b>${escape(s.lang ? f.nameEN : f.nameZH)}</b>
  <small class="${c?.error && !off && !muted ? "warning" : ""}">${note} ${c?.lastSuccess ? " · " + ui("上次成功 ", "Last success ") + stamp(c.lastSuccess) : ""}</small></div>
  ${f.kind ? btn("tab:social", null, ui("管理订阅", "Manage"), "plain") : url(f.url, ui("来源", "Source"))}${muted ? btn("follow:" + f.product, "plus", ui("关注", "Follow")) : btn("pause:" + f.id, null, off ? ui("启用", "Enable") : ui("暂停", "Pause"), off ? "tinted" : "")}</div>`;
    })
    .join("");
  return `<div class="row spread hint"><b>${counts()}</b>${btn("refresh", "refresh-cw", busy ? ui("正在检查", "Checking") : ui("现在检查", "Check now"), busy ? "busy" : "primary")}</div>
 <p class="meta">${ui("检查失败时保留上次成功的数据。每个来源每次最多收录 20 条，匹配数为本次解析结果，不是新增条数。", "Failed checks keep previous results. Each source returns at most 20 matches per check, including previously seen items.")}</p><div class="directory">${items}</div>`;
}
function listing() {
  const { list, priority } = rows(),
    l = content();
  const index = list.findIndex((e) => e.id === view.selected);
  if (index < 0) view.selected = list[0]?.id || "";
  view.position = Math.max(0, index) + 1;
  view.total = list.length;
  const dates = [
    ["1", ui("今天", "Today")],
    ["7", ui("近 7 天", "7 days")],
    ["30", ui("近 30 天", "30 days")],
    ["all", ui("全部日期", "All dates")],
  ];
  const activeSource = feeds.find((f) => f.id === view.sourceID);
  const sourceTag = activeSource ? btn("clearSource", "x", escape(s.lang ? activeSource.nameEN : activeSource.nameZH), "tinted sourceTag") : "";
  const size = Math.min(list.length, Math.max(view.limit, index + 1));
  const html = list
    .slice(0, size)
    .map((e, i) => {
      let group = "";
      if (i === 0 && priority > 0) group = `${sym("radar")}${ui("优先阅读", "Priority reads")}`;
      if (i === priority) group = sym("clock-3") + ui("按发布日期", "By date");
      return `${group ? `<div class="group">${group}</div>` : ""}
   <button data-act="event:${e.id}" class="event ${e.id === view.selected ? "current" : ""}" aria-current="${e.id === view.selected}">
    <div class="byline">${logo(e.product)}<b>${name(e.product, l)}</b>${pill(e)}
    <small>${s.week.includes(e.id) ? sym("file-check") : ""}${s.saved.includes(e.id) ? sym("bookmark") : ""}${dayLabel(e)}</small></div>
    <div class="headline">${unread(e) ? '<i class="dot"></i>' : ""}${escape(reading(e).title)}</div>
    <div class="under">${sym(e.manual ? "link" : sourceFor(e)?.kind ? "messages-square" : "rss")}${escape(sourceName(e))}${e.author ? " · " + escape(e.author) : ""}${e.revised ? ui(" · 已修订", " · Revised") : ""}</div>
   </button>`;
    })
    .join("");
  let empty = ui("没有匹配的事件", "No matching items"),
    why = ui("试试其他日期或查看信源状态。", "Try another date range or check source health.");
  if (busy) {
    empty = ui("正在检查公开来源", "Checking public sources");
    why = ui("首次加载可能需要一些时间。", "The first refresh may take a moment.");
  }
  if (view.page === "saved") {
    empty = ui("暂无匹配的收藏", "No saved matches");
    why = ui("在详情页点击书签即可收藏。", "Use the bookmark in the reading pane to save an item.");
  }
  return `<section id="list"><div class="listhead">
  <div class="row spread"><h1>${title()} <span>${list.length}</span></h1><div class="datepick">${sym("calendar-days")}${pick("day", dates, view.day, ui("日期范围", "Date range"))}</div></div>
  <div class="spread filters"><div class="tabs">${["", "p", "t", "o"].map((k) => `<button data-act="filter:${k}" aria-pressed="${view.filter === k}">${k ? kind[k][s.lang] : ui("全部", "All")}</button>`).join("")}</div>
  ${iconBtn("filterbox", "sliders-horizontal", ui("筛选与排序", "Filter & sort"), view.unread || s.sort !== "top" ? "tinted" : "")}</div>
  </div><div class="scroll" id="stream">${sourceTag}${matches()}${
    html ||
    `<div class="empty">${sym("inbox")}<strong>${empty}</strong><p>${why}</p>
  ${btn("page:feed", "arrow-left", ui("返回收件箱", "Back to inbox"))}${btn("coverage", "rss", ui("查看信源", "Check coverage"), "plain")}</div>`
  }
  ${size < list.length ? btn("more", null, ui("加载更多", "Show more"), "more") : ""}</div></section>`;
}
function excerpt(text) {
  if (!text)
    return `<p class="lead">${ui("来源只提供了标题，请打开原文核实内容。", "Only a title was provided. Open the original to check details.")}</p>`;
  const clean = text.replace(/^(重点功能 |基础体验 |Everyday Polish |Improvements |New Features )+/g, "");
  const limit = /[\u3400-\u9fff]/.test(clean) ? 132 : 300;
  if (clean.length <= limit + 65) return `<p class="lead">${escape(clean)}</p>`;
  const first = clean.slice(0, limit),
    pos = Math.max(first.lastIndexOf("。"), first.lastIndexOf(". "));
  const cutoff = pos > limit * 0.35 ? pos + 1 : limit;
  return `<p class="lead">${escape(clean.slice(0, cutoff))}${cutoff === limit ? "…" : ""}</p>
 <details class="translation"><summary>${ui("继续阅读摘录", "Continue reading")}</summary><p>${escape(clean.slice(cutoff))}</p></details>`;
}
function article() {
  const e = id(view.selected);
  if (!e)
    return `<section id="article" class="empty"><div class="quiet">${sym("radar")}${ui("选择一条动态查看详情", "Select an update to read")}</div>
 ${view.product ? url(products[view.product][4], ui("查看官方来源", "Visit official source")) : ""}
 ${btn("page:examples", "book-open", ui("浏览双语案例", "Explore the bilingual casebook"))}</section>`;
  const k = e.id,
    p = e.product,
    l = content(),
    read = !unread(e),
    book = s.saved.includes(k),
    shown = reading(e),
    translated = shown !== e;
  const [topic, test] = question(e);
  const peer = allFollowed().find(
    (o) =>
      o.id !== k &&
      o.product !== p &&
      !o.manual &&
      !/\[bot\]/.test(o.author || "") &&
      !Object.values(defaults).some((d) => d[0] === topic) &&
      question(o)[0] === topic &&
      inWeek(o),
  );
  const origin = new URL(e.url).hostname;
  return `<section id="article"><div class="tools">
 <div class="widekeys">${iconBtn("prev", "chevron-up", ui("上一条", "Previous"))}<span aria-hidden="true">${view.position} / ${view.total}</span>${iconBtn("next", "chevron-down", ui("下一条", "Next"))}</div>
 ${iconBtn("back", "arrow-left", ui("返回列表", "Back to list"), "back")}
 <div class="row">
 ${e.manual ? iconBtn("delete:" + k, "trash-2", ui("删除手动记录", "Delete manual entry")) : ""}
 ${iconBtn("read:" + k, read ? "mail" : "mail-open", read ? ui("标为未读", "Mark unread") : ui("标为已读", "Mark as read"), read ? "ink" : "")}
 ${iconBtn("save:" + k, book ? "bookmark-check" : "bookmark", book ? ui("取消收藏", "Unsave") : ui("收藏", "Save"), book ? "ink" : "")}
 ${pinBtn(k)}</div></div>
 <div class="scroll" id="reader"><article>
 <div class="productrow">${logo(p)}<div><strong>${name(p, l)}</strong><div class="meta">${escape(sourceName(e, l))}</div></div>
 <div class="spacer"></div>${languagePicker()}</div>
 <h2>${escape(shown.title)}</h2>
 <div class="tags">${pill(e)}<span class="confirmed">${sym(e.manual ? "link" : "rss")}${e.manual ? ui("待核实", "Unverified") : sourceFor(e)?.kind ? ui("社交订阅", "Social feed") : ui("公开来源", "Public source")}</span><span class="time">${dayLabel(e, l, true)}</span></div>
 ${excerpt(shown.summary)}
 ${
   translated
     ? `<details class="translation"><summary>${ui("系统译文 · 查看原文", "System translation · View original")}</summary><p>${escape(e.title)}<br>${escape(e.summary)}</p></details>`
     : `<div class="translate">${canTranslate ? btn("translate:" + k, "languages", translating === k ? ui("正在翻译…", "Translating…") : originalLanguage(e) ? ui("翻译成中文", "Translate to Chinese") : ui("翻译成英文", "Translate to English"), "plain") : ""}</div>`
 }
 <div class="insight"><h3>${sym("radar")}${ui("建议验证", "What to test")} · ${topic[s.lang]}</h3><p>${test[s.lang]}</p>
 ${peer ? `<div class="action"><b>${ui("对照阅读", "Compare")}</b><button data-act="open:${peer.id}">${name(peer.product)} · ${escape(reading(peer).title)}</button></div>` : ""}</div>
 <section class="evidence"><h3>${sym("link")}${ui("原始出处", "Source")}</h3>
 ${url(e.url, `<div class="srcico">${sym("file-text")}</div><span>${escape(sourceName(e))}<small>${escape(origin)} · ${dayLabel(e, s.lang, true)}</small></span>`, "source")}
 ${e.author ? `<button class="author" data-act="author:${k}">${sym("search")}${ui("署名", "Byline")} · ${escape(e.author)}</button>${btn("trackAuthor:" + k, s.authors.includes(bylineKey(e)) ? "check" : "plus", s.authors.includes(bylineKey(e)) ? ui("已关注署名", "Following byline") : ui("关注署名", "Follow byline"), "plain")}` : ""}</section>
 <section class="note"><h3>${sym("notebook-pen")}${ui("我的备注", "Private notes")}<small>${ui("仅保存在本机，不随周报导出", "Local only · Excluded from exports")}</small></h3>
 <textarea maxlength="1800" aria-label="${ui("我的备注", "Private notes")}" id="notes" placeholder="${ui("写下产品假设或下一步验证计划…", "Record a hypothesis or a follow-up…")}">${escape(s.notes[k] || "")}</textarea></section>
 </article></div></section>`;
}
function languagePicker() {
  return pick(
    "readLang",
    [
      ["auto", ui("跟随界面", "Match UI")],
      [0, "中文"],
      [1, "English"],
    ],
    s.readLang,
    ui("阅读语言", "Reading language"),
  );
}
function examplePage() {
  const l = content();
  return `<div class="scroll full"><div class="page casebook">
 <div class="row spread mast"><h1>${sym("book-open")}${ui("双语案例", "Bilingual casebook")}</h1>${languagePicker()}</div>
 <p class="hint">${ui("2026 年 12 月 7–12 日的精选档案与人工解读。案例不计入实时收件箱。", "Selected historical updates with editorial commentary, Dec 7–12, 2026. Excluded from the live inbox.")}</p>
 ${casebook
   .map(
     (
       e,
     ) => `<details class="example"><summary><span>${logo(e.product)}${name(e.product, l)}</span>${e.title[l]}</summary>
 <p>${e.fact[l]}</p><div class="insight"><h3>${l ? "PM perspective" : "产品经理视角"}</h3><p>${e.analysis[l]}</p><div class="action">${e.test[l]}</div></div>
 <div class="refs">${e.refs.map((r) => url(r[4], r[l + 2])).join("")}</div></details>`,
   )
   .join("")}</div></div>`;
}
