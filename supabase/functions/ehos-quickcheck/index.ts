Deno.serve(async (req: Request) => {
  const cors = {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "GET, OPTIONS",
    "Access-Control-Allow-Headers": "content-type",
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
  };

  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: cors });
  }
  if (req.method !== "GET" && req.method !== "HEAD") {
    return new Response(JSON.stringify({ ok: false, error: "METHOD_NOT_ALLOWED" }), {
      status: 405, headers: { ...cors, "Allow": "GET, HEAD, OPTIONS" },
    });
  }

  const started = performance.now();
  try {
    const url = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    if (!url || !anonKey) {
      return new Response(JSON.stringify({
        ok: false, status: "MISCONFIGURED",
        checks: { edge_runtime: "PASS", database_rpc: "NOT_RUN" },
        error: "Required Supabase runtime configuration is missing.",
      }), { status: 503, headers: cors });
    }

    const response = await fetch(`${url}/rest/v1/rpc/ehos_quickcheck`, {
      method: "POST",
      headers: {
        "apikey": anonKey,
        "Authorization": `Bearer ${anonKey}`,
        "Content-Type": "application/json",
      },
      body: "{}",
      signal: AbortSignal.timeout(5000),
    });

    if (!response.ok) {
      const detail = (await response.text()).slice(0, 240);
      return new Response(JSON.stringify({
        ok: false, status: "DEGRADED",
        checks: { edge_runtime: "PASS", database_rpc: "FAIL" },
        database_http_status: response.status,
        detail,
        latency_ms: Math.round(performance.now() - started),
      }), { status: 503, headers: cors });
    }

    const database = await response.json();
    const latency = Math.round(performance.now() - started);
    return new Response(JSON.stringify({
      ok: database?.ok === true,
      system: "EXODUS HOLDINGS OPERATING SYSTEM",
      check: "EHOS_QUICKCHECK",
      status: database?.ok === true ? "READY_FOR_NEXT_BUILD_GATE" : "DEGRADED",
      checks: {
        edge_runtime: "PASS",
        database_rpc: database?.ok === true ? "PASS" : "FAIL",
      },
      database,
      latency_ms: latency,
      scope: "Infrastructure smoke test only; does not validate Auth, RLS tenant isolation, AI execution, or production readiness.",
    }), { status: database?.ok === true ? 200 : 503, headers: cors });
  } catch (error) {
    return new Response(JSON.stringify({
      ok: false, status: "DEGRADED",
      checks: { edge_runtime: "PASS", database_rpc: "FAIL" },
      error: error instanceof Error ? error.message : "Unknown runtime error",
      latency_ms: Math.round(performance.now() - started),
    }), { status: 503, headers: cors });
  }
});