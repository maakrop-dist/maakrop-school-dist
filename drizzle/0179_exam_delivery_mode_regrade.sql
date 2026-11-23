ALTER TABLE "exam_delivery" ADD COLUMN "mode" text DEFAULT 'online' NOT NULL;
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD CONSTRAINT "exam_delivery_mode_ck"
CHECK ("mode" IN ('online', 'offline') AND ("mode" = 'online' OR ("public_token_hash" IS NULL
AND "public_token_sealed" IS NULL AND "allow_guest" = false AND "opens_at" IS NULL AND "closes_at" IS NULL)));
--> statement-breakpoint
CREATE FUNCTION exam_delivery_mode_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF NEW.mode IS DISTINCT FROM OLD.mode THEN RAISE EXCEPTION 'exam delivery mode is immutable'; END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER exam_delivery_mode_immutable BEFORE UPDATE ON exam_delivery
FOR EACH ROW EXECUTE FUNCTION exam_delivery_mode_guard();
--> statement-breakpoint
CREATE FUNCTION exam_attempt_mode_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF EXISTS (
SELECT 1 FROM exam_delivery d
WHERE d.id = NEW.delivery_id AND (d.mode = 'online') <> (NEW.source = 'online')
) THEN RAISE EXCEPTION 'exam attempt source does not match delivery mode'; END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER exam_attempt_mode_scope BEFORE INSERT OR UPDATE OF source, delivery_id ON exam_attempt
FOR EACH ROW EXECUTE FUNCTION exam_attempt_mode_guard();
--> statement-breakpoint
ALTER TABLE "exam_delivery" ADD COLUMN "key_revision_id" uuid REFERENCES "exam_revision"("id");
--> statement-breakpoint
CREATE FUNCTION exam_delivery_key_revision_guard() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
IF NEW.key_revision_id IS NOT NULL AND NOT EXISTS (
SELECT 1 FROM exam_revision r WHERE r.id = NEW.key_revision_id AND r.exam_id = NEW.exam_id
) THEN RAISE EXCEPTION 'exam delivery key revision mismatch'; END IF;
RETURN NEW;
END;
$$;
--> statement-breakpoint
CREATE TRIGGER exam_delivery_key_revision_scope BEFORE INSERT OR UPDATE OF key_revision_id ON exam_delivery
FOR EACH ROW EXECUTE FUNCTION exam_delivery_key_revision_guard();
