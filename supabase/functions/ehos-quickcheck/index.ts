Deno.serve(async (req: Request) => {
  const cors = {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "GET, HEAD, OPTIONS",
    "Access-Control-Allow-Headers": "content-type",
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff",
    "Referrer-Policy": "no-referrer",
  };

  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: cors });
  }
  if (req.method !== "GET" && req.method !== "HEAD") {
    return new Response(JSON.stringify({ ok: false, error: "METHOD_NOT_ALLOWED" }), {
      status: 405,
      headers: { ...cors, "Allow": "GET, HEAD, OPTIONS" },
    });
  }

  const started = performance.now();
  try {
    const url = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    if (!url || !anonKey) {
      return new Response(JSON.stringify({
        ok: false,
        status: "MISCONFIGURED",
        error: "PUBLIC_HEALTH_UNAVAILABLE",
      }), { status: 503, headers: cors });
    }

    const response = await fetch(`${url}/rest/v1/rpc/ehos_public_health`, {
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
      return new Response(JSON.stringify({
        ok: false,
        status: "DEGRADED",
        error: "PUBLIC_HEALTH_UNAVAILABLE",
        latency_ms: Math.round(performance.now() - started),
      }), { status: 503, headers: cors });
    }

    const health = await response.json();
    const ok = health?.ok === true;
    return new Response(JSON.stringify({
      ok,
      system: "EXODUS HOLDINGS OPERATING SYSTEM",
      check: "EHOS_PUBLIC_HEALTH",
      status: ok ? "FOUNDATION_HEALTHY" : "DEGRADED",
      latency_ms: Math.round(performance.now() - started),
      scope: "Minimal public health signal only. Detailed diagnostics, entity and user counts, audit details and operating controls are withheld. This signal is not production-release approval.",
    }), {
      status: ok ? 200 : 503,
      headers: cors,
    });
  } catch {
    return new Response(JSON.stringify({
      ok: false,
      status: "DEGRADED",
      error: "PUBLIC_HEALTH_UNAVAILABLE",
      latency_ms: Math.round(performance.now() - started),
    }), { status: 503, headers: cors });
  }
});
