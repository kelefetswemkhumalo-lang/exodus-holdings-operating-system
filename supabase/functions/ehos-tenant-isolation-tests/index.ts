import { createClient } from "https://esm.sh/@supabase/supabase-js@2.120.0";

const APP_ORIGIN = "https://exodus-holdings-operating-system.onrender.com";

function headers(origin: string | null): Record<string, string> {
  return {
    "Access-Control-Allow-Origin": origin === APP_ORIGIN ? APP_ORIGIN : "null",
    "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Access-Control-Max-Age": "86400",
    "Vary": "Origin",
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff",
    "Referrer-Policy": "no-referrer",
  };
}

function reply(origin: string | null, status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), { status, headers: headers(origin) });
}

function jwtClaims(token: string): Record<string, unknown> | null {
  try {
    const segment = token.split(".")[1];
    if (!segment) return null;
    const base64 = segment.replace(/-/g, "+").replace(/_/g, "/");
    const padded = base64 + "=".repeat((4 - base64.length % 4) % 4);
    return JSON.parse(atob(padded));
  } catch {
    return null;
  }
}

function randomPassword(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(32));
  return Array.from(bytes, (byte) => byte.toString(16).padStart(2, "0")).join("");
}

function safeError(error: unknown): string {
  if (!error || typeof error !== "object") return "UNKNOWN_ERROR";
  const e = error as { code?: string; status?: number; name?: string };
  return e.code || e.name || (e.status ? "HTTP_" + e.status : "OPERATION_FAILED");
}

async function restRows(
  url: string,
  publishableKey: string,
  accessToken: string,
  table: string,
  parameters: Record<string, string>,
): Promise<Record<string, unknown>[]> {
  const target = new URL("/rest/v1/" + table, url);
  for (const [key, value] of Object.entries(parameters)) target.searchParams.set(key, value);
  if (!target.searchParams.has("limit")) target.searchParams.set("limit", "1000");
  const response = await fetch(target, {
    method: "GET",
    headers: {
      "apikey": publishableKey,
      "Authorization": "Bearer " + accessToken,
      "Accept": "application/json",
      "Prefer": "count=exact",
    },
    cache: "no-store",
  });
  if (!response.ok) throw new Error("DATA_API_" + table.toUpperCase() + "_HTTP_" + response.status);
  const value = await response.json();
  if (!Array.isArray(value)) throw new Error("DATA_API_" + table.toUpperCase() + "_INVALID_RESPONSE");
  const contentRange = response.headers.get("content-range");
  const totalPart = contentRange?.split("/").at(-1);
  if (totalPart && totalPart !== "*" && Number.isFinite(Number(totalPart)) && Number(totalPart) > value.length) {
    throw new Error("DATA_API_" + table.toUpperCase() + "_RESULT_TRUNCATED");
  }
  return value as Record<string, unknown>[];
}

