const HTML=`<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="theme-color" content="#091221"><title>EHOS | Assurance Console</title>
<style>
:root{color-scheme:dark;--bg:#08111f;--panel:#111d30;--line:#293b56;--muted:#9fb0c7;--text:#eff5ff;--gold:#d9b66f;--green:#42d6a5;--red:#ff7272;--amber:#f0c36b}
*{box-sizing:border-box}body{margin:0;background:radial-gradient(ellipse at top,#172a43 0,#08111f 58%);color:var(--text);font:15px/1.5 system-ui,-apple-system,Segoe UI,sans-serif;min-height:100vh}
main{max-width:820px;margin:auto;padding:28px 18px 56px}.brand{color:var(--gold);font-size:12px;letter-spacing:.22em;font-weight:800}.hero{margin:12px 0 22px}.hero h1{font-size:clamp(29px,7vw,44px);line-height:1.05;margin:7px 0}.hero p,.muted{color:var(--muted)}.hero p{margin:0;font-size:14px}
.panel{background:rgba(17,29,48,.94);border:1px solid var(--line);border-radius:18px;padding:18px;margin:13px 0;box-shadow:0 15px 45px #0004}.row{display:flex;align-items:center;justify-content:space-between;gap:12px}.big{font-size:34px;font-weight:800;letter-spacing:-.04em}.muted{font-size:13px}.status{font-size:11px;font-weight:900;letter-spacing:.06em;padding:5px 9px;border-radius:999px;background:#26354a;color:var(--muted);white-space:nowrap}.pass{background:#12392f;color:var(--green)}.fail{background:#451f27;color:var(--red)}.warn{background:#44351b;color:var(--amber)}
button{width:100%;margin-top:16px;padding:14px 16px;border:0;border-radius:12px;background:var(--gold);color:#161a22;font-weight:900;cursor:pointer}button:disabled{opacity:.5;cursor:wait}
.check{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:11px 0;border-bottom:1px solid var(--line)}.check:last-child{border:0}.check b{font-size:14px}.check small{display:block;color:var(--muted);font-size:12px;margin-top:2px}
.grid{display:grid;grid-template-columns:1fr 1fr;gap:9px;margin-top:12px}.metric{padding:12px;border:1px solid var(--line);border-radius:12px}.metric strong{display:block;font-size:23px}.metric span{font-size:12px;color:var(--muted)}
.note{border-left:3px solid var(--gold);padding:3px 0 3px 12px;font-size:13px;color:var(--muted)}.links{display:flex;flex-wrap:wrap;gap:16px;margin-top:12px}.links a{color:var(--gold);font-size:13px}.foot{text-align:center;color:var(--muted);font-size:12px;margin-top:22px}
@media(min-width:650px){main{padding-top:45px}.grid{grid-template-columns:repeat(4,1fr)}}
</style></head><body><main>
<div class="brand">EXODUS HOLDINGS GROUP</div>
<section class="hero"><h1>Assurance Console</h1><p>EHOS commissioning control plane · live checks · fail-closed · no AI calls · no paid services</p></section>
<section class="panel"><div class="row"><div><div class="muted">LATEST TEST RESULT</div><div id="headline" class="big">Checking…</div></div><span id="overall" class="status warn">RUNNING</span></div><div id="summary" class="muted" style="margin-top:5px">Calling database diagnostics.</div><button id="run">RUN FULL QUICKCHECK</button><div class="links"><a href="/functions/v1/ehos-quickcheck" target="_blank" rel="noopener">Open raw JSON test</a><a href="https://supabase.com/dashboard/project/hcbavldplxzeetmvtymh" target="_blank" rel="noopener">Supabase project</a></div></section>
<section class="panel"><div class="row"><b>Automated control tests</b><span id="latency" class="muted">—</span></div>
<div class="check"><div><b>Edge runtime</b><small>Function deployed and responding</small></div><span id="edge" class="status">WAITING</span></div>
<div class="check"><div><b>PostgreSQL RPC</b><small>Database health function reachable</small></div><span id="db" class="status">WAITING</span></div>
<div class="check"><div><b>Schema inventory</b><small>31 governed tables are installed</small></div><span id="schema" class="status">WAITING</span></div>
<div class="check"><div><b>Tenant row-level security</b><small>RLS enabled on every EHOS table</small></div><span id="rls" class="status">WAITING</span></div>\n<div class="check"><div><b>Forced row-level security</b><small>Table-owner RLS bypass is reduced; superusers and BYPASSRLS roles remain privileged</small></div><span id="force" class="status">WAITING</span></div>
<div class="check"><div><b>Policy coverage</b><small>Every EHOS table has at least one policy</small></div><span id="policy" class="status">WAITING</span></div>\n<div class="check"><div><b>Policy gaps</b><small>No EHOS table is missing an RLS policy</small></div><span id="policyGaps" class="status">WAITING</span></div>
<div class="check"><div><b>Entity catalogue</b><small>Exodus, AION, PHUNGA and future ventures</small></div><span id="entity" class="status">WAITING</span></div>
<div class="check"><div><b>Workforce catalogue</b><small>14 specialist role definitions</small></div><span id="agents" class="status">WAITING</span></div>
<div class="check"><div><b>Governed RPC catalogue</b><small>Ten expected task/governance entry points are deployed</small></div><span id="rpcCatalog" class="status">WAITING</span></div>\n<div class="check"><div><b>Task RPC boundary</b><small>Anonymous caller cannot create tasks</small></div><span id="rpc" class="status">WAITING</span></div>\n<div class="check"><div><b>Foreign-key indexes</b><small>All foreign keys have a matching leading index</small></div><span id="fk" class="status">WAITING</span></div>
<div class="check"><div><b>Direct-write boundary</b><small>Client roles cannot directly mutate governed records</small></div><span id="dml" class="status">WAITING</span></div>
<div class="check"><div><b>Audit integrity</b><small>Ordered SHA-256 chain verifies against its head</small></div><span id="audit" class="status">WAITING</span></div>
<div class="check"><div><b>Founder bootstrap</b><small>Founder user and Exodus membership exist</small></div><span id="founder" class="status">WAITING</span></div>
</section>
<section class="panel"><b>Protected full acceptance suite</b><p class="note" style="margin:10px 0">Run the full rollback-only business-logic suite after the founder Auth account is provisioned and TOTP has produced an AAL2 session. The endpoint requires a real signed-in founder JWT and POST; it rejects anonymous requests. The test covers pause gates, company membership access, idempotency, dependency cycles, dependency barriers, evidence verification, independent founder approval, task completion and self-approval rejection. Synthetic records are rolled back and no AI provider is called.</p><div class="links"><a href="https://hcbavldplxzeetmvtymh.supabase.co/functions/v1/ehos-acceptance-tests" target="_blank" rel="noopener">Protected acceptance endpoint (POST + founder AAL2)</a></div></section>\n<section class="panel"><b>Kill switches and runtime mode</b><div class="grid">
<div class="metric"><strong id="global">—</strong><span>Global pause</span></div><div class="metric"><strong id="integration">—</strong><span>Integration pause</span></div><div class="metric"><strong id="ai">—</strong><span>AI execution</span></div><div class="metric"><strong id="gate">—</strong><span>Execution gate</span></div>
</div></section>
<section class="panel"><b>Release gate ledger</b><p class="note" style="margin:10px 0">The release ledger is intentionally unapproved. Source control, founder MFA, authenticated tenant-isolation tests, a complete workforce runtime, watchdog operations, backup/restore and legal review remain separate gates.</p><div class="grid">
<div class="metric"><strong>10</strong><span>Release gates defined</span></div><div class="metric"><strong>0</strong><span>Founder approvals recorded</span></div><div class="metric"><strong>OFF</strong><span>AI execution flag</span></div><div class="metric"><strong>R0</strong><span>Incremental operating budget</span></div>
</div></section>
<div class="foot">EHOS · ZAR-first · free-tier-first · source-controlled release required · production readiness not asserted</div>
</main>
<script>
const ids=["edge","db","schema","rls","force","policy","policyGaps","entity","agents","rpcCatalog","rpc","fk","dml","audit","founder"];
function badge(id,label,kind){const e=document.getElementById(id);e.textContent=label;e.className="status "+(kind||"");}
function check(id,val){badge(id,val,val==="PASS"||val==="READY"?"pass":val==="NOT_CONFIGURED"?"warn":"fail");}
function set(id,v){document.getElementById(id).textContent=v;}
async function run(){const b=document.getElementById("run");b.disabled=true;b.textContent="TESTING DATABASE AND CONTROLS…";set("headline","Checking");badge("overall","RUNNING","warn");
try{const t=performance.now();const r=await fetch("/functions/v1/ehos-quickcheck",{cache:"no-store"});const d=await r.json();const c=d.database?.checks||{};
check("edge",d.checks?.edge_runtime||"FAIL");check("db",d.checks?.database_rpc||"FAIL");
for(const [id,key] of [["schema","schema"],["rls","rls"],["force","force_rls"],["policy","policy_coverage"],["policyGaps","policy_coverage"],["entity","entity_seed"],["agents","agent_seed"],["rpcCatalog","workflow_rpc_catalogue"],["rpc","rpc_boundary"],["fk","foreign_key_indexes"],["dml","direct_dml_boundary"],["audit","audit_chain"],["founder","founder_bootstrap"]])check(id,c[key]||"UNKNOWN");
set("global",c.global_pause===true?"ON":"OFF");set("integration",c.integration_pause===true?"ON":"OFF");set("ai",c.ai_execution_enabled===true?"ON":"OFF");set("gate",c.execution_gate||"UNKNOWN");set("latency",Math.round(performance.now()-t)+" ms");
const ok=r.ok&&d.ok===true;set("headline",ok?"FOUNDATION PASS":"CHECK FAILED");badge("overall",ok?"INFRASTRUCTURE PASS":"DEGRADED",ok?"pass":"fail");
set("summary",ok?"Live runtime, 31-table schema, forced RLS, policy coverage, write boundaries, workflow RPC catalogue, foreign-key indexes and audit chain passed. Founder and production gates remain separately locked.":(d.error||d.status||"One or more assurance checks failed."));
}catch(e){set("headline","UNAVAILABLE");badge("overall","FAILED","fail");set("summary",String(e));}
finally{b.disabled=false;b.textContent="RUN FULL QUICKCHECK";}}
document.getElementById("run").addEventListener("click",run);run();
</script></body></html>`;
Deno.serve((req:Request)=>{
 if(req.method==="OPTIONS") return new Response(null,{status:204,headers:{"Access-Control-Allow-Origin":"*","Access-Control-Allow-Methods":"GET, HEAD, OPTIONS"}});
 if(req.method!=="GET"&&req.method!=="HEAD") return Response.json({ok:false,error:"METHOD_NOT_ALLOWED"},{status:405,headers:{"Allow":"GET, HEAD, OPTIONS"}});
 return new Response(req.method==="HEAD"?null:HTML,{status:200,headers:{
 "Content-Type":"text/html; charset=utf-8","Cache-Control":"no-store","X-Content-Type-Options":"nosniff",
 "Content-Security-Policy":"default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; connect-src 'self'; base-uri 'none'; frame-ancestors 'none'",
 "Access-Control-Allow-Origin":"*"
 }});
});