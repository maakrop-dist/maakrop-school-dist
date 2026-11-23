CREATE UNIQUE INDEX "exam_import_response_checksum_uq"
ON "exam_import_batch" USING btree ("delivery_id", "kind", "checksum")
WHERE "delivery_id" IS NOT NULL AND "kind" = 'responses' AND "status" = 'committed';
