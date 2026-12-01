// What the results area shows when a pin is set and no listed spot is within the radius.

const SUGGEST_MAX = 3;

// Decides what to show. Pure, so server/test/empty-radius.test.js can run it in Node.
//   entries: spots from every loaded layer, ticked or not: { layer, item, dist: { walkM } }
//   layers:  GROUPS, as { name: { on, status } }
//   matches: does a spot pass the current filters?
//   limit:   the radius as a walking distance in metres
// state: "loading" | "failed" (no ticked layer loaded) | "hidden" (a fix reveals spots in range) |
//        "outside" (suggest the closest spots) | "none" (nothing matches at any distance)
function emptyRadiusPlan(entries, layers, matches, limit) {
  const names = Object.keys(layers);
  const ticked = names.filter(n => layers[n].on);
  const failed = ticked.filter(n => layers[n].status === "error");
  const plan = (state, fixes = [], suggestions = []) => ({ state, failed, fixes, suggestions });

  if (ticked.some(n => layers[n].status === "loading")) return plan("loading");
  if (failed.length && failed.length === ticked.length) return plan("failed");

  const shown = entries.filter(e => layers[e.layer].on && matches(e.item));

  // Every fix returned reveals at least one spot that passes `wanted`
  const fixesFor = wanted => {
    const found = entries.filter(wanted);
    const fixes = [];
    const unfiltered = found.filter(e => layers[e.layer].on).length;
    if (unfiltered) fixes.push({ clear: true, layers: [], count: unfiltered });
    for (const n of names.filter(n => !layers[n].on)) {
      const count = found.filter(e => e.layer === n && matches(e.item)).length;
      if (count) fixes.push({ clear: false, layers: [n], count });
    }
    // Neither alone helps: clear the filters and tick the layers together
    if (!fixes.length && found.length) {
      fixes.push({ clear: true, layers: [...new Set(found.map(e => e.layer))], count: found.length });
    }
    return fixes;
  };

  const near = fixesFor(e => e.dist.walkM <= limit);
  if (near.length) return plan("hidden", near);
  if (shown.length) {
    return plan("outside", [], shown.sort((a, b) => a.dist.walkM - b.dist.walkM).slice(0, SUGGEST_MAX));
  }
  return plan("none", fixesFor(() => true));
}

// Text and style of the count button. state is the plan's state, or "" when spots are in range.
function countSummary(state, count, filtered, label) {
  const noun = `${filtered ? "matching " : ""}spot${count === 1 ? "" : "s"}`;
  if (!state) return { tone: "found", title: `${count} ${noun} within a ${label}` };
  if (state === "loading") return { tone: "loading", title: "Loading spots…" };
  if (state === "failed") return { tone: "failed", title: "Couldn't load spots. See details" };
  return { tone: "none", title: `No ${noun} within a ${label}. See options` };
}

// ---------- The results area for that plan ----------
const LAYER_TEXT = {
  creator: { name: "the team picks",      show: "Show team picks",          load: () => loadLocations() },
  mine:    { name: "your spots",          show: "Show my spots",            load: () => loadMySpots() },
  others:  { name: "other users' spots",  show: "Show other users' spots",  load: () => loadOtherSpots() }
};

function actionButton(text, handler) {
  const btn = el("button", "mark-btn", text);
  btn.type = "button";
  btn.addEventListener("click", handler);
  return btn;
}

function messageItem(text, buttons = []) {
  const li = el("li", "result-empty");
  li.appendChild(el("p", null, text));
  if (buttons.length) {
    const actions = el("div", "result-actions");
    actions.append(...buttons);
    li.appendChild(actions);
  }
  return li;
}

function fixButton(fix, inRange) {
  let text = !fix.clear ? LAYER_TEXT[fix.layers[0]].show
    : fix.layers.length ? "Clear filters and show all spots" : "Clear filters";
  if (inRange) text += `: ${fix.count} in range`;
  return actionButton(text, () => {
    if (fix.clear) clearFilters();
    fix.layers.forEach(n => setLayer(n, true));
  });
}

// radiusText is the "No spots within …" sentence; widen is a radius option value, or undefined
function renderEmptyRadius(plan, radiusText, filtered, widen) {
  renderResults([], true, ""); // clears the list and disables "Surprise me"
  const add = (...items) => resultsEl.append(...items);

  if (plan.state === "loading") return add(messageItem("Loading spots…"));

  if (plan.failed.length) {
    const what = plan.failed.map(n => LAYER_TEXT[n].name).join(" or ");
    add(messageItem(`Couldn't load ${what}.`, [actionButton("Retry", () => {
      plan.failed.forEach(n => LAYER_TEXT[n].load());
      refreshRadius(); // show "Loading spots…" while the retry runs
    })]));
  }
  if (plan.state === "failed") return;

  if (plan.state === "hidden") {
    add(messageItem(`${radiusText} Some spots in range are hidden.`, plan.fixes.map(f => fixButton(f, true))));
  } else if (plan.state === "outside") {
    const buttons = widen === undefined ? [] : [actionButton(`Widen to ${radiusLabel(radiusMode, widen)}`, () => {
      radiusSelect.value = String(widen);
      refreshRadius();
    })];
    add(messageItem(`${radiusText} Closest outside your radius:`, buttons));
    add(...plan.suggestions.map(e => resultCard(e, true, 0, true)));
  } else {
    const why = !Object.values(GROUPS).some(g => g.on) ? "Nothing is ticked under “Show on map”."
      : filtered ? "No spots match these filters."
      : "There are no spots to show yet.";
    add(messageItem(why, plan.fixes.map(f => fixButton(f, false))));
  }
}

if (typeof module !== "undefined") module.exports = { emptyRadiusPlan, countSummary };
