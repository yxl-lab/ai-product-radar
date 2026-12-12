// Native code owns credentials and URLs. Only subscription metadata enters the library.
const socialTypes = () => ({
  wechat: ui("微信公众号", "WeChat"),
  x: "X API",
  xfeed: "X RSS",
});
const socialFeeds = () => feeds.filter((f) => f.id.startsWith("social-"));
function socialAccount(f) {
  const user = f.handle ? "@" + f.handle : "";
  return escape(!user || !f.label || user.toLowerCase() === f.label.toLowerCase() ? f.label || user : f.label + " " + user);
}
const suggestedHandles = [
  ["codex", "OpenAIDevs"],
  ["bot", "grok"],
  ["qo", "qoder_ai_ide"],
  ["trae", "Trae_ai"],
];

function xSuggestions() {
  return `<h2 class="listtitle">${ui("X 账号推荐 · X API", "Suggested accounts · X API")}</h2>
    ${suggestedHandles.map(([p, handle], i) => {
      const found = socialFeeds().find((f) => f.kind === "x" && f.product === p &&
        f.handle?.replace(/^@/, "").toLowerCase() === handle.toLowerCase());
      return `<div class="sourceLine">${logo(p)}<div class="fill"><b>${name(p)}</b></div>
        ${url("https://x.com/" + handle, "@" + handle)}
        ${found
          ? btn("tab:social", "check", ui("管理订阅", "Manage"), "tinted")
          : btn("socialSuggest:" + i, "plus", ui("订阅", "Subscribe"))}</div>`;
    }).join("")}`;
}
function subscriptionRow(f) {
  const h = s.health[f.id],
    paused = s.paused.includes(f.id),
    muted = s.muted.includes(f.product),
    off = paused || muted,
    missing = f.kind === "x" && !xConnected,
    check = muted ? ui("未关注产品", "Product not followed")
      : paused ? ui("已暂停", "Paused")
      : missing ? ui("请设置 X 令牌", "Set up an X token")
      : h?.error ? escape(socialError(h.error))
      : h?.lastSuccess ? ui(`上次匹配 ${h.size} 条`, `${h.size} matched`)
      : ui("等待检查", "Pending"),
    count = s.cache.filter((e) => comesFrom(e, f.id)).length;
  return `<div class="sourceLine social-row">${logo(f.product)}
    <div class="fill">
      <div class="social-name"><b>${socialAccount(f)}</b><span class="pill ${f.kind === "wechat" ? "" : "t"}">${socialTypes()[f.kind]}</span>
        ${f.match ? `<span class="meta">${ui("仅限提及", "Mentions only")}</span>` : ""}</div>
      <small>${name(f.product)} · <span class="${!off && (missing || h?.error) ? "warning" : ""}">${check}</span>
        ${h?.lastSuccess ? " · " + ui("上次成功 ", "Last success ") + stamp(h.lastSuccess) : ""}</small>
    </div>
    <div class="row">
      ${!muted ? btn("socialRead:" + f.id, "inbox", ui(count + " 条", count + (count === 1 ? " item" : " items")), "plain") : ""}
      ${!off && !missing && !busy ? iconBtn("socialRefresh:" + f.id, "refresh-cw", ui("仅检查此订阅", "Check this subscription")) : ""}
      ${muted
        ? btn("follow:" + f.product, "plus", ui("关注产品", "Follow"))
        : btn("pause:" + f.id, null, paused ? ui("启用", "Resume") : ui("暂停", "Pause"), paused ? "tinted" : "")}
      ${iconBtn("socialRemove:" + f.id, "trash-2", ui("移除订阅", "Remove subscription"))}
    </div></div>`;
}
const hasPreset = (preset, product) =>
  !!preset && feeds.some((f) => f.preset === preset && f.product === product);
