-- 2026-11-28 (طلب المالك): «حاضر» مفتوح للجميع الآن (open_access = on)، فليكن بكل الخدمات للجميع، حتى من قُيّد اشتراكه
-- ببعض الخدمات من قبل. كان غير المشترك يأخذ الخمس كلها والمشترك المقيّد («تحضير فقط»، «واجبات فقط»…) يبقى على قيده.
-- القاعدة: ما دام «الفتح المؤقت» يعمل تُقرأ خدمات كل اشتراك «all». لا يُغيَّر أي صف: قيم service في subscriptions وname_subs
-- تبقى كما سجّلها المدير، وتعود تعمل بنفسها حين يُغلق الفتح المؤقت (الإعدادات ← «فتح مؤقت بلا تفعيل» ← إيقاف).
create or replace function public.sub_service(p_uid uuid, p_package text, p_term smallint) returns text
language sql stable security definer set search_path = public as $$
  select case when public.open_access() then 'all' else public.svc_norm(string_agg(s.service, ',')) end
  from public.subscriptions s join public.terms t on t.id = s.term_id
  where s.user_id = p_uid and s.package_id = p_package and t.term = p_term and not s.revoked and public.today_muscat() <= t.ends_on
$$;
revoke execute on function public.sub_service(uuid, text, smallint) from public, anon, authenticated;

-- ext_me يخبر «حاضر» بخدمات كل مادة: يُعدَّل النص القائم في القاعدة كما هو
do $$
declare d text; n text;
  v_old text := $q$'service', s.service)$q$;
  v_new text := $q$'service', case when public.open_access() then 'all' else s.service end)$q$;
begin
  select pg_get_functiondef(p.oid) into d from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = 'ext_me';
  if d is null then raise exception 'ext_me غير موجودة'; end if;
  if position(v_new in d) > 0 then return; end if;
  n := replace(d, v_old, v_new);
  if n = d then raise exception 'لم يُعثر على موضع الخدمة في ext_me'; end if;
  execute n;
end $$;
