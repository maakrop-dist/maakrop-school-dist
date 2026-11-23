ALTER TABLE "auth_jwks" ADD COLUMN IF NOT EXISTS "alg" text;
ALTER TABLE "auth_jwks" ADD COLUMN IF NOT EXISTS "crv" text;