function presetList(kind) {
  const presets = availablePresets(kind);
  if (!presets.length) return "";
  return `<div class="social-presets">
    <p class="meta">${kind === "wechat" ? "Wechat2RSS" : "XGo"} · ${ui("公开预设，无需令牌", "Public feeds, no token required")}</p>
    ${presets.map(({ id, label, product }, i) => {
      const following = hasPreset(id, product);
      const hint = following
        ? ui("已订阅。点击可为其他产品添加此来源。", "Subscribed. Click to add this feed for another product.")
        : ui("配置订阅", "Set up subscription");
      return `<button data-act="socialQuick:${kind}.${i}" class="${following ? "following" : ""}"
        title="${hint}">
        ${logo(product)}<b>${escape(label)}</b><small>${name(product)}</small>${sym(following ? "check" : "plus")}
      </button>`;
    }).join("")}</div>`;
}
function socialPage() {
  const accounts = socialFeeds(),
    active = accounts.filter((f) => !s.paused.includes(f.id) && !s.muted.includes(f.product)),
    schedule = s.interval ? ui(`每 ${s.interval / 60} 小时`, `Every ${s.interval / 60}h`) : ui("仅手动", "Manual only"),
    tokenLabel = xConnected ? ui("管理 X 令牌", "Manage token") : ui("设置 X 令牌", "Set up token");
  return `<div class="spread social-tools">
    <h2>${ui("我的订阅", "Subscriptions")} <span class="pill">${accounts.length}</span></h2>
    <div class="row">${btn("preferences", "clock-3", schedule, "plain")}
    ${active.length ? `<button class="btn ${busy ? "busy" : ""}" data-act="socialRefresh" ${busy ? "disabled" : ""}>
      ${sym("refresh-cw")}${busy ? ui("正在检查…", "Checking…") : ui("同步社交订阅", "Sync social feeds")}</button>` : ""}</div></div>
    <p class="meta">${s.interval
      ? ui("新动态会进入对应产品的收件箱。关闭窗口后，应用仍会在菜单栏按设置检查。", "Updates appear in the inbox under each product. Scheduled checks continue in the menu bar when you close the window.")
      : ui("自动检查已关闭。你可以手动同步订阅，也可以点击「仅手动」设置检查频率。", "Automatic checks are off. Sync manually or click Manual only to set a schedule.")}</p>
    <div class="social-accounts">${accounts.map(subscriptionRow).join("")}</div>
    <div class="social-cards">
      <section>
        <h3>${sym("messages-square")}${ui("微信公众号", "WeChat official accounts")}</h3>
        <p>${ui("选择预设公众号，或粘贴你有权使用的 RSS 或 Atom 订阅地址。第三方订阅可能有延迟。", "Pick a preset or add an RSS or Atom feed you have permission to use. Third-party feeds may lag.")}</p>
        <div>${btn("socialAdd:wechat", "plus", ui("订阅公众号", "Add WeChat feed"))}</div>
        ${presetList("wechat")}
      </section>
      <section>
        <h3><strong aria-hidden="true">X</strong>${ui("X 账号", "X accounts")}</h3>
        <p>${ui("使用 RSS 订阅公开帖文，也可以用自己的令牌接入 X API。调用 X API 可能产生费用。", "Follow public posts via RSS or connect your own X API token. X API calls may incur charges.")}</p>
        <div>${btn("socialAdd:xfeed", "plus", ui("订阅 X RSS", "Add X RSS"))}${btn("socialAdd:x", null, "X API")}
        ${btn("socialToken", xConnected ? "check" : null, tokenLabel, "plain")}</div>
        ${presetList("xfeed")}
      </section>
    </div>`;
}

function socialDialog(title, body) {
  const m = $("#modal");
  m.innerHTML = `<div class="row spread"><h3 id="socialTitle">${title}</h3>${iconBtn("close", "x", ui("关闭", "Close"))}</div>${body}`;
  m.setAttribute("aria-labelledby", "socialTitle");
  const heading = $("#socialTitle");
  m.showModal();
  m.addEventListener("close", () => {
    if (m.querySelector("#socialTitle") !== heading) return;
    m.removeAttribute("aria-labelledby");
    // Clear potentially secret feed URLs as soon as the form closes.
    m.replaceChildren();
  }, { once: true });
}
function tokenControl() {
  return `<span>${xConnected ? ui("已保存 X 令牌", "X token saved") : ui("需要 X API Bearer Token", "X API Bearer Token required")}</span>
    <button type="button" class="btn" data-act="socialToken">${xConnected ? ui("管理令牌", "Manage token") : ui("设置令牌", "Set up token")}</button>`;
}
function addSubscription(kind, suggestion) {
  view.dialog = "social";
  const product = suggestion?.[0] || view.product || "codex";
  socialDialog(ui("添加订阅", "Add subscription"), `
    <form id="socialForm" autocomplete="off" novalidate>
      <div class="segment">${Object.entries(socialTypes()).map(([k, label]) =>
        `<button type="button" data-act="socialKind:${k}">${label}</button>`).join("")}</div>
      <div id="socialPresets"></div>
      <div class="social-fields">
        <label>${ui("关联产品", "Product")}
          <select name="product">${Object.keys(products).map((p) =>
            `<option value="${p}" ${product === p ? "selected" : ""}>${name(p)}</option>`).join("")}</select></label>
        <label><span id="labelTitle"></span><input name="label" maxlength="50" spellcheck="false"></label>
      </div>
      <div id="socialFeed">
        <label>${ui("RSS / Atom 订阅地址", "RSS / Atom feed URL")}
          <input name="url" type="url" maxlength="4096" placeholder="https://" autocapitalize="off" spellcheck="false"></label>
        <p id="feedHelp" class="meta"></p>
      </div>
      <div id="socialX">
        <label>${ui("X 用户名", "X username")}
          <input name="handle" value="${suggestion ? "@" + suggestion[1] : ""}" placeholder="@OpenAIDevs" autocapitalize="off" spellcheck="false"></label>
        <div class="spread" id="tokenControl">${tokenControl()}</div>
        <p class="meta">${ui("X 可能按 API 使用量收费。添加后将立即检查，并按偏好设置中的频率同步。", "X may charge for API usage. The first check runs when you subscribe. Subsequent checks follow your refresh schedule.")}</p>
      </div>
      <div><label class="social-match"><input type="checkbox" name="match">${ui("只收录提到此产品的动态", "Match product mentions only")}</label>
        <p class="meta" id="matchHelp"></p></div>
      <p id="socialMessage" class="warning" role="alert"></p>
      <div class="end"><button type="button" class="btn" data-act="close">${ui("取消", "Cancel")}</button>
        <button type="submit" class="btn primary">${ui("添加并检查", "Add and check")}</button></div>
    </form>`);
  const form = $("#socialForm");
  form.addEventListener("input", () => {
    $("#socialMessage").textContent = "";
    updateMatchHelp();
  });
  form.addEventListener("submit", submitSocial);
  form.elements.url.addEventListener("input", () => {
    for (const el of form.querySelectorAll("#socialPresets button")) el.setAttribute("aria-pressed", "false");
  });
  chooseKind(kind);
}

