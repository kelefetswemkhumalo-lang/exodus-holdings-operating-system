const APP_ORIGIN = "https://exodus-holdings-operating-system.onrender.com";

function headers(origin: string | null): Record<string, string> {
  return {
    ...(origin === APP_ORIGIN ? { "Access-Control-Allow-Origin": APP_ORIGIN } : {}),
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

Deno.serve((request: Request) => {
  const origin = request.headers.get("Origin");
  if (origin && origin !== APP_ORIGIN) {
    return new Response(JSON.stringify({ ok: false, error: "ORIGIN_NOT_ALLOWED" }), {
      status: 403,
      headers: headers(null),
    });
  }
  if (request.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: headers(origin) });
  }
  return new Response(JSON.stringify({
    ok: false,
    status: "TEST_RETIRED",
    message: "The real-session tenant-isolation commissioning probe completed successfully and has been retired. See the EHOS engineering assurance record.",
  }), {
    status: 410,
    headers: headers(origin),
  });
});
