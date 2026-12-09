// Checks the DynamoDB adapter with a stand-in for AWS: paging, order and delete results.
// It cannot tell whether real DynamoDB accepts the requests.
const test = require("node:test");
const assert = require("node:assert");
const { DynamoDBDocumentClient } = require("@aws-sdk/lib-dynamodb");
const { createUserStore } = require("../user-store");

// A store whose client answers with the given replies, one per request
function storeReplying(...replies) {
  const sent = [];
  DynamoDBDocumentClient.from = () => ({
    async send(command) { sent.push(command.input); return replies.shift(); }
  });
  process.env.USER_STORE = "dynamodb";
  return { store: createUserStore(), sent };
}

const row = createdAt => ({ createdAt });

test("lists read every page and return the oldest first", async () => {
  for (const method of ["listMine", "listOthers"]) {
    const { store, sent } = storeReplying(
      { Items: [row("2026-03"), row("2026-01")], LastEvaluatedKey: { k: 1 } },
      { Items: [row("2026-02")] });
    assert.deepStrictEqual((await store[method]("d_a")).map(r => r.createdAt), ["2026-01", "2026-02", "2026-03"]);
    assert.deepStrictEqual(sent.map(i => i.ExclusiveStartKey), [undefined, { k: 1 }]);
  }
});

test("remove says whether a row was deleted, using the owner in the key", async () => {
  const { store, sent } = storeReplying({ Attributes: {} }, {});
  assert.strictEqual(await store.remove("d_a", "1"), true);
  assert.strictEqual(await store.remove("d_a", "2"), false);
  assert.deepStrictEqual(sent[0].Key, { ownerId: "d_a", locationId: "1" });
});

// ----- Admin methods -----
const queued = (locationId, staged) => ({ ownerId: "d_o" + locationId, locationId, createdAt: "2026-01", staged });

test("admin methods find the owner with a Scan, then update or delete by the full key", async () => {
  {
    const { store, sent } = storeReplying({ Items: [queued("1")] }, {});
    assert.strictEqual(await store.setStaged("1", true), true);
    assert.deepStrictEqual(sent[0].ExpressionAttributeValues[":id"], "1");
    assert.deepStrictEqual(sent[1].Key, { ownerId: "d_o1", locationId: "1" });
    assert.strictEqual(sent[1].UpdateExpression, "SET staged = :s");
  }
  {
    const { store, sent } = storeReplying({ Items: [] });
    assert.strictEqual(await store.adminRemove("gone"), false);
    assert.strictEqual(sent.length, 1, "nothing deleted when the spot is not in the queue");
  }
  {
    const { store, sent } = storeReplying({ Items: [queued("2")] }, {});
    assert.strictEqual(await store.adminRemove("2"), true);
    assert.deepStrictEqual(sent[1].Key, { ownerId: "d_o2", locationId: "2" });
    assert.strictEqual(sent[1].UpdateExpression, "SET visibility = :v, staged = :f");
    assert.deepStrictEqual(sent[1].ExpressionAttributeValues, { ":v": "private", ":f": false });
  }
});

test("Upload approves each staged spot and returns the count; listQueue fills in defaults", async () => {
  const { store, sent } = storeReplying({ Items: [queued("1", true), queued("2", true)] }, {}, {});
  assert.strictEqual(await store.publishStaged(), 2);
  assert.match(sent[0].FilterExpression, /staged = :s/);
  assert.deepStrictEqual(sent.slice(1).map(i => [i.Key.locationId, i.ExpressionAttributeValues]),
    [["1", { ":t": true, ":f": false }], ["2", { ":t": true, ":f": false }]]);

  const { store: s2 } = storeReplying({ Items: [queued("3")] });
  assert.deepStrictEqual((await s2.listQueue()).map(i => [i.staged, i.approved]), [[false, false]]);
});