function availablePresets(kind) {
  return kind === "wechat" ? wechatPresets : kind === "xfeed" ? xPresets : [];
}
function chooseKind(kind) {
  const form = $("#socialForm"), x = kind === "x", presets = availablePresets(kind);
  if (form.dataset.kind === kind) return;
  form.dataset.kind = kind;
  for (const el of form.querySelectorAll(".segment button"))
    el.setAttribute("aria-pressed", el.dataset.act === "socialKind:" + kind);
  $("#socialMessage").textContent = "";
  $("#socialPresets").hidden = !presets.length;
  $("#socialPresets").innerHTML = presets.length ? `
    <p class="meta">${ui("第三方预设", "Presets from")} · ${kind === "wechat" ? "Wechat2RSS" : "XGo"}</p>
    <div>${presets.map((item, i) => `<button class="btn" type="button" data-act="socialPreset:${i}" aria-pressed="false">${escape(item.label)}</button>`).join("")}</div>` : "";
  $("#socialFeed").hidden = x;
  $("#socialX").hidden = !x;
  $("#labelTitle").textContent = x ? ui("显示名称（选填）", "Label (optional)") : ui("显示名称", "Label");
  const domain = kind === "wechat" ? "mp.weixin.qq.com" : "x.com / twitter.com";
  $("#feedHelp").textContent = ui(
    `请提供原文链接指向 ${domain} 的订阅源。支持 HTTPS 或本机回环 HTTP，自定义地址保存在钥匙串。`,
    `Posts must link to ${domain}. Use HTTPS or local loopback HTTP. Custom URLs go in Keychain.`,
  );
  form.elements.label.placeholder = x ? ui("默认使用 @用户名", "Defaults to @username") : ui("将出现在简报中", "Shown in briefs");
  form.elements.url.value = "";
  form.elements.label.value = "";
  form.elements.match.checked = false;
  updateMatchHelp();
  (x ? form.elements.handle : form.elements.label).focus();
}
function selectPreset(i) {
  const form = $("#socialForm"),
    item = availablePresets(form.dataset.kind)[i];
  for (const el of form.querySelectorAll("#socialPresets button"))
    el.setAttribute("aria-pressed", el.dataset.act === "socialPreset:" + i);
  form.elements.label.value = item.label;
  form.elements.url.value = item.url;
  if (item.product && Object.hasOwn(products, item.product)) form.elements.product.value = item.product;
  form.elements.match.checked = true;
  $("#socialMessage").textContent = "";
  updateMatchHelp();
}
function updateMatchHelp() {
  const form = $("#socialForm"), p = form.elements.product.value;
  const preset = availablePresets(form.dataset.kind).find((item) => item.url === form.elements.url.value.trim());
  if (hasPreset(preset?.id, p)) {
    $("#socialMessage").textContent = ui(
      `${name(p)} 已订阅此来源。请选择其他产品，或移除原订阅后重新添加。`,
      `${name(p)} already follows this source. Choose another product or remove the existing subscription first.`,
    );
  }
  $("#matchHelp").textContent = (form.elements.match.checked
    ? ui("仅检查标题和摘要，可能匹配到 0 条。", "Titles and excerpts may yield no matches.")
    : ui(`所有动态都会归入 ${name(p)}。`, `All posts will be filed under ${name(p)}.`)) +
    (s.muted.includes(p) ? ui(" 添加时将同时关注此产品。", " Adding this feed also follows the product.") : "");
}

