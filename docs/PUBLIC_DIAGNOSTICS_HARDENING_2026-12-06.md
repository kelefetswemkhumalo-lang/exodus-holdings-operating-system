# Public diagnostic boundary hardening — 6 December 2026

## Result

**Public diagnostic disclosure: REDUCED. Database-level verification: PASS. Operational release: HOLD.**

The unauthenticated public quick-check previously returned the full database diagnostic payload. The public console displayed those diagnostic results. Although the endpoint was read-only, it disclosed internal operating metadata that is not needed for a public health indicator.

The public contract has now been reduced to a minimal health signal:

```json
{"ok":true,"status":"FOUNDATION_HEALTHY"}
```

The public response no longer includes company counts, agent counts, Auth user counts, audit-chain detail, execution-control values or diagnostic check inventory.

## Changes applied to production

1. Added `public.ehos_public_health()` as the public health RPC.
2. Revoked EXECUTE from both `anon` and `authenticated` on the former detailed `public.ehos_quickcheck()` and `private.ehos_quickcheck_internal()` functions.
3. Moved the elevated health calculation to `private.ehos_public_health_internal()`; the public RPC is now `SECURITY INVOKER`.
4. Updated `ehos-quickcheck` Edge Function to call only `ehos_public_health`, return a minimal public response and suppress upstream error details.
5. Replaced the former public assurance console with a small health-only page. It exposes no internal metrics or execution controls.
6. Restricted the public audit-chain verification RPC to the group founder with AAL2; direct API-role execution of the raw private verifier is revoked.

## Production versions

| Component | Live version | JWT verification | Source SHA-256 |
|---|---:|---|---|
| `ehos-quickcheck` | 4 | Not required; intentionally public minimal status | `6e35e18e15efb6dd9625c864b39994a85c1b7331ce06e440b8535a8cba4ccf1b` |
| `ehos-console` | 6 | Not required; intentionally public health page | `ccddfec36da199a9160775599cd150297063cc75defb72c10e6f8c3bd92ec73a` |

These function sources have been copied into `supabase/functions/` in the repository for source-of-truth continuity.

## Database migrations

| Version | Migration | SQL characters |
|---|---|---:|
| 20261206092524 | `ehos_add_minimal_public_health_status_v1` | 592 |
| 20261206092630 | `ehos_restrict_anonymous_diagnostic_execution_v1` | 137 |
| 20261206092754 | `ehos_isolate_public_health_definer_helper_v1` | 960 |
| 4 | 20261206093327 | `ehos_revoke_authenticated_detailed_diagnostics_v1` | 155 |
| 5 | 20261206093745 | `ehos_gate_audit_verification_to_founder_aal2_v1` | 1,150 |
| **Total added** | **5 migrations** | **2,994** |

The production migration ledger now contains 25 applied migrations. The five new source files mirror the SQL statements recorded in the live ledger. Together with the prior 20 exact-matched migration sources, the archive contains 177,405 SQL characters.

## Verification

Direct SQL invocation of `public.ehos_public_health()` returned only `ok` and `status`, with `ok=true`.

Catalog privilege checks confirmed:

- Anonymous execution of `public.ehos_quickcheck()`: denied.
- Anonymous execution of `private.ehos_quickcheck_internal()`: denied.
- Authenticated execution of both detailed diagnostic entry points: denied; only the database owner can invoke the private diagnostic helper for internal health evaluation.
- Anonymous and authenticated execution of the minimal public health wrapper: permitted.
- The public health wrapper is `SECURITY INVOKER`; its elevated helper is in the private schema with an empty search path and explicit object qualification.

Supabase Security Advisor no longer reports anonymous or authenticated execution of a public-schema SECURITY DEFINER health RPC. Its remaining security warning is the existing leaked-password protection setting.

The live public quick-check was fetched over HTTPS after deployment and returned a successful JSON response containing only `ok`, `system`, `check`, `status`, `latency_ms` and the explanatory scope string. It returned `FOUNDATION_HEALTHY`; no company, user or agent counts, audit details or pause/AI values appeared. The public console URL also returned the new health-only HTML page. The deployed Edge Function source files were byte-for-byte matched to the repository copies.

## Repository-side verification

