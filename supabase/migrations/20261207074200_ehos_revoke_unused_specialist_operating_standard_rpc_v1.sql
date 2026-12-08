-- Retire an unused public RPC until a separately reviewed product/API consumer exists.
-- The private operating-standard payload remains stored and source-controlled.
-- The function owner (postgres) retains execution; API roles do not.
REVOKE EXECUTE ON FUNCTION public.ehos_get_specialist_operating_standard()
  FROM PUBLIC, anon, authenticated;