function socialNotice(message) {
  const field = $("#socialMessage");
  if (field && $("#modal").open) field.textContent = message;
  else notify(message);
}
function socialRequest(action, fields = {}) {
  if (!native) return socialNotice(ui("请在 Mac 客户端中管理订阅。", "Manage subscriptions in the Mac app."));
  const form = $("#socialForm");
  if (form) $("#socialMessage").textContent = "";
  if (action === "socialAdd" || action === "socialRemove")
    $("#modal .primary").disabled = true;
  post(action, fields);
}
function submitSocial(event) {
  event.preventDefault();
  const form = event.target,
    kind = form.dataset.kind,
    product = form.elements.product.value,
    label = form.elements.label.value.trim(),
    match = form.elements.match.checked,
    fields = { kind, product, label, match };
  if (form.querySelector(".primary").disabled) return;
  if (kind === "x") {
    const handle = form.elements.handle.value.trim().replace(/^@/, "");
    if (!/^[A-Za-z0-9_]{1,15}$/.test(handle))
      return socialNotice(ui("请输入有效的 X 用户名，例如 @OpenAIDevs。", "Enter an X username such as @OpenAIDevs."));
    if (!xConnected) return socialNotice(ui("请先设置 X 令牌。", "Set up an X token first."));
    fields.handle = handle;
  } else {
    const raw = form.elements.url.value.trim();
    if (!label) return socialNotice(ui("请填写订阅的显示名称。", "Enter a label for this subscription."));
    try {
      const u = new URL(raw),
        local = ["localhost", "127.0.0.1", "[::1]"].includes(u.hostname) && u.protocol === "http:";
      if (!(local || u.protocol === "https:") || u.username || u.password || !u.hostname || raw.length > 4096)
        throw new TypeError();
      if (/^(mp\.weixin\.qq\.com|(www\.)?(x|twitter)\.com)$/.test(u.hostname))
        return socialNotice(ui("这里需要 RSS 或 Atom 订阅地址，单篇原文请用「录入链接」。", "Paste an RSS or Atom feed URL. For a single post, use Add link."));
    } catch {
      return socialNotice(ui("请输入 HTTPS 或本机回环 HTTP 订阅地址。", "Enter an HTTPS feed URL or use HTTP on a loopback host."));
    }
    fields.url = raw;
  }
  socialRequest("socialAdd", fields);
}
function socialAction(action, value) {
  const f = socialFeeds().find((f) => f.id === value);
  switch (action) {
    case "socialAdd":
      return addSubscription(value);
    case "socialQuick": {
      const [kind, i] = value.split(".");
      addSubscription(kind);
      return selectPreset(i);
    }
    case "socialKind":
      return chooseKind(value);
    case "socialPreset":
      return selectPreset(value);
    case "socialSuggest":
      return addSubscription("x", suggestedHandles[value]);
    case "socialRead":
      if (!f) return;
      jump();
      view.sourceID = f.id;
      view.day = "all";
      return render();
    case "socialRemove":
      if (!f) return;
      view.dialog = "socialRemove";
      return socialDialog(ui("移除订阅？", "Remove subscription?"), `
        <p class="hint">${ui(`停止检查「${socialAccount(f)}」并移除订阅配置。保留已收录动态和私人备注。`,
          `Stop checking “${socialAccount(f)}” and remove the subscription. Existing posts and private notes will remain.`)}</p>
        <p id="socialMessage" class="warning" role="alert"></p>
        <div class="end">${btn("close", null, ui("取消", "Cancel"))}
          ${btn("socialConfirm:" + f.id, null, ui("移除订阅", "Remove subscription"), "primary")}</div>`);
    case "socialConfirm":
      if (f) socialRequest("socialRemove", { id: f.id });
      return;
    case "socialToken":
      return socialRequest("socialToken");
    case "socialRefresh":
      if (!busy) socialRequest("socialRefresh", { id: value || "" });
      return;
  }
}
function socialReply(action, errorCode) {
  const submit = $("#modal .primary");
  if (submit && ["social", "socialRemove"].includes(view.dialog)) submit.disabled = false;
  if (errorCode) {
    if (errorCode !== "cancelled") socialNotice(socialError(errorCode));
    return;
  }
  if (action === "add" || action === "remove") {
    if (view.dialog === (action === "add" ? "social" : "socialRemove")) closeDialog();
    if (action === "add") jump("sources");
    notify(action === "add" ? ui("已添加订阅", "Subscription added") : ui("已移除订阅", "Subscription removed"));
  }
  if (action === "token" && $("#tokenControl")) $("#tokenControl").innerHTML = tokenControl();
  render(action === "add" ? "none" : "all");
}