- The five new migration source files were fetched from GitHub and compared character-for-character with the corresponding live Supabase migration-ledger SQL: **5/5 exact matches** (592, 137, 960, 155 and 1,150 characters).
- The GitHub copies of `ehos-quickcheck` and `ehos-console` were compared character-for-character with the deployed Edge Function source: **2/2 exact matches**.
- A fresh targeted source-level verification set passed **14/14 checks** after the final audit-verification gate. The latest migration adds a further founder/AAL2 audit-verification guard and is included in the extended verifier; its catalog privileges and function body were separately checked. It covered unique DOM IDs, static references, module syntax, SDK/PKCE configuration, six approved workflow RPCs, no direct dashboard table DML, task confirmation/idempotency guards, pause/AAL2 guards, public endpoint disclosure boundaries, migration source equality and final RPC privileges.
- The full `node scripts/verify-static.mjs` command has **not** been executed in a clean Node.js checkout in this session. GitHub reported no configured commit status checks. Do not treat the targeted checks as a full native verifier or CI pass.

## EHOS privileged-function inventory

A read-only catalog review of EHOS routines in the `public` and `private` schemas found 16 `SECURITY DEFINER` functions. All 16 are owned by `postgres`, located in `private`, and use an empty `search_path`. No EHOS `SECURITY DEFINER` function remains in `public`. The only private definer function with anonymous execution is `private.ehos_public_health_internal()`, which returns only the minimal `ok` / `status` signal; the other private definer functions have anonymous execution revoked. Direct execution of detailed quick-check and raw audit-verifier internals is revoked from both API roles.

The project's live API "Exposed schemas" configuration was not available through the connected management interface. Supabase documents that custom schemas must be explicitly added to Exposed schemas before the Data API can access them. Confirm that `private` is absent from that list; if it is included, remove it unless a deliberate reviewed API design requires it.

## Findings intentionally left open

### Private audit-chain head RLS

Supabase's RLS advisor flags `private.ehos_audit_chain_head` because row-level security is disabled. A direct PostgreSQL privilege check showed no SELECT, INSERT, UPDATE or DELETE table privileges for either `anon` or `authenticated`; however, the private schema currently grants USAGE to both roles. Whether the schema is included in the live PostgREST exposed-schema list has not been independently confirmed.

RLS was not enabled automatically. The audit-chain helper functions must be reviewed as a complete access path first; simply enabling RLS without the correct policy and function-owner model could break required internal operations. This remains a critical advisor item requiring controlled remediation and re-verification.

### Leaked-password protection

Supabase Auth reports leaked-password protection disabled. The current EHOS founder sign-in flow is passwordless OTP with TOTP/AAL2, not password authentication. The warning remains recorded; any change must be evaluated against the actual Auth provider configuration and available plan features.

## Authenticated diagnostic revocation

A final privilege review showed that the former detailed quick-check RPC was no longer needed by the Founder Gateway, which now uses the minimal health endpoint. A fourth migration therefore revoked EXECUTE from `authenticated` on both `public.ehos_quickcheck()` and `private.ehos_quickcheck_internal()`. Catalog checks confirm that neither `anon` nor `authenticated` can execute either detailed function. The private health-calculation function continues to call the internal diagnostic as its database owner and exposes only the minimal `ok` / `status` response.

## Audit-chain verification restriction

A separate review found that `public.ehos_verify_audit_chain()` exposed integrity metadata to any authenticated caller. It now delegates to `private.ehos_verify_audit_chain_for_founder()`, which requires an authenticated group-founder identity and AAL2. The raw `private.ehos_verify_audit_chain_internal()` is no longer executable by `anon` or `authenticated`. Its internal database-owner calls remain available to the rollback acceptance suite and private health check. The wrapper is `SECURITY INVOKER`; the elevated helper is in the private schema with an empty search path. A no-identity SQL invocation was rejected with `42501 GROUP_FOUNDER_REQUIRED`. A successful live call using a real founder AAL2 session was not run in this session; that positive-path assertion remains part of the broader acceptance gate.

## Operating controls unchanged

- Global pause: ON.
- Integration pause: ON.
- AI execution: OFF.
- Governance MFA required: ON.
- Test mode: ON.
- Tasks, approvals, evidence, exceptions and agent runs: no live operational records created by this change.
- No customer communications, payments, lending decisions or autonomous agent runs were invoked.
- No paid services, upgrades or new recurring costs were introduced.

EHOS remains on commissioning HOLD. This change reduces unnecessary public disclosure; it does not certify the platform, complete the broader RPC security review or authorise operational execution.
