// Health checks for the admin page (GET /api/admin/health).
// Each check answers { name, status: "ok" | "fail" | "off", detail }; "off" means "not on AWS".
// The database checks run on every request; the ECS answer is cached for 30 s.
const TIMEOUT_MS = 3000;
const ECS_CACHE_MS = 30 * 1000;

// Rejects if p takes longer than ms, so one slow call cannot hang the page
function withTimeout(p, ms, what) {
  let timer;
  const timeout = new Promise((_, reject) => {
    timer = setTimeout(() => reject(new Error(`${what} did not answer within ${ms / 1000} s`)), ms);
  });
  return Promise.race([p, timeout]).finally(() => clearTimeout(timer));
}

function uptimeText(seconds) {
  const h = Math.floor(seconds / 3600), m = Math.floor((seconds % 3600) / 60);
  return h ? `${h} h ${m} min` : `${m} min`;
}

// "arn:aws:ecs:<region>:<account>:service/<cluster>/<name>" -> { region, cluster }, or null
function parseServiceArn(arn) {
  const m = /^arn:aws[a-z-]*:ecs:([a-z0-9-]+):\d+:service\/([^/]+)\/[^/]+$/.exec(arn || "");
  return m ? { region: m[1], cluster: m[2] } : null;
}

// pool: the pg Pool. userStore: see user-store.js. ecsClient: for tests; otherwise made from
// @aws-sdk/client-ecs when ECS_SERVICE_ARN is set.
function createHealth({ pool, userStore, env = process.env, ecsClient, timeoutMs = TIMEOUT_MS }) {
  const serviceArn = env.ECS_SERVICE_ARN || "";
  const arn = parseServiceArn(serviceArn);
  let ecsCache = null; // { at, result }

  async function check(name, fn) {
    try {
      return { name, status: "ok", detail: await withTimeout(fn(), timeoutMs, name) };
    } catch (err) {
      return { name, status: "fail", detail: err.message || String(err) };
    }
  }

  // Running vs desired tasks. An Express Mode service is an ordinary ECS service underneath,
  // so ecs:DescribeServices answers with its counts.
  async function ecsCheck() {
    const name = "ECS service";
    if (!serviceArn) return { name, status: "off", detail: "Not on AWS (ECS_SERVICE_ARN is not set)" };
    if (!arn) return { name, status: "fail", detail: "ECS_SERVICE_ARN is not a service ARN" };
    if (ecsCache && Date.now() - ecsCache.at < ECS_CACHE_MS) return ecsCache.result;

    const result = await check(name, async () => {
      const { ECSClient, DescribeServicesCommand } = require("@aws-sdk/client-ecs");
      ecsClient ||= new ECSClient({ region: arn.region });
      const r = await ecsClient.send(new DescribeServicesCommand({ cluster: arn.cluster, services: [serviceArn] }));
      const svc = (r.services || [])[0];
      if (!svc) throw new Error(`Service not found (${(r.failures || [])[0]?.reason || "no answer"})`);
      const { status, runningCount = 0, desiredCount = 0, pendingCount = 0 } = svc;
      const detail = `${runningCount} of ${desiredCount} tasks running` +
        (pendingCount ? `, ${pendingCount} starting` : "") + (status !== "ACTIVE" ? ` (service ${status})` : "");
      if (status !== "ACTIVE" || desiredCount === 0 || runningCount < desiredCount) throw new Error(detail);
      return detail;
    });
    ecsCache = { at: Date.now(), result };
    return result;
  }

  return {
    async check() {
      const tag = env.IMAGE_TAG || "dev";
      const checks = await Promise.all([
        { name: "Server", status: "ok",
          detail: `Version ${/^[0-9a-f]{40}$/.test(tag) ? tag.slice(0, 7) : tag}, up ${uptimeText(process.uptime())}` },
        check("Team picks database", async () => {
          const { rows } = await pool.query("SELECT COUNT(*) AS n FROM v_locations");
          return `Readable, ${Number(rows[0].n)} team picks`;
        }),
        check("User spots store", async () => {
          const n = await userStore.countPending();
          return `Reachable (${userStore.kind}), ${n} shared spots not live yet`;
        }),
        ecsCheck()
      ]);
      return { checkedAt: new Date().toISOString(), checks };
    }
  };
}

module.exports = { createHealth, parseServiceArn };
