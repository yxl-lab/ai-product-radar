const reportLangs = () => (s.reportLang === "both" ? [0, 1] : [Number(s.reportLang)]);
const reportTitle = ["AI 编程与办公周报", "AI coding & productivity brief"];
const publisher = (lang) => lang ? "AI Product Radar" : "AI Product Radar · AI 产品雷达";
const selected = () => s.week.map(id).filter(Boolean);
const reportPicker = () =>
  pick(
    "reportLang",
    [
      [0, "中文"],
      [1, "English"],
      ["both", ui("中英双语", "Bilingual")],
    ],
    s.reportLang,
    ui("周报语言", "Brief language"),
  );
function narrative(l) {
  const items = selected().sort(orderByTime),
    { ok, total } = health();
  if (!items.length) return {};
  const start = dayLabel(items.at(-1), l, true),
    end = dayLabel(items[0], l, true);
  const period = start === end ? start : `${start} – ${end}`;
  const note = l
    ? `${ok} of ${total} active sources checked. Check original links for context. Untranslated excerpts remain in their original language.`
    : `${total} 个启用来源中已成功检查 ${ok} 个。请核对原文链接。未翻译的内容保留原文。`;
  const sections = items.map((e) => {
    const show = reading(e, l);
    return {
      e,
      date: dayLabel(e, l, true),
      title: show.title,
      summary: show.summary,
      credit: sourceName(e, l) + (e.author ? " · " + e.author : ""),
      flag: [
        kind[e.lens][l],
        e.manual ? (l ? "Unverified" : "待核实") : "",
        show !== e ? (l ? "System translation" : "系统译文") : "",
      ]
        .filter(Boolean)
        .join(" · "),
      test: question(e)[1][l],
    };
  });
  return { period, note, sections };
}
function report() {
  const items = selected();
  function edition(l) {
    const { period, note, sections } = narrative(l);
    return `<section class="edition" lang="${locale(l)}"><div class="period"><img src="brand.png" alt="" width="24" height="24">${publisher(l)} <span>${period}</span></div><h2>${reportTitle[l]}</h2>
  <p class="hint">${note}</p>
  ${sections
    .map(
      ({
        e,
        title,
        date,
        summary,
        test,
        credit,
        flag,
      }) => `<div class="entry"><div class="byline">${logo(e.product)}<b>${name(e.product, l)}</b><span class="meta">${flag}</span><small>${date}</small></div>
  <h3>${escape(title)}</h3><p>${escape(summary)}</p><p><b>${l ? "Test — " : "建议验证　"}</b>${test}</p>
  <div class="row spread"><div class="refs">${url(e.url, escape(credit))}</div>${l === reportLangs()[0] ? iconBtn("week:" + e.id, "circle-minus", ui("从周报移除", "Remove from brief")) : ""}</div></div>`,
    )
    .join("")}</section>`;
  }
  return `<div class="scroll full"><div class="page report"><div class="spread row mast"><h1>${sym("newspaper")}${ui("每周简报", "Weekly brief")} <span>${items.length}</span></h1><div class="row">${reportPicker()}${items.length ? btn("download", "file-down", ui("导出 Markdown", "Export Markdown"), "primary") : ""}</div></div>
 <div class="row spread hint">${ui("手选草稿 · 不包含私人备注", "Curated draft · Private notes excluded")}<div class="row">${btn("suggest", "sparkles", ui("补充近 7 天精选", "Add weekly picks"), "plain")}${items.length ? btn("resetWeek", null, ui("清空草稿", "Clear draft")) : ""}</div></div>
 ${items.length ? reportLangs().map(edition).join("") : `<div class="empty">${sym("newspaper")}${ui("在收件箱选择「加入周报」，或自动选取最近 7 天的 5 条动态。", "Select Add to brief in the inbox or start with up to five picks from the last seven days.")}${btn("page:feed", "inbox", ui("查看动态", "Browse inbox"))}</div>`}</div></div>`;
}
function suggest() {
  const chosen = new Set(),
    picks = [];
  for (const e of allFollowed()
    .filter((e) => inWeek(e) && !e.manual)
    .sort((a, b) => importance(b) - importance(a) || orderByTime(a, b))) {
    if (!chosen.has(e.product) && picks.length < 5) {
      picks.push(e.id);
      chosen.add(e.product);
    }
  }
  const old = s.week.length;
  s.week = [...new Set([...s.week, ...picks])];
  notify(ui(`新增 ${s.week.length - old} 条精选`, `${s.week.length - old} new picks`));
}
const mdText = (text) =>
  escape(text)
    .replace(/\s+/g, " ")
    .replace(/([\\`*_{}[\]<>#+!~|])/g, "\\$1");
function markdown() {
  return reportLangs()
    .map((l) => {
      const { period, note, sections } = narrative(l);
      return [
        `# ${reportTitle[l]} · ${period}`,
        `**${publisher(l)}**`,
        note,
        ...sections.map(({ e, date, title, summary, test, credit, flag }) =>
          [
            `## ${name(e.product, l)} · ${mdText(title)}`,
            `${date} · ${flag}`,
            mdText(summary),
            `**${l ? "Test" : "建议验证"}** ${test}`,
            `[${mdText(credit)}](<${e.url}>)`,
          ].join("\n\n"),
        ),
      ].join("\n\n");
    })
    .join("\n\n---\n\n");
}
function download() {
  if (!selected().length) return;
  const text = markdown();
  if (native) {
    post("export", { text });
    return;
  }
  const a = document.createElement("a"),
    href = URL.createObjectURL(new Blob([text], { type: "text/markdown;charset=utf-8" }));
  a.href = href;
  const today = new Date();
  const date = [today.getFullYear(), today.getMonth() + 1, today.getDate()]
    .map((v) => String(v).padStart(2, "0")).join("-");
  a.download = `AI-Product-Radar-${date}.md`;
  a.click();
  setTimeout(() => URL.revokeObjectURL(href), 3000);
}
function modal(what) {
  view.dialog = what;
  let title = "",
    body = "",
    end = btn("close", "check", ui("完成", "Done"), "primary");
  const setting = (label, control) => `<div class="setting"><b>${label}</b>${control}</div>`;
  if (what === "preferences") {
    title = ui("偏好设置", "Preferences");
    body =
      setting(
        ui("界面语言", "Interface"),
        seg(
          "lang",
          [
            [0, "中文"],
            [1, "English"],
          ],
          s.lang,
        ),
      ) +
      setting(ui("阅读语言", "Reading"), languagePicker()) +
      setting(ui("周报语言", "Weekly brief"), reportPicker()) +
      setting(
        ui("自动检查", "Refresh"),
        pick(
          "interval",
          [
            [0, ui("仅手动", "Manual only")],
            ...[1, 2, 6, 12, 24].map((n) => [n * 60, ui(`每 ${n} 小时`, `Every ${n}h`)]),
          ],
          s.interval,
          ui("检查间隔", "Interval"),
        ),
      ) +
      `<p class="hint">${ui("关闭窗口后，应用留在菜单栏运行。退出应用后暂停自动检查。订阅和笔记保存在本机。翻译功能需 macOS 15 或以上与相应语言包。", "Closing the window keeps checks running in the menu bar. Quitting stops checks. Your library is stored locally. Translation requires macOS 15 or later with language packs.")}</p>`;
  } else if (what === "filterbox") {
    title = ui("筛选与排序", "Filter & sort");
    body =
      setting(
        ui("排序", "Sort"),
        seg(
          "sort",
          [
            ["top", ui("重点优先", "Priority")],
            ["latest", ui("最新发布", "Latest")],
          ],
          s.sort,
        ),
      ) +
      setting(
        ui("阅读状态", "Show"),
        seg(
          "unread",
          [
            [0, ui("全部", "All")],
            [1, ui("仅未读", "Unread")],
          ],
          +view.unread,
        ),
      ) +
      `<p class="hint">${ui("近 7 天的重点优先显示未读、桌面端和重要发布，最多 3 款不同产品。信封按钮切换已读状态。", "Priority picks favor unread items, desktop changes and launches across three products over seven days. Toggle read status with the envelope.")}</p>${btn("readAll", "list-check", ui("将筛选结果标为已读", "Mark matching items read"))}`;
  } else if (what === "add") {
    title = ui("录入公开链接", "Add a public link");
    body = `<form id="addForm">
   <label>${ui("标题", "Title")}<input name="title" required maxlength="180" autocomplete="off"></label>
   <label>${ui("原文链接", "Source link")}<input name="href" type="url" required maxlength="2048" placeholder="https://" autocomplete="off"></label>
   <div class="row">${pick(
     "product",
     Object.keys(products).map((p) => [p, name(p)]),
     view.product || "codex",
     ui("产品", "Product"),
   )}
   ${pick(
     "lens",
     Object.keys(kind).map((k) => [k, kind[k][s.lang]]),
     "p",
     ui("类型", "Type"),
   )}
   ${pick(
     "segment",
     Object.keys(theme).map((k) => [k, theme[k][s.lang]]),
     "code",
     ui("领域", "Sector"),
   )}</div>
   <label>${ui("公开摘要（将随简报导出）", "Public summary (included in exports)")}<textarea name="summary" maxlength="1200"></textarea></label>
   <p class="meta">${ui("仅保存你提供的内容，按录入日期列为待核实。支持 HTTPS 网页、X 和公众号。", "Saved as unverified on today’s date. The app does not fetch this URL. Use an HTTPS link, including X or WeChat.")}</p><p class="warning" id="formError" role="alert"></p>
   <div class="end"><button class="btn primary" type="submit">${ui("保存到收件箱", "Add to inbox")}</button></div></form>`;
    end = "";
  } else {
    const removing = what === "delete";
    title = removing
      ? ui("删除这条手动记录？", "Delete this manual item?")
      : ui("清空周报草稿？", "Clear brief selection?");
    body = `<p class="hint">${removing ? ui("此条记录及对应的备注、收藏、周报选择将从本机移除。", "This also removes its note and any saved or draft entry.") : ui("保留收件箱、收藏和私人备注。", "Inbox entries, saved items and notes will remain.")}</p>`;
    end =
      btn("close", null, ui("取消", "Cancel")) +
      btn(removing ? "remove" : "emptyWeek", null, ui("确认", "Confirm"), "primary");
  }
  const m = $("#modal");
  m.innerHTML = `<div class="row spread"><h3>${title}</h3>${iconBtn("close", "x", ui("关闭", "Close"))}</div>${body}<div class="end">${end}</div>`;
  if (!m.open) m.showModal();
  if (what === "add") m.querySelector("input").focus();
}
