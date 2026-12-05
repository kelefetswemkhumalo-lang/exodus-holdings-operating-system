Deno.serve((req: Request) => {
  if (req.method !== "GET" && req.method !== "HEAD") {
    return Response.json(
      { ok:false, status:"FRONTEND_NOT_DEPLOYED", message:"EHOS frontend hosting is not commissioned. Authentication and execution remain disabled." },
      { status:405, headers:{ "Allow":"GET, HEAD", "Cache-Control":"no-store" } }
    );
  }
  return Response.json(
    {
      ok:false,
      system:"EXODUS HOLDINGS OPERATING SYSTEM",
      status:"FRONTEND_NOT_DEPLOYED",
      message:"The EHOS frontend is not yet deployed to a supported static web host. Do not enter credentials here. Backend database and governance foundation remain intact; all execution kill switches remain active.",
      next_gate:"CONNECT_GITHUB_REPOSITORY_AND_DEPLOY_FREE_STATIC_FRONTEND",
      execution:{global_pause:true,integration_pause:true,ai_execution_enabled:false,test_mode:true}
    },
    {
      status:503,
      headers:{
        "Cache-Control":"no-store",
        "X-Content-Type-Options":"nosniff",
        "Referrer-Policy":"no-referrer"
      }
    }
  );
});