function closeDialog() {
  view.dialog = "";
  $("#modal").close();
}
$("#modal").addEventListener("close", () => {
  view.dialog = "";
});
document.addEventListener("submit", (event) => {
  event.preventDefault();
  const form = event.target;
  if (form.id !== "addForm") return;
  const field = (n) => form.querySelector(`[data-select="${n}"]`).value;
  const data = new FormData(form),
    title = data.get("title").trim(),
    url = safeURL(data.get("href"));
  if (!title || !url) {
    $("#formError").textContent = ui("请填写标题和有效的 HTTPS 链接。", "Enter a title and a valid HTTPS URL.");
    return;
  }
  const product = field("product"),
    existing = s.cache.find((e) => e.product === product && e.url === url);
  const entry = existing || {
    id: "manual-" + crypto.randomUUID(),
    product,
    title,
    summary: data.get("summary").trim(),
    url,
    lens: field("lens"),
    segment: field("segment"),
    published: new Date().toISOString(),
    sourceID: "manual",
    manual: true,
  };
  if (!existing) s.cache.unshift(entry);
  if (s.muted.includes(product)) updateList("muted", product);
  closeDialog();
  jump();
  view.day = "all";
  move(entry.id);
  write();
  notify(existing ? ui("已定位已有记录", "Showing existing item") : ui("已添加到收件箱", "Added to inbox"));
});
function requestRefresh() {
  if (!native) {
    notify(ui("请在 macOS 客户端中检查来源。", "Refresh in the macOS app."));
    return;
  }
  if (!busy) {
    status();
    post("refresh");
  }
}
function restoreState(raw, lang) {
  try {
    const parsed = JSON.parse(raw);
    if ((parsed.cache && !Array.isArray(parsed.cache)) || !parsed || typeof parsed !== "object")
      throw new Error("Invalid library");
    s = { ...defaultState(), lang, ...parsed };
    s.cache = s.cache.filter(validEntry);
  } catch {
    writeBlocked = true;
    notify(ui("资料库无法读取，已暂停写入。", "Cannot read library. Saving is paused."));
  }
}
function smoke(stage) {
  if (!preview) return;
  if (stage.startsWith("social-")) {
    s.lang = stage.endsWith("zh") ? 0 : 1;
    jump("sources");
    view.tab = "social";
    render();
    if (!document.querySelector(".social-row")) return post("failed", { message: "Missing social accounts" });
    setTimeout(() => post("snapshot", { lang: stage }), 400);
    return;
  }
  if (s.cache.length < 1 || !health().ok || !document.querySelector(".event")) {
    post("failed", { message: "No live records" });
    return;
  }
  s.lang = stage === "zh" ? 0 : 1;
  {
    // Use a real changelog with an excerpt when available. No sample entries are added to the inbox.
    const e =
      rows()
        .list.slice(0, 3)
        .find((e) => originalLanguage(e) === s.lang && e.summary.length > 40 && e.summary.length <= 1200) ||
      rows().list[0];
    if (e) view.selected = e.id;
  }
  render();
  setTimeout(() => post("snapshot", { lang: stage }), 400);
}
window.relayReceive = (type, payload) => {
  switch (type) {
    case "boot": {
      const raw = JSON.parse(payload);
      preview = raw.preview === "1";
      canTranslate = raw.translation === "1";
      feeds = JSON.parse(raw.sources);
      const presets = JSON.parse(raw.presets || "[]");
      wechatPresets = presets.filter((p) => p.kind === "wechat");
      xPresets = presets.filter((p) => p.kind === "xfeed");
      xConnected = raw.xConnected === "1";
      restoreState(raw.library, raw.lang === "en" ? 1 : 0);
      document.documentElement.classList.toggle("capture", preview);
      render();
      if (raw.socialError) notify(socialError(raw.socialError));
      if (s.interval > 0 && Date.now() - s.lastCheck >= s.interval * 60000) requestRefresh();
      return;
    }
    case "social": {
      const reply = JSON.parse(payload);
      if (!reply.error) {
        const prev = feeds;
        feeds = reply.feeds;
        xConnected = reply.xConnected;
        if (reply.action === "add") {
          const account = feeds.find((f) => f.id === reply.id);
          if (account) s.muted = s.muted.filter((p) => p !== account.product);
        } else if (reply.action === "remove") {
          s.paused = s.paused.filter((k) => k !== reply.id);
          delete s.health[reply.id];
          delete s.xCursors[reply.id];
          if (view.sourceID === reply.id) view.sourceID = "";
          for (const e of s.cache) {
            if (e.sourceID === reply.id && !e.origin) {
              const f = prev.find((f) => f.id === e.sourceID);
              if (f) e.origin = { kind: f.kind, nameZH: f.nameZH, nameEN: f.nameEN };
            }
            if (e.alsoFrom) e.alsoFrom = e.alsoFrom.filter((k) => k !== reply.id);
          }
        }
        write();
      }
      socialReply(reply.action, reply.error);
      if (!reply.error && reply.action === "add") {
        status();
        post("socialRefresh", { id: reply.id });
      }
      return;
    }
    case "busy":
      busy = true;
      render("all");
      return;
    case "results": {
      const editing = document.activeElement,
        position = editing?.selectionStart;
      busy = false;
      const batch = JSON.parse(payload);
      const added = receive(Array.isArray(batch) ? batch : batch.items, batch.partial);
      // Commit the API cursor in the same atomic save as its posts.
      Object.assign(s.xCursors, batch.cursors || {});
      write();
      render("all");
      if (editing?.id === "query" || editing?.id === "notes") {
        const input = $("#" + editing.id);
        if (input) {
          input.focus({ preventScroll: true });
          input.setSelectionRange(position, position);
        }
      }
      if (preview) smoke("zh");
      else notify(ui(`新增 ${added} 条 · `, `${added} new · `) + counts());
      return;
    }
    case "nextScreenshot":
      smoke(payload || "en");
      return;
    case "empty":
      notify(ui("请先启用一个信源", "Enable at least one source"));
      return;
    case "storageError":
      notify(ui("无法写入本地资料库", "Could not save your library"));
      return;
    case "exported":
      notify(ui("周报已导出", "Brief exported"));
      return;
    case "exportError":
      notify(ui("文件保存失败", "Unable to save file"));
      return;
    case "translationFailed":
      translating = "";
      render("all");
      notify(ui("翻译未完成，请检查系统语言包。", "Could not translate. Check language packs."));
      return;
    case "translation": {
      const result = JSON.parse(payload);
      translating = "";
      if (!id(result.id)) return;
      s.translations[result.id] = { title: result.title, summary: result.summary, lang: Number(result.lang) };
      if (view.selected === result.id) s.readLang = result.lang;
      write();
      render("all");
      return;
    }
  }
  if ($("#modal").open) return;
  if (type === "event") {
    jump();
    move(payload);
  }
  if (type === "openSocial") {
    jump("sources");
    view.tab = "social";
    render();
  }
  if (type === "settings") modal("preferences");
  if (type === "add") modal("add");
  if (type === "brief") act("page", "report");
  if (type === "search") $("#query").select();
};
if (native) post("ready");
else {
  let library = "{}";
  try {
    library = localStorage.getItem("ai-product-radar-v1") || localStorage.getItem("relaywatch-v1") || "{}";
  } catch {}
  restoreState(library, currentLocale());
  render();
}
