const HTML = `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="theme-color" content="#091221">
<title>EHOS | Public Health</title>
<style>
:root{color-scheme:dark;--bg:#08111f;--panel:#111d30;--line:#293b56;--muted:#a9b8cc;--text:#f3f6fb;--gold:#d9b66f;--green:#42d6a5;--red:#ff7d83;--amber:#f0c36b}
*{box-sizing:border-box}body{margin:0;min-height:100vh;background:radial-gradient(ellipse at 50% -10%,#213752 0,#08111f 58%);color:var(--text);font:15px/1.55 system-ui,-apple-system,Segoe UI,sans-serif;display:grid;place-items:center;padding:22px}
main{width:min(100%,680px)}.brand{color:var(--gold);font-size:11px;font-weight:850;letter-spacing:.22em}.panel{margin-top:16px;background:rgba(17,29,48,.96);border:1px solid var(--line);border-radius:18px;padding:clamp(20px,5vw,34px);box-shadow:0 18px 60px #0005}
h1{font-size:clamp(28px,6vw,42px);line-height:1.08;margin:8px 0 9px}.muted{color:var(--muted);font-size:13px}.status{display:flex;align-items:center;gap:12px;margin:22px 0 12px;padding:16px;border:1px solid var(--line);border-radius:13px;background:#0b1728}
.dot{width:11px;height:11px;border-radius:50%;background:var(--amber);box-shadow:0 0 0 5px #f0c36b22;flex:0 0 auto}.status.good .dot{background:var(--green);box-shadow:0 0 0 5px #42d6a522}.status.bad .dot{background:var(--red);box-shadow:0 0 0 5px #ff7d8322}
.status strong{display:block;font-size:16px}.status small{display:block;color:var(--muted);font-size:11px;margin-top:2px}
button{width:100%;padding:13px;border:1px solid #d9b66f;border-radius:10px;background:var(--gold);color:#151923;font-weight:850;font-size:14px;cursor:pointer}button:disabled{opacity:.55;cursor:wait}
.notice{border-left:3px solid var(--gold);padding:5px 0 5px 12px;margin:18px 0 0;color:var(--muted);font-size:12px}.foot{color:var(--muted);font-size:10px;text-align:center;margin-top:17px}
</style>
</head>
<body>
<main>
<div class="brand">EXODUS HOLDINGS GROUP · EHOS</div>
<section class="panel">
<h1>Public health signal</h1>
<p class="muted">A deliberately limited service-availability indicator.</p>
<div class="status" id="status">
<span class="dot"></span><div><strong id="headline">Checking service health…</strong><small id="detail">Requesting the minimal public health signal.</small></div>
</div>
<button id="refresh" type="button">Refresh health signal</button>
<div class="notice">This page does not expose company or user counts, audit details, internal diagnostics or execution controls. A healthy signal is not proof of security certification or permission to release operational workflows.</div>
</section>
<div class="foot">EHOS · Public endpoint · Read-only · No operational controls exposed</div>
</main>
<script>
const statusNode=document.getElementById("status");
const headline=document.getElementById("headline");
const detail=document.getElementById("detail");
const button=document.getElementById("refresh");
async function refresh(){
  button.disabled=true;button.textContent="Checking…";
  statusNode.className="status";headline.textContent="Checking service health…";detail.textContent="Requesting the minimal public health signal.";
  try{
    const response=await fetch("/functions/v1/ehos-quickcheck",{cache:"no-store"});
    const data=await response.json();
    const ok=response.ok&&data?.ok===true;
    statusNode.className="status "+(ok?"good":"bad");
    headline.textContent=ok?"FOUNDATION HEALTHY":"HEALTH CHECK DEGRADED";
    detail.textContent=ok?"Minimal health signal passed. Operational release remains separately controlled.":"The public health signal is unavailable or degraded. No internal diagnostic data is disclosed.";
  }catch{
    statusNode.className="status bad";
    headline.textContent="HEALTH CHECK UNAVAILABLE";
    detail.textContent="The service could not return a public health signal.";
  }finally{button.disabled=false;button.textContent="Refresh health signal";}
}
button.addEventListener("click",refresh);
refresh();
</script>
</body>
</html>`;

Deno.serve((req: Request) => {
  const headers = {
    "Content-Type": "text/html; charset=utf-8",
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff",
    "X-Frame-Options": "DENY",
    "Referrer-Policy": "no-referrer",
    "Permissions-Policy": "camera=(), microphone=(), geolocation=()",
    "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "GET, HEAD, OPTIONS",
  };
  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers });
  if (req.method !== "GET" && req.method !== "HEAD") {
    return Response.json({ ok: false, error: "METHOD_NOT_ALLOWED" }, {
      status: 405,
      headers: { ...headers, "Content-Type": "application/json; charset=utf-8", "Allow": "GET, HEAD, OPTIONS" },
    });
  }
  return new Response(req.method === "HEAD" ? null : HTML, { status: 200, headers });
});
