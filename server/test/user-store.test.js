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
