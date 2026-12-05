import { createClient } from "https://esm.sh/@supabase/supabase-js@2.120.0";

const APP_ORIGIN = "https://exodus-holdings-operating-system.onrender.com";

function corsHeaders(origin: string | null): Record<string, string> {
  const headers: Record<string, string> = {
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Access-Control-Max-Age": "86400",
    "Vary": "Origin",
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff",
    "Referrer-Policy": "no-referrer",
  };
  if (origin === APP_ORIGIN) headers["Access-Control-Allow-Origin"] = APP_ORIGIN;
  return headers;
}

function json(body: unknown, status: number, origin: string | null): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: corsHeaders(origin),
  });
}

Deno.serve(async (req: Request) => {
  const origin = req.headers.get("Origin");

  if (origin && origin !== APP_ORIGIN) {
    return json({ ok: false, error: "ORIGIN_NOT_ALLOWED" }, 403, origin);
  }

  if (req.method === "OPTIONS") {
    return new Response(null, {
      status: 204,
      headers: corsHeaders(origin),
    });
  }

  if (req.method !== "POST") {
    return json(
      { ok: false, error: "METHOD_NOT_ALLOWED", allowed: "POST" },
      405,
      origin,
    );
  }

  const authorization = req.headers.get("Authorization");
  if (!authorization) {
    return json({ ok: false, error: "AUTHENTICATION_REQUIRED" }, 401, origin);
  }

  try {
    const url = Deno.env.get("SUPABASE_URL");
    const publishableKey = Deno.env.get("SUPABASE_ANON_KEY");
    if (!url || !publishableKey) {
      return json({ ok: false, error: "SUPABASE_RUNTIME_CONFIG_MISSING" }, 503, origin);
    }

    const client = createClient(url, publishableKey, {
      global: { headers: { Authorization: authorization } },
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const { data: { user }, error: userError } = await client.auth.getUser();
    if (userError || !user) {
      return json({ ok: false, error: "INVALID_OR_EXPIRED_SESSION" }, 401, origin);
    }

    // The database RPC independently enforces the Exodus founder identity and AAL2.
    // It executes its test fixtures inside a rollback-only subtransaction.
    const { data, error } = await client.rpc("ehos_run_acceptance_tests");
    if (error) {
      const message = error.message || "Acceptance suite rejected";
      const status = /MFA_AAL2_REQUIRED|GROUP_FOUNDER_REQUIRED/.test(message) ? 403 :
        /AUTHENTICATION_REQUIRED/.test(message) ? 401 : 409;
      return json({
        ok: false,
        status: "ACCEPTANCE_SUITE_BLOCKED",
        error: message,
        next_step: /MFA_AAL2_REQUIRED/.test(message)
          ? "Verify TOTP and obtain a genuine AAL2 session."
          : /GROUP_FOUNDER_REQUIRED/.test(message)
          ? "An active founder membership on the Exodus entity is required."
          : "Review the governance gate before retrying.",
      }, status, origin);
    }

    return json({
      ...data,
      execution: "ROLLBACK_ONLY",
      identity: user.id,
      note: "Synthetic test identities and workflow records are rolled back; no AI provider is called.",
    }, data?.ok === true ? 200 : 409, origin);
  } catch (error) {
    return json({
      ok: false,
      error: error instanceof Error ? error.message : "UNKNOWN_ACCEPTANCE_TEST_ERROR",
    }, 500, origin);
  }
});