Deno.serve(async (request: Request) => {
  const origin = request.headers.get("Origin");
  if (origin !== APP_ORIGIN) return reply(origin, 403, { ok: false, error: "ORIGIN_NOT_ALLOWED" });
  if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: headers(origin) });
  if (request.method !== "POST") return reply(origin, 405, { ok: false, error: "METHOD_NOT_ALLOWED" });

  const authorization = request.headers.get("Authorization") || "";
  const founderToken = authorization.replace(/^Bearer\s+/i, "");
  if (!founderToken || founderToken === authorization) {
    return reply(origin, 401, { ok: false, error: "AUTHENTICATION_REQUIRED" });
  }

  const url = Deno.env.get("SUPABASE_URL");
  const publishableKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !publishableKey || !serviceRoleKey) {
    return reply(origin, 503, { ok: false, error: "SERVER_AUTH_CONFIGURATION_MISSING" });
  }

  const founderClient = createClient(url, publishableKey, {
    auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
  });
  const { data: founderData, error: founderError } = await founderClient.auth.getUser(founderToken);
  const founder = founderData?.user;
  if (founderError || !founder || String(founder.email || "").toLowerCase() !== "khumzi101@gmail.com") {
    return reply(origin, 401, { ok: false, error: "FOUNDER_IDENTITY_REQUIRED" });
  }

  const claims = jwtClaims(founderToken);
  if (claims?.aal !== "aal2") {
    return reply(origin, 403, { ok: false, error: "FOUNDER_AAL2_REQUIRED" });
  }

  const admin = createClient(url, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
  });

  // Verify the founder's group authority independently of client-supplied claims.
  const { data: exodus, error: exodusError } = await admin
    .from("ehos_companies").select("id").eq("slug", "exodus").eq("is_active", true).maybeSingle();
  if (exodusError) {
    const diagnostic = safeError(exodusError);
    const status = (exodusError as { status?: number }).status ?? null;
    return reply(origin, 503, {
      ok: false,
      error: "EXODUS_COMPANY_LOOKUP_FAILED",
      diagnostic,
      upstream_status: status,
      stage: "SERVICE_ROLE_COMPANY_SELECT",
      retryable: true,
      fixtures_created: false,
    });
  }
  if (!exodus?.id) {
    return reply(origin, 503, {
      ok: false,
      error: "EXODUS_COMPANY_NOT_FOUND_OR_INACTIVE",
      stage: "SERVICE_ROLE_COMPANY_SELECT",
    });
  }

  const { data: founderMembership, error: membershipError } = await admin
    .from("ehos_memberships").select("id")
    .eq("company_id", exodus.id).eq("user_id", founder.id)
    .eq("role_code", "founder").eq("is_active", true).maybeSingle();
  if (membershipError) {
    return reply(origin, 503, {
      ok: false,
      error: "EXODUS_FOUNDER_MEMBERSHIP_LOOKUP_FAILED",
      diagnostic: safeError(membershipError),
      upstream_status: (membershipError as { status?: number }).status ?? null,
      stage: "SERVICE_ROLE_MEMBERSHIP_SELECT",
      retryable: true,
      fixtures_created: false,
    });
  }
  if (!founderMembership) {
    return reply(origin, 403, {
      ok: false,
      error: "ACTIVE_EXODUS_FOUNDER_MEMBERSHIP_REQUIRED",
      retryable: false,
      fixtures_created: false,
    });
  }

  const { data: aion, error: aionError } = await admin
    .from("ehos_companies").select("id").eq("slug", "aion").eq("is_active", true).maybeSingle();
  const { data: phunga, error: phungaError } = await admin
    .from("ehos_companies").select("id").eq("slug", "phunga").eq("is_active", true).maybeSingle();
  if (aionError || phungaError) {
    return reply(origin, 503, {
      ok: false,
      error: "TENANT_TEST_ENTITY_LOOKUP_FAILED",
      diagnostic: aionError ? safeError(aionError) : safeError(phungaError),
      upstream_status: ((aionError || phungaError) as { status?: number }).status ?? null,
      stage: aionError ? "SERVICE_ROLE_AION_SELECT" : "SERVICE_ROLE_PHUNGA_SELECT",
      retryable: true,
      fixtures_created: false,
    });
  }
  if (!aion?.id || !phunga?.id) {
    return reply(origin, 409, {
      ok: false,
      error: "AION_AND_PHUNGA_TEST_ENTITIES_REQUIRED",
      missing: [!aion?.id ? "aion" : null, !phunga?.id ? "phunga" : null].filter(Boolean),
    });
  }

  const runId = crypto.randomUUID();
  const { data: lockAcquired, error: lockError } = await admin.rpc(
    "ehos_try_acquire_tenant_probe_lock",
    { p_run_id: runId, p_lease_seconds: 600 },
  );
  if (lockError) return reply(origin, 503, {
    ok: false,
    error: "PROBE_LOCK_UNAVAILABLE",
    diagnostic: safeError(lockError),
    retryable: true,
    fixtures_created: false,
  });
  if (lockAcquired !== true) return reply(origin, 409, {
    ok: false,
    error: "TENANT_PROBE_ALREADY_RUNNING",
    retryable: false,
    fixtures_created: false,
  });

  const users: Array<{ id: string; email: string; slug: "aion" | "phunga" }> = [];
  const membershipUserIds: string[] = [];
  const exceptionIds: string[] = [];
  const sentinelDescriptions = [
    "EHOS_RLS_SENTINEL_" + runId + "_AION",
    "EHOS_RLS_SENTINEL_" + runId + "_PHUNGA",
  ];
  const cleanupErrors: string[] = [];
  const testResults: Record<string, boolean> = {};
  let auditCountBefore: number | null = null;
  let auditCountAfter: number | null = null;
  let fatalError: string | null = null;

  try {
    const { count: beforeCount, error: beforeCountError } = await admin
      .from("ehos_audit_events").select("id", { count: "exact", head: true });
    if (beforeCountError || beforeCount === null) {
      throw new Error("AUDIT_BASELINE_UNAVAILABLE_" + safeError(beforeCountError));
    }
    auditCountBefore = beforeCount;

    const definitions = [
      { slug: "aion" as const, companyId: aion.id },
      { slug: "phunga" as const, companyId: phunga.id },
    ];

    for (const definition of definitions) {
      const email = "ehos-rls-" + runId.replace(/-/g, "") + "-" + definition.slug + "@example.invalid";
      const { data: created, error: createError } = await admin.auth.admin.createUser({
        email,
        password: randomPassword(),
        email_confirm: true,
        user_metadata: { ehos_temporary_rls_test: true, run_id: runId, company_scope: definition.slug },
      });
      if (createError || !created?.user?.id) throw new Error("TEMP_AUTH_USER_CREATE_" + safeError(createError));
      const userId = created.user.id;
      users.push({ id: userId, email, slug: definition.slug });
      membershipUserIds.push(userId);

      const { error: memberInsertError } = await admin.from("ehos_memberships").insert({
        company_id: definition.companyId,
        user_id: userId,
        role_code: "operator",
        is_active: true,
      });
      if (memberInsertError) throw new Error("TEMP_MEMBERSHIP_CREATE_" + safeError(memberInsertError));

      const { data: exception, error: exceptionError } = await admin.from("ehos_exceptions")
        .insert({
          company_id: definition.companyId,
          category: "SECURITY",
          severity: "LOW",
          status: "OPEN",
          description: "EHOS_RLS_SENTINEL_" + runId + "_" + definition.slug.toUpperCase(),
          detected_by: "EHOS_TEMPORARY_RLS_TEST",
        })
        .select("id")
        .single();
      if (exceptionError || !exception?.id) throw new Error("TEMP_EXCEPTION_CREATE_" + safeError(exceptionError));
      exceptionIds.push(exception.id);
    }

    // Create genuine Supabase Auth sessions without email delivery.
    const sessions = new Map<string, { id: string; token: string; slug: "aion" | "phunga" }>();
    for (const user of users) {
      const { data: generated, error: linkError } = await admin.auth.admin.generateLink({
        type: "magiclink",
        email: user.email,
      });
      const tokenHash = generated?.properties?.hashed_token;
      if (linkError || !tokenHash) throw new Error("TEMP_MAGICLINK_GENERATION_" + safeError(linkError));

      const temporaryClient = createClient(url, publishableKey, {
        auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
      });
      const { data: verified, error: verifyError } = await temporaryClient.auth.verifyOtp({
        type: "magiclink",
        token_hash: tokenHash,
      });
      if (verifyError || !verified?.session?.access_token || verified.user?.id !== user.id) {
        throw new Error("TEMP_AUTH_SESSION_EXCHANGE_" + safeError(verifyError));
      }
      sessions.set(user.slug, { id: user.id, token: verified.session.access_token, slug: user.slug });
    }

    const aionSession = sessions.get("aion");
    const phungaSession = sessions.get("phunga");
    if (!aionSession || !phungaSession) throw new Error("TEMP_AUTH_SESSIONS_NOT_READY");

    async function inspectScope(
      own: { id: string; token: string; slug: "aion" | "phunga" },
      other: { id: string; token: string; slug: "aion" | "phunga" },
      ownExceptionId: string,
      otherExceptionId: string,
      ownCompanyId: string,
    ) {
      const companies = await restRows(url!, publishableKey!, own.token, "ehos_companies", { select: "slug" });
      const memberships = await restRows(url!, publishableKey!, own.token, "ehos_memberships", {
        select: "user_id,company_id,role_code,is_active",
      });
      const exceptions = await restRows(url!, publishableKey!, own.token, "ehos_exceptions", {
        select: "id,company_id,description",
        id: "in.(" + ownExceptionId + "," + otherExceptionId + ")",
      });
      const gates = await restRows(url!, publishableKey!, own.token, "ehos_release_gates", { select: "gate_code" });
      const agents = await restRows(url!, publishableKey!, own.token, "ehos_agents", { select: "agent_number" });

      const companySlugs = companies.map((row) => row.slug).sort();
      const membershipUserIds = memberships.map((row) => row.user_id);
      const ownMembership = memberships.length === 1
        && memberships[0].user_id === own.id
        && memberships[0].company_id === ownCompanyId
        && memberships[0].role_code === "operator"
        && memberships[0].is_active === true;
      const ownException = exceptions.length === 1
        && exceptions[0].id === ownExceptionId
        && exceptions[0].company_id === ownCompanyId;
      return {
        company_scope: companySlugs.length === 1 && companySlugs[0] === own.slug,
        membership_self_scope: ownMembership && membershipUserIds.every((id) => id === own.id),
        exception_company_scope: ownException,
        founder_gates_hidden: gates.length === 0,
        shared_agent_registry_visible: agents.length === 14,
        cross_company_hidden: !companySlugs.includes(other.slug)
          && !membershipUserIds.includes(other.id)
          && !exceptions.some((row) => row.id === otherExceptionId),
      };
    }

    const aionExceptionId = exceptionIds[0];
    const phungaExceptionId = exceptionIds[1];
    const aionResults = await inspectScope(aionSession, phungaSession, aionExceptionId, phungaExceptionId, aion.id);
    const phungaResults = await inspectScope(phungaSession, aionSession, phungaExceptionId, aionExceptionId, phunga.id);

    testResults["aion_operator_scope"] = Object.values(aionResults).every(Boolean);
    testResults["phunga_operator_scope"] = Object.values(phungaResults).every(Boolean);
    testResults["aion_company_only"] = aionResults.company_scope;
    testResults["phunga_company_only"] = phungaResults.company_scope;
    testResults["membership_rows_self_scoped"] = aionResults.membership_self_scope && phungaResults.membership_self_scope;
    testResults["exception_rows_company_scoped"] = aionResults.exception_company_scope && phungaResults.exception_company_scope;
    testResults["cross_company_visibility_denied"] = aionResults.cross_company_hidden && phungaResults.cross_company_hidden;
    testResults["founder_only_release_gates_hidden"] = aionResults.founder_gates_hidden && phungaResults.founder_gates_hidden;
    testResults["group_agent_registry_readable"] = aionResults.shared_agent_registry_visible && phungaResults.shared_agent_registry_visible;
  } catch (error) {
    fatalError = error instanceof Error ? error.message : "TENANT_TEST_FAILED";
  } finally {
    // Delete by unique run-scoped descriptions, not only returned row IDs.
    // If INSERT committed but its HTTP response was lost, the row is still removed.
    try {
      const { error } = await admin.from("ehos_exceptions").delete().in("description", sentinelDescriptions);
      if (error) cleanupErrors.push("EXCEPTION_CLEANUP_" + safeError(error));
    } catch (error) {
      cleanupErrors.push("EXCEPTION_CLEANUP_THROW_" + safeError(error));
    }
    try {
      const { count, error } = await admin.from("ehos_exceptions")
        .select("id", { count: "exact", head: true })
        .in("description", sentinelDescriptions);
      if (error) cleanupErrors.push("EXCEPTION_CLEANUP_VERIFY_" + safeError(error));
      else if ((count ?? 0) !== 0) cleanupErrors.push("EXCEPTION_CLEANUP_REMAINS_" + String(count));
    } catch (error) {
      cleanupErrors.push("EXCEPTION_CLEANUP_VERIFY_THROW_" + safeError(error));
    }

    // Recover temporary users even when createUser succeeded but its response
    // was lost. Only this run's exact metadata marker + run ID + synthetic email
    // namespace qualify for cleanup; ordinary users are never candidates.
    const recoveredUserIds = new Set(users.map((user) => user.id));
    try {
      const pageSize = 1000;
      let page = 1;
      let scanComplete = false;
      while (page <= 10) {
        const { data: pageData, error: listError } = await admin.auth.admin.listUsers({
          page,
          perPage: pageSize,
        });
        if (listError || !pageData?.users) {
          cleanupErrors.push("AUTH_USER_RECOVERY_SCAN_" + safeError(listError));
          break;
        }
        for (const candidate of pageData.users) {
          const metadata = candidate.user_metadata || {};
          const candidateEmail = String(candidate.email || "").toLowerCase();
          const slug = metadata.company_scope === "aion" ? "aion"
            : metadata.company_scope === "phunga" ? "phunga" : null;
          if (
            metadata.ehos_temporary_rls_test === true
            && metadata.run_id === runId
            && candidateEmail.startsWith("ehos-rls-")
            && candidateEmail.endsWith("@example.invalid")
            && slug
          ) {
            if (!recoveredUserIds.has(candidate.id)) {
              users.push({ id: candidate.id, email: candidate.email || "", slug });
              recoveredUserIds.add(candidate.id);
            }
            if (!membershipUserIds.includes(candidate.id)) membershipUserIds.push(candidate.id);
          }
        }
        if (pageData.users.length < pageSize) {
          scanComplete = true;
          break;
        }
        page += 1;
      }
      if (!scanComplete) cleanupErrors.push("AUTH_USER_RECOVERY_SCAN_LIMIT_REACHED");
    } catch (error) {
      cleanupErrors.push("AUTH_USER_RECOVERY_SCAN_THROW_" + safeError(error));
    }

    if (membershipUserIds.length) {
      try {
        const { error } = await admin.from("ehos_memberships").delete().in("user_id", membershipUserIds);
        if (error) cleanupErrors.push("MEMBERSHIP_CLEANUP_" + safeError(error));
      } catch (error) {
        cleanupErrors.push("MEMBERSHIP_CLEANUP_THROW_" + safeError(error));
      }
      try {
        const { count, error } = await admin.from("ehos_memberships")
          .select("id", { count: "exact", head: true })
          .in("user_id", membershipUserIds);
        if (error) cleanupErrors.push("MEMBERSHIP_CLEANUP_VERIFY_" + safeError(error));
        else if ((count ?? 0) !== 0) cleanupErrors.push("MEMBERSHIP_CLEANUP_REMAINS_" + String(count));
      } catch (error) {
        cleanupErrors.push("MEMBERSHIP_CLEANUP_VERIFY_THROW_" + safeError(error));
      }
    }

    // Delete every discovered run-scoped account, then query Auth again to prove
    // it is gone. A failed delete with a missing user is treated as already clean.
    for (const user of users) {
      try {
        const { error: deleteError } = await admin.auth.admin.deleteUser(user.id);
        const { data: verifyData, error: verifyError } = await admin.auth.admin.getUserById(user.id);
        const verifyStatus = (verifyError as { status?: number } | null)?.status ?? null;
        const verifyCode = (verifyError as { code?: string } | null)?.code ?? "";
        const expectedNotFound = verifyStatus === 404 || verifyCode === "user_not_found";
        if (verifyData?.user) {
          cleanupErrors.push("AUTH_USER_CLEANUP_REMAINS");
        } else if (verifyError && !expectedNotFound) {
          cleanupErrors.push("AUTH_USER_CLEANUP_VERIFY_" + safeError(verifyError));
        } else if (deleteError && !expectedNotFound && !verifyError) {
          // Deletion response failed but the follow-up GET proves the user is gone.
          // This is a successful cleanup outcome, not a residual identity.
        }
      } catch (error) {
        cleanupErrors.push("AUTH_USER_CLEANUP_VERIFY_THROW_" + safeError(error));
      }
    }
    try {
      const { count: afterCount, error: afterCountError } = await admin
        .from("ehos_audit_events").select("id", { count: "exact", head: true });
      if (afterCountError) cleanupErrors.push("AUDIT_AFTER_COUNT_" + safeError(afterCountError));
      auditCountAfter = afterCount ?? null;
    } catch (error) {
      cleanupErrors.push("AUDIT_AFTER_COUNT_THROW_" + safeError(error));
    }
    try {
      const { data: released, error: releaseError } = await admin.rpc(
        "ehos_release_tenant_probe_lock",
        { p_run_id: runId },
      );
      if (releaseError || released !== true) {
        cleanupErrors.push("PROBE_LOCK_RELEASE_" + safeError(releaseError));
      }
    } catch (error) {
      cleanupErrors.push("PROBE_LOCK_RELEASE_THROW_" + safeError(error));
    }
  }

  const auditUnchanged = auditCountBefore !== null && auditCountAfter !== null && auditCountBefore === auditCountAfter;
  const cleanupComplete = cleanupErrors.length === 0;
  testResults["temporary_records_cleaned"] = cleanupComplete;
  testResults["audit_chain_untouched"] = auditUnchanged;
  const ok = !fatalError && cleanupComplete && auditUnchanged && Object.values(testResults).every(Boolean);

  return reply(origin, ok ? 200 : 409, {
    ok,
    status: ok ? "TENANT_ISOLATION_VERIFIED" : "TENANT_ISOLATION_TEST_FAILED",
    tests: testResults,
    cleanup: {
      complete: cleanupComplete,
      temporary_auth_users_created: users.length,
      temporary_memberships_created: membershipUserIds.length,
      temporary_exceptions_created: exceptionIds.length,
      audit_records_before: auditCountBefore,
      audit_records_after: auditCountAfter,
      errors: cleanupErrors,
    },
    error: fatalError,
    identity: "FOUNDER_AAL2_VERIFIED",
    sessions: "TWO_REAL_SUPABASE_AUTH_TOKENS",
    email_delivery: "NONE",
    execution: "READ_ONLY_RLS_PROBES_WITH_TEMPORARY_TEST_FIXTURES",
  });
});
