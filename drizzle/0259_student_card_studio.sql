CREATE TABLE IF NOT EXISTS "student_card_system_template" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"name" text NOT NULL CONSTRAINT "student_card_system_template_name_ck" CHECK (char_length(btrim("name")) BETWEEN 1 AND 120),
"description" text,
"category" text DEFAULT 'standard' NOT NULL CONSTRAINT "student_card_system_template_category_ck" CHECK ("category" IN ('standard', 'vertical', 'minimal', 'colorful', 'school')),
"status" text DEFAULT 'draft' NOT NULL CONSTRAINT "student_card_system_template_status_ck" CHECK ("status" IN ('draft', 'published', 'archived')),
"is_default" boolean DEFAULT false NOT NULL,
"sort_order" integer DEFAULT 0 NOT NULL,
"canvas" jsonb NOT NULL,
"spec" jsonb NOT NULL,
"thumbnail_s3_key" text,
"created_by" uuid REFERENCES "account"("id") ON DELETE SET NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "student_card_system_template_status_order_idx"
ON "student_card_system_template" ("status", "sort_order", "created_at");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "student_card_system_asset" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"label" text NOT NULL CONSTRAINT "student_card_system_asset_label_ck" CHECK (char_length(btrim("label")) BETWEEN 1 AND 100),
"object_key" text NOT NULL CONSTRAINT "student_card_system_asset_key_ck" CHECK ("object_key" ~ '^student-cards/system/[0-9a-f-]{36}\.(png|jpg|webp)$'),
"mime_type" text NOT NULL CONSTRAINT "student_card_system_asset_mime_ck" CHECK ("mime_type" IN ('image/png', 'image/jpeg', 'image/webp')),
"width" integer NOT NULL,
"height" integer NOT NULL,
"byte_size" integer NOT NULL CONSTRAINT "student_card_system_asset_size_ck" CHECK ("byte_size" BETWEEN 1 AND 8388608),
"created_by" uuid REFERENCES "account"("id") ON DELETE SET NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "student_card_system_asset_key_uq" UNIQUE ("object_key"),
CONSTRAINT "student_card_system_asset_dims_ck" CHECK ("width" BETWEEN 1 AND 8192 AND "height" BETWEEN 1 AND 8192)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "student_card_system_asset_created_idx"
ON "student_card_system_asset" ("created_at");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "student_card_template" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid REFERENCES "workspace"("id"),
"school_id" uuid REFERENCES "school"("id"),
"source_system_template_id" uuid REFERENCES "student_card_system_template"("id") ON DELETE SET NULL,
"name" text NOT NULL CONSTRAINT "student_card_template_name_ck" CHECK (char_length(btrim("name")) BETWEEN 1 AND 120),
"canvas" jsonb NOT NULL,
"spec" jsonb NOT NULL,
"thumbnail_s3_key" text,
"is_archived" boolean DEFAULT false NOT NULL,
"created_by" uuid REFERENCES "account"("id") ON DELETE SET NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "student_card_template_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "student_card_template_workspace_idx"
ON "student_card_template" ("workspace_id", "is_archived", "updated_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "student_card_template_school_idx"
ON "student_card_template" ("school_id", "is_archived", "updated_at");
--> statement-breakpoint
CREATE TABLE IF NOT EXISTS "student_card_asset" (
"id" uuid PRIMARY KEY DEFAULT uuidv7() NOT NULL,
"workspace_id" uuid REFERENCES "workspace"("id"),
"school_id" uuid REFERENCES "school"("id"),
"label" text NOT NULL CONSTRAINT "student_card_asset_label_ck" CHECK (char_length(btrim("label")) BETWEEN 1 AND 100),
"object_key" text NOT NULL CONSTRAINT "student_card_asset_key_ck" CHECK ("object_key" ~ '^student-cards/(workspace|school)/[0-9a-f-]{36}/[0-9a-f-]{36}\.(png|jpg|webp)$'),
"mime_type" text NOT NULL CONSTRAINT "student_card_asset_mime_ck" CHECK ("mime_type" IN ('image/png', 'image/jpeg', 'image/webp')),
"width" integer NOT NULL,
"height" integer NOT NULL,
"byte_size" integer NOT NULL CONSTRAINT "student_card_asset_size_ck" CHECK ("byte_size" BETWEEN 1 AND 8388608),
"created_by" uuid REFERENCES "account"("id") ON DELETE SET NULL,
"created_at" timestamp with time zone DEFAULT now() NOT NULL,
"updated_at" timestamp with time zone DEFAULT now() NOT NULL,
CONSTRAINT "student_card_asset_key_uq" UNIQUE ("object_key"),
CONSTRAINT "student_card_asset_scope_ck" CHECK (num_nonnulls("workspace_id", "school_id") = 1),
CONSTRAINT "student_card_asset_dims_ck" CHECK ("width" BETWEEN 1 AND 8192 AND "height" BETWEEN 1 AND 8192)
);
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "student_card_asset_workspace_idx"
ON "student_card_asset" ("workspace_id", "created_at");
--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "student_card_asset_school_idx"
ON "student_card_asset" ("school_id", "created_at");
--> statement-breakpoint
ALTER TABLE "student_card_system_template" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "student_card_system_template" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "student_card_system_asset" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "student_card_system_asset" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
REVOKE ALL ON public.student_card_system_template, public.student_card_system_asset FROM PUBLIC, app_rls;
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON public.student_card_system_template, public.student_card_system_asset TO maakrop_service;
--> statement-breakpoint
ALTER TABLE "student_card_template" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "student_card_template" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS student_card_template_workspace_owner ON public.student_card_template;
--> statement-breakpoint
CREATE POLICY student_card_template_workspace_owner ON public.student_card_template
FOR ALL TO app_rls
USING ("workspace_id" IN (SELECT app_owned_workspace_ids()) AND "school_id" IS NULL)
WITH CHECK ("workspace_id" IN (SELECT app_owned_workspace_ids()) AND "school_id" IS NULL);
--> statement-breakpoint
DROP POLICY IF EXISTS student_card_template_school_registrar ON public.student_card_template;
--> statement-breakpoint
CREATE POLICY student_card_template_school_registrar ON public.student_card_template
FOR ALL TO app_rls
USING ("school_id" IN (SELECT app_registrar_school_ids()) AND "workspace_id" IS NULL)
WITH CHECK ("school_id" IN (SELECT app_registrar_school_ids()) AND "workspace_id" IS NULL);
--> statement-breakpoint
DROP POLICY IF EXISTS student_card_template_school_teacher_read ON public.student_card_template;
--> statement-breakpoint
CREATE POLICY student_card_template_school_teacher_read ON public.student_card_template
FOR SELECT TO app_rls
USING ("school_id" IN (SELECT app_teacher_school_ids()) AND "workspace_id" IS NULL);
--> statement-breakpoint
DROP POLICY IF EXISTS school_host_restriction ON public.student_card_template;
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.student_card_template
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school("student_card_template"."school_id"))
WITH CHECK (app_host_allows_school("student_card_template"."school_id"));
--> statement-breakpoint
ALTER TABLE "student_card_asset" ENABLE ROW LEVEL SECURITY;
--> statement-breakpoint
ALTER TABLE "student_card_asset" FORCE ROW LEVEL SECURITY;
--> statement-breakpoint
DROP POLICY IF EXISTS student_card_asset_workspace_owner ON public.student_card_asset;
--> statement-breakpoint
CREATE POLICY student_card_asset_workspace_owner ON public.student_card_asset
FOR ALL TO app_rls
USING ("workspace_id" IN (SELECT app_owned_workspace_ids()) AND "school_id" IS NULL)
WITH CHECK ("workspace_id" IN (SELECT app_owned_workspace_ids()) AND "school_id" IS NULL);
--> statement-breakpoint
DROP POLICY IF EXISTS student_card_asset_school_registrar ON public.student_card_asset;
--> statement-breakpoint
CREATE POLICY student_card_asset_school_registrar ON public.student_card_asset
FOR ALL TO app_rls
USING ("school_id" IN (SELECT app_registrar_school_ids()) AND "workspace_id" IS NULL)
WITH CHECK ("school_id" IN (SELECT app_registrar_school_ids()) AND "workspace_id" IS NULL);
--> statement-breakpoint
DROP POLICY IF EXISTS student_card_asset_school_teacher_read ON public.student_card_asset;
--> statement-breakpoint
CREATE POLICY student_card_asset_school_teacher_read ON public.student_card_asset
FOR SELECT TO app_rls
USING ("school_id" IN (SELECT app_teacher_school_ids()) AND "workspace_id" IS NULL);
--> statement-breakpoint
DROP POLICY IF EXISTS school_host_restriction ON public.student_card_asset;
--> statement-breakpoint
CREATE POLICY school_host_restriction ON public.student_card_asset
AS RESTRICTIVE FOR ALL TO app_rls
USING (app_host_allows_school("student_card_asset"."school_id"))
WITH CHECK (app_host_allows_school("student_card_asset"."school_id"));
--> statement-breakpoint
GRANT SELECT, INSERT, UPDATE, DELETE ON public.student_card_template, public.student_card_asset TO app_rls, maakrop_service;
--> statement-breakpoint
INSERT INTO "feature_definition" ("key", "category", "value_type", "restriction_mode", "scopes", "sort_order")
VALUES ('student_cards.no_watermark', 'documents', 'state', 'watermark', '["personal", "school"]'::jsonb, 395)
ON CONFLICT ("key") DO NOTHING;
--> statement-breakpoint
INSERT INTO "plan_feature_entitlement" ("plan_key", "feature_id", "state")
SELECT profile.plan_key, fd.id, profile.state
FROM "feature_definition" fd
CROSS JOIN (
VALUES ('free', 'off'), ('teacher_pro', 'on'), ('teacher_pro_plus', 'on'), ('teacher_max', 'on'), ('school_annual', 'on')
) AS profile(plan_key, state)
WHERE fd.key = 'student_cards.no_watermark'
ON CONFLICT ("plan_key", "feature_id") DO NOTHING;
--> statement-breakpoint
INSERT INTO "school_subscription_feature_entitlement" ("subscription_id", "feature_id", "state")
SELECT existing.subscription_id, fd.id, 'on'
FROM (SELECT DISTINCT "subscription_id" FROM "school_subscription_feature_entitlement") AS existing
CROSS JOIN "feature_definition" fd
WHERE fd.key = 'student_cards.no_watermark'
ON CONFLICT ("subscription_id", "feature_id") DO NOTHING;
--> statement-breakpoint
INSERT INTO "student_card_system_template" ("id", "name", "description", "category", "status", "is_default", "sort_order", "canvas", "spec")
VALUES (
'019a0000-0097-7000-8000-000000000001',
'บัตรนักเรียนมาตรฐาน แนวนอน (แถบข้างน้ำเงิน)',
'ขนาดบัตร CR80 แนวนอน (85.6 × 53.98 มม.) แผงสีด้านซ้ายพร้อมรูปนักเรียน ข้อมูลครบ และ QR สแกนเช็กชื่อ',
'standard',
'published',
true,
10,
'{"unit":"mm","width":85.6,"height":53.98,"dpi":300,"cornerRadiusMm":3,"background":{"mode":"solid","color":"#ffffff","fit":"cover","opacity":1,"asset":null}}'::jsonb,
'{"version":1,"elements":[{"id":"left-panel","name":"แผงสีด้านซ้าย","type":"shape","shape":"rect","rect":{"x":0,"y":0,"w":0.36,"h":1},"fill":"#3b4fd8","borderRadiusMm":0},{"id":"top-accent","name":"แถบตกแต่งบน","type":"shape","shape":"rect","rect":{"x":0.36,"y":0,"w":0.64,"h":0.055},"fill":"#3b4fd8","borderRadiusMm":0},{"id":"student-photo","name":"รูปนักเรียน","type":"image","rect":{"x":0.065,"y":0.14,"w":0.23,"h":0.56},"source":{"kind":"studentPhoto","fallback":"initials","fallbackBg":"#e8edff","fallbackFg":"#3b4fd8"},"fit":"cover","alignX":"center","alignY":"top","zoom":1,"frameShape":"rounded","borderRadiusMm":2,"background":"#e8edff","border":{"color":"#ffffff","widthMm":0.8}},{"id":"role-badge","name":"ป้ายบทบาท","type":"text","rect":{"x":0.04,"y":0.76,"w":0.28,"h":0.14},"binding":{"kind":"static","text":"นักเรียน"},"style":{"font":"prompt","size":0.062,"weight":"bold","italic":false,"color":"#ffffff","alignH":"center","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"school-logo","name":"ตราโรงเรียน","type":"image","rect":{"x":0.4,"y":0.1,"w":0.1,"h":0.16},"source":{"kind":"schoolLogo"},"fit":"contain","alignX":"center","alignY":"center","zoom":1,"frameShape":"rect","borderRadiusMm":0,"background":"transparent"},{"id":"school-name","name":"ชื่อโรงเรียน","type":"text","rect":{"x":0.51,"y":0.1,"w":0.45,"h":0.1},"binding":{"kind":"context","field":"school"},"style":{"font":"prompt","size":0.068,"weight":"bold","italic":false,"color":"#3b4fd8","alignH":"left","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"card-subtitle","name":"หัวข้อบัตร","type":"text","rect":{"x":0.51,"y":0.195,"w":0.45,"h":0.07},"binding":{"kind":"static","text":"บัตรประจำตัวนักเรียน"},"style":{"font":"sarabun","size":0.048,"weight":"normal","italic":false,"color":"#64748b","alignH":"left","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"full-name","name":"ชื่อ-นามสกุล","type":"text","rect":{"x":0.4,"y":0.31,"w":0.56,"h":0.13},"binding":{"kind":"student","field":"fullName"},"style":{"font":"prompt","size":0.082,"weight":"bold","italic":false,"color":"#0f172a","alignH":"left","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"student-code","name":"รหัสนักเรียน","type":"text","rect":{"x":0.4,"y":0.48,"w":0.33,"h":0.11},"binding":{"kind":"template","pattern":"รหัส {displayKey}"},"style":{"font":"sarabun","size":0.065,"weight":"normal","italic":false,"color":"#334155","alignH":"left","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"room-and-number","name":"ห้องและเลขที่","type":"text","rect":{"x":0.4,"y":0.61,"w":0.33,"h":0.11},"binding":{"kind":"template","pattern":"ห้อง {classroom} · เลขที่ {enrollNumber}"},"style":{"font":"sarabun","size":0.065,"weight":"bold","italic":false,"color":"#1e293b","alignH":"left","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"academic-year","name":"ปีการศึกษา","type":"text","rect":{"x":0.4,"y":0.74,"w":0.33,"h":0.1},"binding":{"kind":"template","pattern":"ปีการศึกษา {academicYear}"},"style":{"font":"sarabun","size":0.055,"weight":"normal","italic":false,"color":"#64748b","alignH":"left","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"attendance-qr","name":"QR เช็กชื่อ","type":"qr","rect":{"x":0.75,"y":0.5,"w":0.21,"h":0.36},"fgColor":"#0f172a","bgColor":"#ffffff","quietZone":0.06,"borderRadiusMm":1.2,"border":{"color":"#e2e8f0","widthMm":0.25}}]}'::jsonb
)
ON CONFLICT ("id") DO NOTHING;
--> statement-breakpoint
INSERT INTO "student_card_system_template" ("id", "name", "description", "category", "status", "is_default", "sort_order", "canvas", "spec")
VALUES (
'019a0000-0097-7000-8000-000000000002',
'บัตรนักเรียนแนวตั้ง (คล้องคอ · CR80)',
'ขนาดบัตร CR80 แนวตั้ง (53.98 × 85.6 มม.) เหมาะสำหรับใส่ซองคล้องคอ มีแถบหัว ตราโรงเรียน รูปกลาง และ QR ด้านล่าง',
'vertical',
'published',
false,
20,
'{"unit":"mm","width":53.98,"height":85.6,"dpi":300,"cornerRadiusMm":3,"background":{"mode":"solid","color":"#ffffff","fit":"cover","opacity":1,"asset":null}}'::jsonb,
'{"version":1,"elements":[{"id":"header-bar","name":"แถบหัวบัตร","type":"shape","shape":"rect","rect":{"x":0,"y":0,"w":1,"h":0.22},"fill":"#0f766e","borderRadiusMm":0},{"id":"footer-bar","name":"แถบท้ายบัตร","type":"shape","shape":"rect","rect":{"x":0,"y":0.94,"w":1,"h":0.06},"fill":"#0f766e","borderRadiusMm":0},{"id":"school-logo","name":"ตราโรงเรียน","type":"image","rect":{"x":0.08,"y":0.035,"w":0.18,"h":0.11},"source":{"kind":"schoolLogo"},"fit":"contain","alignX":"center","alignY":"center","zoom":1,"frameShape":"rect","borderRadiusMm":0,"background":"transparent"},{"id":"school-name","name":"ชื่อโรงเรียน","type":"text","rect":{"x":0.28,"y":0.035,"w":0.65,"h":0.07},"binding":{"kind":"context","field":"school"},"style":{"font":"prompt","size":0.044,"weight":"bold","italic":false,"color":"#ffffff","alignH":"left","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"card-subtitle","name":"หัวข้อบัตร","type":"text","rect":{"x":0.28,"y":0.105,"w":0.65,"h":0.048},"binding":{"kind":"static","text":"บัตรประจำตัวนักเรียน"},"style":{"font":"sarabun","size":0.032,"weight":"normal","italic":false,"color":"#ccfbf1","alignH":"left","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"student-photo","name":"รูปนักเรียน","type":"image","rect":{"x":0.25,"y":0.17,"w":0.5,"h":0.34},"source":{"kind":"studentPhoto","fallback":"initials","fallbackBg":"#f0fdfa","fallbackFg":"#0f766e"},"fit":"cover","alignX":"center","alignY":"top","zoom":1,"frameShape":"rounded","borderRadiusMm":2.5,"background":"#f0fdfa","border":{"color":"#ffffff","widthMm":0.9}},{"id":"full-name","name":"ชื่อ-นามสกุล","type":"text","rect":{"x":0.07,"y":0.535,"w":0.86,"h":0.08},"binding":{"kind":"student","field":"fullName"},"style":{"font":"prompt","size":0.052,"weight":"bold","italic":false,"color":"#0f172a","alignH":"center","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"room-badge","name":"ห้องและเลขที่","type":"text","rect":{"x":0.15,"y":0.62,"w":0.7,"h":0.058},"binding":{"kind":"template","pattern":"{classroom} · เลขที่ {enrollNumber}"},"style":{"font":"prompt","size":0.038,"weight":"bold","italic":false,"color":"#0f766e","alignH":"center","alignV":"middle","lineHeight":1.15,"autoShrink":true,"fill":"#f0fdfa"}},{"id":"student-code","name":"รหัสนักเรียน","type":"text","rect":{"x":0.1,"y":0.688,"w":0.8,"h":0.048},"binding":{"kind":"template","pattern":"รหัส {displayKey}"},"style":{"font":"sarabun","size":0.036,"weight":"normal","italic":false,"color":"#475569","alignH":"center","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"attendance-qr","name":"QR เช็กชื่อ","type":"qr","rect":{"x":0.31,"y":0.745,"w":0.38,"h":0.18},"fgColor":"#0f172a","bgColor":"#ffffff","quietZone":0.06,"borderRadiusMm":1.2,"border":{"color":"#e2e8f0","widthMm":0.25}}]}'::jsonb
)
ON CONFLICT ("id") DO NOTHING;
--> statement-breakpoint
INSERT INTO "student_card_system_template" ("id", "name", "description", "category", "status", "is_default", "sort_order", "canvas", "spec")
VALUES (
'019a0000-0097-7000-8000-000000000003',
'บัตรนักเรียนแนวนอน (แถบหัวทันสมัย)',
'ขนาดบัตร CR80 แนวนอน แถบหัวสีกรมท่าพร้อมกรอบรูปวงกลมและแถบสแกนด้านล่าง',
'colorful',
'published',
false,
30,
'{"unit":"mm","width":85.6,"height":53.98,"dpi":300,"cornerRadiusMm":3,"background":{"mode":"solid","color":"#ffffff","fit":"cover","opacity":1,"asset":null}}'::jsonb,
'{"version":1,"elements":[{"id":"top-header","name":"แถบหัวบัตร","type":"shape","shape":"rect","rect":{"x":0,"y":0,"w":1,"h":0.31},"fill":"#1e3a8a","borderRadiusMm":0},{"id":"bottom-strip","name":"แถบล่าง","type":"shape","shape":"rect","rect":{"x":0,"y":0.89,"w":1,"h":0.11},"fill":"#172554","borderRadiusMm":0},{"id":"school-logo","name":"ตราโรงเรียน","type":"image","rect":{"x":0.04,"y":0.055,"w":0.11,"h":0.2},"source":{"kind":"schoolLogo"},"fit":"contain","alignX":"center","alignY":"center","zoom":1,"frameShape":"rect","borderRadiusMm":0,"background":"transparent"},{"id":"school-name","name":"ชื่อโรงเรียน","type":"text","rect":{"x":0.165,"y":0.055,"w":0.62,"h":0.12},"binding":{"kind":"context","field":"school"},"style":{"font":"prompt","size":0.072,"weight":"bold","italic":false,"color":"#ffffff","alignH":"left","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"card-subtitle","name":"หัวข้อบัตร","type":"text","rect":{"x":0.165,"y":0.17,"w":0.62,"h":0.09},"binding":{"kind":"static","text":"STUDENT ID CARD"},"style":{"font":"prompt","size":0.045,"weight":"normal","italic":false,"color":"#bfdbfe","alignH":"left","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"student-photo","name":"รูปนักเรียน","type":"image","rect":{"x":0.05,"y":0.35,"w":0.22,"h":0.48},"source":{"kind":"studentPhoto","fallback":"initials","fallbackBg":"#eff6ff","fallbackFg":"#1e3a8a"},"fit":"cover","alignX":"center","alignY":"top","zoom":1,"frameShape":"rounded","borderRadiusMm":2,"background":"#eff6ff","border":{"color":"#dbeafe","widthMm":0.5}},{"id":"full-name","name":"ชื่อ-นามสกุล","type":"text","rect":{"x":0.3,"y":0.37,"w":0.44,"h":0.14},"binding":{"kind":"student","field":"fullName"},"style":{"font":"prompt","size":0.078,"weight":"bold","italic":false,"color":"#0f172a","alignH":"left","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"student-info-1","name":"รหัสนักเรียน","type":"text","rect":{"x":0.3,"y":0.54,"w":0.44,"h":0.11},"binding":{"kind":"template","pattern":"รหัส: {displayKey}"},"style":{"font":"sarabun","size":0.064,"weight":"normal","italic":false,"color":"#334155","alignH":"left","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"student-info-2","name":"ห้องและเลขที่","type":"text","rect":{"x":0.3,"y":0.67,"w":0.44,"h":0.11},"binding":{"kind":"template","pattern":"ชั้น {classroom} · เลขที่ {enrollNumber}"},"style":{"font":"sarabun","size":0.064,"weight":"bold","italic":false,"color":"#1e3a8a","alignH":"left","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"attendance-qr","name":"QR เช็กชื่อ","type":"qr","rect":{"x":0.75,"y":0.38,"w":0.21,"h":0.42},"fgColor":"#0f172a","bgColor":"#ffffff","quietZone":0.05,"borderRadiusMm":1.2,"border":{"color":"#e2e8f0","widthMm":0.25}},{"id":"scan-hint","name":"ข้อความแถบล่าง","type":"text","rect":{"x":0.05,"y":0.895,"w":0.9,"h":0.1},"binding":{"kind":"static","text":"สแกน QR เพื่อเช็กชื่อและบันทึกคะแนน"},"style":{"font":"sarabun","size":0.048,"weight":"normal","italic":false,"color":"#ffffff","alignH":"left","alignV":"middle","lineHeight":1.15,"autoShrink":true}}]}'::jsonb
)
ON CONFLICT ("id") DO NOTHING;
--> statement-breakpoint
INSERT INTO "student_card_system_template" ("id", "name", "description", "category", "status", "is_default", "sort_order", "canvas", "spec")
VALUES (
'019a0000-0097-7000-8000-000000000004',
'การ์ด QR เช็กชื่อมินิมอล (จัตุรัส)',
'การ์ดจัตุรัส 70 × 70 มม. ประหยัดหมึก เน้น QR ขนาดใหญ่สแกนไว พร้อมชื่อและเลขที่ชัดเจน',
'minimal',
'published',
false,
40,
'{"unit":"mm","width":70,"height":70,"dpi":300,"cornerRadiusMm":3,"background":{"mode":"solid","color":"#ffffff","fit":"cover","opacity":1,"asset":null}}'::jsonb,
'{"version":1,"elements":[{"id":"frame-border","name":"กรอบการ์ด","type":"shape","shape":"rect","rect":{"x":0.03,"y":0.03,"w":0.94,"h":0.94},"fill":"transparent","borderRadiusMm":2.5,"border":{"color":"#cbd5e1","widthMm":0.35}},{"id":"attendance-qr","name":"QR เช็กชื่อ","type":"qr","rect":{"x":0.21,"y":0.08,"w":0.58,"h":0.58},"fgColor":"#0f172a","bgColor":"#ffffff","quietZone":0.05,"borderRadiusMm":1},{"id":"full-name","name":"ชื่อ-นามสกุล","type":"text","rect":{"x":0.07,"y":0.7,"w":0.86,"h":0.11},"binding":{"kind":"student","field":"fullName"},"style":{"font":"prompt","size":0.068,"weight":"bold","italic":false,"color":"#0f172a","alignH":"center","alignV":"middle","lineHeight":1.15,"autoShrink":true}},{"id":"meta-line","name":"เลขที่และห้อง","type":"text","rect":{"x":0.07,"y":0.81,"w":0.86,"h":0.09},"binding":{"kind":"template","pattern":"เลขที่ {enrollNumber} · {classroom} · {displayKey}"},"style":{"font":"sarabun","size":0.052,"weight":"normal","italic":false,"color":"#475569","alignH":"center","alignV":"middle","lineHeight":1.15,"autoShrink":true}}]}'::jsonb
)
ON CONFLICT ("id") DO NOTHING;
