// Admin page: service health, spots ready to push, spots waiting for review.
// Uses el() and api() from /js/util.js. All text goes in through textContent.

const $ = id => document.getElementById(id);
const messageEl = $("message");
const BADGE = { ok: "OK", fail: "Failing", off: "Not on AWS" };
let staged = [];
let busy = false;

function say(text, isError = false) {
  messageEl.textContent = text;
  messageEl.className = isError ? "error" : "";
}

const plural = (n, word) => `${n} ${word}${n === 1 ? "" : "s"}`;

// Disables every button while a request runs, so nothing is sent twice
async function run(fn) {
  if (busy) return;
  busy = true;
  document.querySelectorAll("button").forEach(b => { b.disabled = true; });
  try {
    await fn();
  } catch (err) {
    say(err.message, true);
  } finally {
    busy = false;
    document.querySelectorAll("button").forEach(b => { b.disabled = false; });
    updateQueueButtons();
  }
}

// ---------- Health ----------
async function loadHealth() {
  $("health-time").textContent = "Checking…";
  const list = $("health-list");
  try {
    const { checkedAt, checks } = await api("GET", "/api/admin/health");
    list.replaceChildren(...checks.map(c => {
      const li = el("li");
      li.append(el("span", `badge ${c.status}`, BADGE[c.status] || c.status), el("span", "name", c.name),
        el("span", "detail", c.detail));
      return li;
    }));
    $("health-time").textContent = `Checked at ${new Date(checkedAt).toLocaleTimeString()}. ` +
      "The ECS answer may be up to 30 s old.";
  } catch (err) {
    list.replaceChildren();
    $("health-time").textContent = `Could not check: ${err.message}`;
  }
}

// ---------- Queue ----------
function spotRow(s, buttons) {
  const li = el("li", "spot");
  const info = el("div", "info");
  info.append(el("div", "name", s.name));
  info.append(el("div", "meta", [s.cuisine, s.priceLevel, s.signatureDish && `Dish: ${s.signatureDish}`]
    .filter(Boolean).join(" · ")));
  const where = [s.address, s.neighbourhood].filter(Boolean).join(", ");
  if (where) info.append(el("div", "meta", where));
  const added = el("div", "meta", `Added ${new Date(s.createdAt).toLocaleString()} · `);
  const link = el("a", "", "Open on map");
  link.href = `/?pin=${Number(s.lat).toFixed(5)},${Number(s.lng).toFixed(5)}`;
  link.target = "_blank";
  link.rel = "noopener";
  added.append(link);
  info.append(added);
  if (s.samePlaceAs) info.append(el("div", "warn", `Same place as the team pick "${s.samePlaceAs}"`));

  const actions = el("div", "actions");
  for (const [label, className, handler] of buttons) {
    const b = el("button", className, label);
    b.type = "button";
    b.addEventListener("click", () => run(() => andReload(handler)(s)));
    actions.append(b);
  }
  li.append(info, actions);
  return li;
}

function fillList(listId, spots, emptyText, buttons) {
  const list = $(listId);
  if (!spots.length) list.replaceChildren(el("li", "empty", emptyText));
  else list.replaceChildren(...spots.map(s => spotRow(s, buttons)));
}

function updateQueueButtons() {
  $("clear-btn").disabled = busy || !staged.length;
  $("upload-btn").disabled = busy || !staged.length;
}

async function loadQueue() {
  const q = await api("GET", "/api/admin/queue");
  staged = q.staged;
  $("staged-title").textContent = `Ready to push (${q.staged.length})`;
  $("waiting-title").textContent = `Waiting for review (${q.waiting.length})`;
  fillList("staged-list", q.staged, "Nothing accepted yet.", [
    ["Move back", "", async s => {
      await api("POST", `/api/admin/spots/${encodeURIComponent(s.id)}/unstage`);
      say(`${s.name} moved back to review.`);
    }]
  ]);
  fillList("waiting-list", q.waiting, "No shared spots are waiting.", [
    ["Accept", "primary", async s => {
      await api("POST", `/api/admin/spots/${encodeURIComponent(s.id)}/accept`);
      say(`${s.name} is ready to push.`);
    }],
    ["Reject", "danger", async s => {
      if (!confirm(`Reject "${s.name}"? Its owner keeps it as a private spot.`)) return;
      await api("DELETE", `/api/admin/spots/${encodeURIComponent(s.id)}`);
      say(`${s.name} rejected.`);
    }]
  ]);
  updateQueueButtons();
}

// Every action reloads the queue afterwards, even when it failed, so the page shows the truth
const andReload = handler => async s => {
  try { await handler(s); } finally { await loadQueue(); }
};

$("upload-btn").addEventListener("click", () => run(andReload(async () => {
  if (!confirm(`Publish ${plural(staged.length, "spot")}? Every user will see them.`)) return;
  const { count } = await api("POST", "/api/admin/upload");
  say(`${plural(count, "spot")} published.`);
})));

$("clear-btn").addEventListener("click", () => run(andReload(async () => {
  if (!confirm(`Move ${plural(staged.length, "spot")} back to review?`)) return;
  const { count } = await api("POST", "/api/admin/clear");
  say(`${plural(count, "spot")} moved back to review.`);
})));

$("refresh-btn").addEventListener("click", () => run(loadHealth));

run(async () => {
  await Promise.all([loadHealth(), loadQueue()]);
});
