CREATE OR REPLACE FUNCTION app_provision_evaluation_defaults(p_workspace_id uuid, p_school_id uuid)
RETURNS void
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
DECLARE
v_template_id uuid;
v_standard_scale jsonb := '[
{"value":0,"labelTh":"ไม่ผ่าน","labelEn":"Not passed"},
{"value":1,"labelTh":"ผ่าน","labelEn":"Passed"},
{"value":2,"labelTh":"ดี","labelEn":"Good"},
{"value":3,"labelTh":"ดีเยี่ยม","labelEn":"Excellent"}
]'::jsonb;
v_competency_scale jsonb := '[
{"value":0,"labelTh":"ปรับปรุง","labelEn":"Needs improvement"},
{"value":1,"labelTh":"พอใช้","labelEn":"Fair"},
{"value":2,"labelTh":"ดี","labelEn":"Good"},
{"value":3,"labelTh":"ดีเยี่ยม","labelEn":"Excellent"}
]'::jsonb;
BEGIN
IF num_nonnulls(p_workspace_id, p_school_id) <> 1 THEN
RAISE EXCEPTION USING ERRCODE = '22023', MESSAGE = 'evaluation_owner_scope_invalid';
END IF;
IF NOT EXISTS (
SELECT 1 FROM evaluation_profile
WHERE workspace_id IS NOT DISTINCT FROM p_workspace_id
AND school_id IS NOT DISTINCT FROM p_school_id
) THEN
INSERT INTO evaluation_profile(workspace_id, school_id, curriculum_code, allow_teacher_override)
VALUES (p_workspace_id, p_school_id, 'core_2551', p_workspace_id IS NOT NULL);
END IF;
v_template_id := NULL;
INSERT INTO evaluation_template(
workspace_id, school_id, kind, name_th, name_en, curriculum_code,
scale, aggregation_method, aggregation_config, tie_break_rule
)
SELECT p_workspace_id, p_school_id, 'characteristics',
'คุณลักษณะอันพึงประสงค์', 'Desirable characteristics', 'core_2551',
v_standard_scale, 'mode', '{}'::jsonb, 'lower'
WHERE NOT EXISTS (
SELECT 1 FROM evaluation_template
WHERE workspace_id IS NOT DISTINCT FROM p_workspace_id
AND school_id IS NOT DISTINCT FROM p_school_id
AND kind = 'characteristics' AND is_active
)
RETURNING id INTO v_template_id;
IF v_template_id IS NOT NULL THEN
INSERT INTO evaluation_template_item(template_id, stable_key, grade_band, title_th, title_en, position) VALUES
(v_template_id, 'char_01', 'all', 'รักชาติ ศาสน์ กษัตริย์', 'Love of nation, religion and monarchy', 1),
(v_template_id, 'char_02', 'all', 'ซื่อสัตย์สุจริต', 'Honesty and integrity', 2),
(v_template_id, 'char_03', 'all', 'มีวินัย', 'Discipline', 3),
(v_template_id, 'char_04', 'all', 'ใฝ่เรียนรู้', 'Commitment to learning', 4),
(v_template_id, 'char_05', 'all', 'อยู่อย่างพอเพียง', 'Sufficiency living', 5),
(v_template_id, 'char_06', 'all', 'มุ่งมั่นในการทำงาน', 'Dedication to work', 6),
(v_template_id, 'char_07', 'all', 'รักความเป็นไทย', 'Cherishing Thai identity', 7),
(v_template_id, 'char_08', 'all', 'มีจิตสาธารณะ', 'Public mindedness', 8);
END IF;
v_template_id := NULL;
INSERT INTO evaluation_template(
workspace_id, school_id, kind, name_th, name_en, curriculum_code,
scale, aggregation_method, aggregation_config, tie_break_rule
)
SELECT p_workspace_id, p_school_id, 'reading_thinking_writing',
'การอ่าน คิดวิเคราะห์ และเขียน', 'Reading, analytical thinking and writing', 'core_2551',
v_standard_scale, 'mode', '{}'::jsonb, 'lower'
WHERE NOT EXISTS (
SELECT 1 FROM evaluation_template
WHERE workspace_id IS NOT DISTINCT FROM p_workspace_id
AND school_id IS NOT DISTINCT FROM p_school_id
AND kind = 'reading_thinking_writing' AND is_active
)
RETURNING id INTO v_template_id;
IF v_template_id IS NOT NULL THEN
INSERT INTO evaluation_template_item(template_id, stable_key, grade_band, title_th, position) VALUES
(v_template_id, 'rtw_01', 'p1_3', 'สามารถอ่านและหาประสบการณ์จากสื่อที่หลากหลาย', 1),
(v_template_id, 'rtw_02', 'p1_3', 'สามารถจับประเด็นสำคัญ ข้อเท็จจริง ความคิดเห็นเรื่องที่อ่าน', 2),
(v_template_id, 'rtw_03', 'p1_3', 'สามารถเปรียบเทียบแง่มุมต่าง ๆ เช่น ข้อดี ข้อเสีย ประโยชน์ โทษ และความเหมาะสม', 3),
(v_template_id, 'rtw_04', 'p1_3', 'สามารถแสดงความคิดเห็นต่อเรื่องที่อ่าน โดยมีเหตุผลประกอบ', 4),
(v_template_id, 'rtw_05', 'p1_3', 'สามารถถ่ายทอดความคิดเห็น ความรู้สึกจากเรื่องที่อ่านโดยการเขียน', 5),
(v_template_id, 'rtw_01', 'p4_6', 'สามารถอ่านเพื่อหาข้อมูลสารสนเทศ เสริมประสบการณ์จากสื่อประเภทต่าง ๆ', 1),
(v_template_id, 'rtw_02', 'p4_6', 'สามารถจับประเด็นสำคัญ เปรียบเทียบ เชื่อมโยงความเป็นเหตุเป็นผลจากเรื่องที่อ่าน', 2),
(v_template_id, 'rtw_03', 'p4_6', 'สามารถเชื่อมโยงความสัมพันธ์ของเรื่องราว เหตุการณ์ของเรื่องที่อ่าน', 3),
(v_template_id, 'rtw_04', 'p4_6', 'สามารถแสดงความคิดเห็นต่อเรื่องที่อ่านโดยมีเหตุผลสนับสนุน', 4),
(v_template_id, 'rtw_05', 'p4_6', 'สามารถถ่ายทอดความเข้าใจ ความคิดเห็น คุณค่าจากเรื่องที่อ่านโดยการเขียน', 5),
(v_template_id, 'rtw_01', 'm1_3', 'สามารถคัดสรรสื่อเพื่อหาข้อมูลตามวัตถุประสงค์ สร้างความเข้าใจและประยุกต์ใช้ความรู้จากการอ่าน', 1),
(v_template_id, 'rtw_02', 'm1_3', 'สามารถจับประเด็นสำคัญและประเด็นสนับสนุน โต้แย้ง', 2),
(v_template_id, 'rtw_03', 'm1_3', 'สามารถวิเคราะห์ วิจารณ์ความสมเหตุสมผล ความน่าเชื่อถือ ลำดับความ และความเป็นไปได้ของเรื่องที่อ่าน', 3),
(v_template_id, 'rtw_04', 'm1_3', 'สามารถสรุปคุณค่า แนวคิด แง่คิดที่ได้จากการอ่าน', 4),
(v_template_id, 'rtw_05', 'm1_3', 'สามารถสรุป อภิปราย ขยายความ แสดงความคิดเห็น โต้แย้ง สนับสนุน และโน้มน้าวโดยการเขียน', 5),
(v_template_id, 'rtw_01', 'm4_6', 'สามารถอ่านเพื่อการศึกษา ค้นคว้า เพิ่มพูนความรู้ ประสบการณ์ และประยุกต์ใช้ในชีวิตประจำวัน', 1),
(v_template_id, 'rtw_02', 'm4_6', 'สามารถจับประเด็นสำคัญ ลำดับเหตุการณ์จากการอ่านสื่อที่มีความซับซ้อน', 2),
(v_template_id, 'rtw_03', 'm4_6', 'สามารถวิเคราะห์สิ่งที่ผู้เขียนต้องการสื่อสาร วิพากษ์ และให้ข้อเสนอแนะในแง่มุมต่าง ๆ', 3),
(v_template_id, 'rtw_04', 'm4_6', 'สามารถประเมินความน่าเชื่อถือ คุณค่า แนวคิดที่ได้จากสิ่งที่อ่านอย่างหลากหลาย', 4),
(v_template_id, 'rtw_05', 'm4_6', 'สามารถเขียนแสดงความคิดเห็น โต้แย้ง สรุป โดยมีข้อมูลสนับสนุนอย่างเพียงพอและสมเหตุสมผล', 5);
END IF;
v_template_id := NULL;
INSERT INTO evaluation_template(
workspace_id, school_id, kind, name_th, name_en, curriculum_code,
scale, aggregation_method, aggregation_config, tie_break_rule
)
SELECT p_workspace_id, p_school_id, 'competencies',
'สมรรถนะสำคัญของผู้เรียน', 'Key learner competencies', 'core_2551',
v_competency_scale, 'mode', '{}'::jsonb, 'lower'
WHERE NOT EXISTS (
SELECT 1 FROM evaluation_template
WHERE workspace_id IS NOT DISTINCT FROM p_workspace_id
AND school_id IS NOT DISTINCT FROM p_school_id
AND kind = 'competencies' AND is_active
)
RETURNING id INTO v_template_id;
IF v_template_id IS NOT NULL THEN
INSERT INTO evaluation_template_item(template_id, stable_key, grade_band, title_th, title_en, position) VALUES
(v_template_id, 'comp_01', 'all', 'ความสามารถในการสื่อสาร', 'Communication', 1),
(v_template_id, 'comp_02', 'all', 'ความสามารถในการคิด', 'Thinking', 2),
(v_template_id, 'comp_03', 'all', 'ความสามารถในการแก้ปัญหา', 'Problem solving', 3),
(v_template_id, 'comp_04', 'all', 'ความสามารถในการใช้ทักษะชีวิต', 'Life skills', 4),
(v_template_id, 'comp_05', 'all', 'ความสามารถในการใช้เทคโนโลยี', 'Technology use', 5);
END IF;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_provision_evaluation_defaults(uuid, uuid) FROM PUBLIC;
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_provision_workspace_evaluation_defaults()
RETURNS trigger LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
BEGIN
PERFORM app_provision_evaluation_defaults(NEW.id, NULL);
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_provision_workspace_evaluation_defaults() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER workspace_provision_evaluation_defaults
AFTER INSERT ON workspace FOR EACH ROW EXECUTE FUNCTION app_provision_workspace_evaluation_defaults();
--> statement-breakpoint
CREATE OR REPLACE FUNCTION app_provision_school_evaluation_defaults()
RETURNS trigger LANGUAGE plpgsql SET search_path = public, pg_temp AS $$
BEGIN
PERFORM app_provision_evaluation_defaults(NULL, NEW.id);
RETURN NEW;
END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_provision_school_evaluation_defaults() FROM PUBLIC;
--> statement-breakpoint
CREATE TRIGGER school_provision_evaluation_defaults
AFTER INSERT ON school FOR EACH ROW EXECUTE FUNCTION app_provision_school_evaluation_defaults();
--> statement-breakpoint
DO $$
DECLARE owner_row record;
BEGIN
FOR owner_row IN SELECT id FROM workspace LOOP
PERFORM app_provision_evaluation_defaults(owner_row.id, NULL);
END LOOP;
FOR owner_row IN SELECT id FROM school LOOP
PERFORM app_provision_evaluation_defaults(NULL, owner_row.id);
END LOOP;
END
$$;
