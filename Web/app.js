function render(keep = "none", skipHeader = false) {
  const sc = {};
  for (const q of ["#stream", "#reader", "aside nav", ".full"]) {
    sc[q] = $(q)?.scrollTop || 0;
  }
  if (!skipHeader) header();
  sidebar();
  const main = $("main");
  main.classList.toggle("reading", view.mobileDetail);
  main.innerHTML =
    view.page === "examples"
      ? examplePage()
      : view.page === "sources"
        ? sources()
        : view.page === "report"
          ? report()
          : listing() + article();
  for (const q in sc)
    if ($(q) && (keep === "all" || q === "aside nav" || (keep === "list" && q === "#stream")))
      $(q).scrollTop = sc[q];
  // Keep unfinished forms intact while refresh and menu-bar events update the inbox.
  if (view.dialog && !["add", "social", "socialRemove"].includes(view.dialog)) modal(view.dialog);
  status();
}
function jump(page = "feed") {
  Object.assign(view, {
    page,
    area: "",
    product: "",
    filter: "",
    byline: "",
    sourceID: "",
    day: page === "saved" ? "all" : "7",
    limit: 75,
    q: "",
    unread: false,
    mobileDetail: false,
    tab: "social",
    selected: "",
  });
  $("#window").classList.remove("navopen");
}
function move(k) {
  view.selected = k;
  view.mobileDetail = true;
  render("list");
  $("#stream .current")?.scrollIntoView({ block: "nearest", inline: "nearest" });
}
function act(a, val) {
  if (a.startsWith("social")) return socialAction(a, val);
  switch (a) {
    case "clearSource":
      view.sourceID = "";
      view.selected = "";
      break;
    case "products":
      jump("sources");
      view.tab = "products";
      break;
    case "refresh":
      requestRefresh();
      return;
    case "more":
      view.limit += 75;
      render("all");
      return;
    case "coverage":
      jump("sources");
      view.tab = "feeds";
      break;
    case "add":
    case "delete":
    case "resetWeek":
      modal(a);
      return;
    case "suggest":
      suggest();
      break;
    case "remove": {
      const k = view.selected;
      if (!id(k)?.manual) return;
      s.cache = s.cache.filter((e) => e.id !== k);
      for (const prop of ["week", "saved", "asRead"]) s[prop] = s[prop].filter((v) => v !== k);
      delete s.translations[k];
      delete s.notes[k];
      closeDialog();
      break;
    }
    case "emptyWeek":
      s.week = [];
      closeDialog();
      break;
    case "readAll":
      s.asRead = [...new Set([...s.asRead, ...rows().list.map((e) => e.id)])];
      closeDialog();
      break;
    case "pause":
      updateList("paused", val);
      render("all");
      return;
    case "trackAuthor":
      updateList("authors", bylineKey(id(val)));
      render("all");
      return;
    case "untrack":
      updateList("authors", s.authors[+val]);
      render("all");
      return;
    case "byline": {
      const by = s.authors[+val];
      jump();
      view.day = "all";
      view.byline = by;
      view.q = by.slice(by.indexOf("|") + 1);
      break;
    }
    case "author": {
      let by = id(val)?.author;
      if (!by) return;
      jump();
      view.day = "all";
      view.q = by;
      view.byline = bylineKey(id(val));
      break;
    }
    case "translate": {
      if (translating) return;
      const e = id(val),
        lang = 1 - originalLanguage(e);
      if (s.translations[val]?.lang === lang) {
        s.readLang = String(lang);
        render("all");
        return;
      }
      translating = val;
      post("translate", { id: e.id, title: e.title, summary: e.summary, lang });
      render("all");
      return;
    }
    case "menu":
      $("#window").classList.toggle(matchMedia("(max-width:1050px)").matches ? "navopen" : "collapse");
      return;
    case "page":
      jump(val);
      break;
    case "product":
    case "area":
      jump();
      view[a] = val;
      if (a === "product") view.day = "all";
      break;
    case "tab":
      view.tab = val;
      break;
    case "lang":
      s.lang = +val;
      render("all");
      return;
    case "filter":
      view.filter = val;
      view.selected = "";
      break;
    case "sort":
      s.sort = val;
      view.selected = "";
      break;
    case "unread":
      view.unread = !!+val;
      break;
    case "filterbox":
    case "preferences":
      modal(a);
      return;
    case "close":
      closeDialog();
      return;
    case "event":
      move(val);
      return;
    case "prev":
    case "next": {
      let data = rows().list,
        i = data.findIndex((e) => e.id === view.selected);
      if (data.length) move(data[(i + (a === "next" ? 1 : -1) + data.length) % data.length].id);
      return;
    }
    case "open":
      jump();
      view.day = "all";
      if (s.muted.includes(id(val).product)) {
        jump("sources");
        notify(ui("先关注该产品即可查看", "Follow the product to view this item"));
        break;
      }
      move(val);
      return;
    case "save":
      updateList("saved", val);
      notify(s.saved.includes(val) ? ui("已收藏", "Saved") : ui("已取消收藏", "Removed from saved"));
      render("all");
      return;
    case "read":
      updateList("asRead", val);
      notify(
        s.asRead.includes(val) ? ui("已标为已读", "Marked as read") : ui("已标为未读", "Marked as unread"),
      );
      render(view.unread ? "list" : "all");
      return;
    case "week":
      updateList("week", val);
      notify(
        s.week.includes(val)
          ? ui("已加入每周简报", "Added to weekly brief")
          : ui("已从简报移除", "Removed from brief"),
      );
      render("all");
      return;
    case "follow":
      updateList("muted", val);
      render("all");
      return;
    case "person":
      updateList("people", +val);
      render("all");
      return;
    case "download":
      download();
      return;
    case "clear":
      view.q = "";
      view.byline = "";
      view.day = view.page === "feed" && !view.product ? "7" : "all";
      render();
      $("#query").focus();
      return;
    case "back":
      view.mobileDetail = false;
      render("all");
      return;
    default:
      return;
  }
  render();
}
document.addEventListener("click", (e) => {
  const link = e.target.closest("a");
  if (link && native) {
    e.preventDefault();
    const url = safeURL(link.href);
    if (url) post("open", { url });
    return;
  }
  const el = e.target.closest("[data-act]");
  if ($("#window").classList.contains("navopen") && e.target.closest("main")) {
    $("#window").classList.remove("navopen");
    return;
  }
  if (el) {
    e.preventDefault();
    act(...el.dataset.act.split(":"));
    write();
  }
});
document.addEventListener("input", (e) => {
  if (e.target.id === "query") {
    if (!["feed", "saved"].includes(view.page)) jump();
    view.mobileDetail = false;
    view.byline = "";
    view.q = e.target.value;
    view.day = view.q ? "all" : view.page === "saved" ? "all" : "7";
    view.selected = "";
    const adorn = $("#find kbd") || $("#find button");
    if (adorn) adorn.outerHTML = view.q ? iconBtn("clear", "x", ui("清空", "Clear")) : "<kbd>⌘ K</kbd>";
    render("none", true);
  }
  if (e.target.id === "notes") {
    if (e.target.value) s.notes[view.selected] = e.target.value;
    else delete s.notes[view.selected];
    write();
  }
});
document.addEventListener("change", (e) => {
  const k = e.target.dataset.select;
  if (!k || e.target.closest("#addForm")) return;
  if (k === "day") {
    view.day = e.target.value;
    view.selected = "";
    render();
  } else {
    s[k] = k === "interval" ? Number(e.target.value) : e.target.value;
    render("all");
    write();
  }
});
document.addEventListener("keydown", (e) => {
  if ($("#modal").open) return;
  if (e.key === "Escape") {
    $("#window").classList.remove("navopen");
    if (e.target.id === "query") {
      view.q = "";
      view.byline = "";
      render();
    } else if (view.mobileDetail) act("back");
    return;
  }
  if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === "k") {
    e.preventDefault();
    $("#query").focus();
    $("#query").select();
    return;
  }
  if (e.target.matches("input,textarea,select,button,a") || !$("#list")) return;
  if (["ArrowUp", "ArrowDown"].includes(e.key)) {
    e.preventDefault();
    act(e.key === "ArrowUp" ? "prev" : "next");
  }
});
