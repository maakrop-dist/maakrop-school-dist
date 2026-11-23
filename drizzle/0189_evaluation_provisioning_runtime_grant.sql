DO $$
BEGIN
IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'neon_service') THEN
GRANT EXECUTE ON FUNCTION public.app_provision_evaluation_defaults(uuid, uuid) TO neon_service;
END IF;
END
$$;
