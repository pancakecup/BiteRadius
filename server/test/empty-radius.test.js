const test = require("node:test");
const assert = require("node:assert/strict");
const { emptyRadiusPlan, countSummary } = require("../../site/js/empty-radius.js");

const layers = (over = {}) => ({
  creator: { on: true, status: "ok" },
  mine: { on: true, status: "ok" },
  others: { on: false, status: "ok" },
  ...over
});
const spot = (layer, walkM, match = true) => ({ layer, item: { match }, dist: { walkM } });
const plan = (entries, l = layers()) => emptyRadiusPlan(entries, l, s => s.match, 500);

test("loading makes no claim", () => {
  assert.equal(plan([], layers({ mine: { on: true, status: "loading" } })).state, "loading");
});

test("failed only when no ticked layer loaded; partial failure is reported", () => {
  const error = { on: true, status: "error" };
  assert.equal(plan([], layers({ creator: error, mine: error })).state, "failed");
  const partial = plan([spot("creator", 900)], layers({ mine: error }));
  assert.equal(partial.state, "outside");
  assert.deepEqual(partial.failed, ["mine"]);
});

test("hidden spots in range offer only fixes that reveal something", () => {
  const p = plan([spot("creator", 100, false), spot("others", 200), spot("creator", 900)]);
  assert.equal(p.state, "hidden");
  assert.deepEqual(p.fixes, [
    { clear: true, layers: [], count: 1 },
    { clear: false, layers: ["others"], count: 1 }
  ]);
});

test("one combined fix when filters and a layer must both change", () => {
  const p = plan([spot("others", 100, false)]);
  assert.deepEqual(p.fixes, [{ clear: true, layers: ["others"], count: 1 }]);
});

test("suggests the three closest matching spots from ticked layers", () => {
  const p = plan([spot("creator", 900), spot("creator", 600), spot("mine", 800), spot("mine", 700),
    spot("creator", 550, false), spot("others", 560, false)]);
  assert.equal(p.state, "outside");
  assert.deepEqual(p.suggestions.map(e => e.dist.walkM), [600, 700, 800]);
});

test("nothing matching anywhere offers a fix at any distance", () => {
  const p = plan([spot("creator", 900, false)]);
  assert.equal(p.state, "none");
  assert.deepEqual(p.fixes, [{ clear: true, layers: [], count: 1 }]);
  assert.deepEqual(plan([]).fixes, []);
});

test("count button text follows the plan state", () => {
  assert.deepEqual(countSummary("", 1, false, "10 min walk"),
    { tone: "found", title: "1 spot within a 10 min walk" });
  assert.equal(countSummary("", 8, true, "10 min walk").title, "8 matching spots within a 10 min walk");
  assert.equal(countSummary("outside", 0, false, "5 min walk").title, "No spots within a 5 min walk. See options");
  assert.equal(countSummary("loading", 0, false, "").tone, "loading");
  assert.equal(countSummary("failed", 0, false, "").tone, "failed");
});
