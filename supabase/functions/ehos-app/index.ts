Deno.serve((req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: { "Cache-Control": "no-store" } });
  }
  return Response.json(
    { ok: false, error: "LEGACY_ENDPOINT_RETIRED", message: "This legacy EHOS endpoint is retired. Use the Render Founder Gateway." },
    { status: 410, headers: { "Cache-Control": "no-store", "X-Content-Type-Options": "nosniff", "Referrer-Policy": "no-referrer" } }
  );
});