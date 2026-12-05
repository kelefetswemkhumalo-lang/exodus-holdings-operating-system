import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const headers = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json; charset=utf-8",
  "Cache-Control": "no-store",
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers });
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ ok:false, error:"METHOD_NOT_ALLOWED", allowed:"POST" }), {
      status:405, headers:{...headers, "Allow":"POST, OPTIONS"},
    });
  }

  const authorization = req.headers.get("Authorization");
  if (!authorization) {
    return new Response(JSON.stringify({ ok:false, error:"AUTHENTICATION_REQUIRED" }), { status:401, headers });
  }

  try {
    const url = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    if (!url || !anonKey) {
      return new Response(JSON.stringify({ ok:false, error:"SUPABASE_RUNTIME_CONFIG_MISSING" }), { status:503, headers });
    }

    const client = createClient(url, anonKey, {
      global: { headers: { Authorization: authorization } },
      auth: { persistSession:false, autoRefreshToken:false },
    });

    const { data:{user}, error:userError } = await client.auth.getUser();
    if (userError || !user) {
      return new Response(JSON.stringify({ ok:false, error:"INVALID_OR_EXPIRED_SESSION" }), { status:401, headers });
    }

    const { data, error } = await client.rpc("ehos_run_acceptance_tests");
    if (error) {
      const message = error.message || "Acceptance suite rejected";
      const status = /MFA_AAL2_REQUIRED/.test(message) ? 403 :
        /GROUP_FOUNDER_REQUIRED/.test(message) ? 403 :
        /AUTHENTICATION_REQUIRED/.test(message) ? 401 : 409;
      return new Response(JSON.stringify({
        ok:false,
        status:"ACCEPTANCE_SUITE_BLOCKED",
        error:message,
        next_step:/MFA_AAL2_REQUIRED/.test(message) ? "Enroll/verify TOTP and obtain an AAL2 session." :
          /GROUP_FOUNDER_REQUIRED/.test(message) ? "Founder membership on the Exodus entity is required." :
          "Review the governance gate before retrying.",
      }), { status, headers });
    }

    return new Response(JSON.stringify({
      ...data,
      execution:"ROLLBACK_ONLY",
      identity:user.id,
      note:"Synthetic test identities and workflow records are rolled back; no AI provider is called.",
    }), { status:data?.ok===true ? 200 : 409, headers });
  } catch (error) {
    return new Response(JSON.stringify({
      ok:false, error:error instanceof Error ? error.message : "UNKNOWN_ACCEPTANCE_TEST_ERROR",
    }), { status:500, headers });
  }
});