CREATE FUNCTION public.app_plan_classroom_directory_page(p_school uuid,p_after uuid,p_q text,p_ids uuid[],p_term uuid)
RETURNS TABLE(id uuid,term_id uuid,education_level text,grade_number integer,room_number integer,name text,term_label text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public,pg_temp AS $$
SELECT c.id,c.academic_term_id,c.education_level::text,c.grade_number,c.room_number,c.name,t.label
FROM classroom c JOIN academic_term t ON t.id=c.academic_term_id AND t.school_id=p_school
WHERE c.school_id=p_school AND app_plan_staff(p_school) AND app_host_allows_school(p_school)
AND coalesce(length(p_q),0)<=100 AND coalesce(cardinality(p_ids),0)<=100
AND (p_term IS NULL OR c.academic_term_id=p_term)
AND (p_ids IS NULL OR c.id=ANY(p_ids))
AND (p_after IS NULL OR c.id>p_after)
AND (coalesce(p_q,'')='' OR strpos(lower(concat_ws(' ',c.name,c.education_level::text,c.grade_number::text||'/'||c.room_number::text,t.label)),lower(p_q))>0)
ORDER BY c.id LIMIT CASE WHEN p_ids IS NULL THEN 51 ELSE 100 END
$$;
--> statement-breakpoint
REVOKE ALL ON FUNCTION app_plan_classroom_directory_page(uuid,uuid,text,uuid[],uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app_plan_classroom_directory_page(uuid,uuid,text,uuid[],uuid) TO app_rls,maakrop_service;
