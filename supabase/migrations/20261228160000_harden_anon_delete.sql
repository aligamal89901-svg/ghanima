-- تأمين عاجل دون كسر التطبيق الحالي (2026-12-28)
-- الفحص الفعلي: 22 جدولاً في public، منها 12 بلا RLS و10 بسياسات true مفتوحة،
-- وكان anon/authenticated يملكان SELECT/INSERT/UPDATE/DELETE على كل الجداول.
-- التطبيق الحالي لا يستخدم Supabase Auth ولا يحذف إلا من family_cart_items وquotes وقوائم التسوق،
-- ولا يحذف/يعدّل ملفات Storage؛ لذا نسحب الحذف المدمّر فقط ونبقي القراءة/الإدخال/التحديث
-- مؤقتاً حتى تُنقل الإدارة إلى Auth/Edge Functions ثم تُشدّد سياسات RLS بالكامل.

revoke delete, truncate, references, trigger
  on all tables in schema public
  from anon, authenticated;

grant delete on public.family_cart_items, public.quotes, public.shopping_lists, public.shopping_list_items
  to anon, authenticated;

-- منع حذف/استبدال صور المتجر والملاحظات الصوتية من الضيف
-- (تبقى سياسات القراءة والرفع كما هي، ويبقى الحذف متاحاً من لوحة Supabase/service_role)
drop policy if exists "anon delete store-images" on storage.objects;
drop policy if exists "anon update store-images" on storage.objects;
drop policy if exists "public delete voice-notes" on storage.objects;
drop policy if exists "public update voice-notes" on storage.objects;

-- جداول مستقبلية تنشئها لوحة التحكم لا ترث صلاحية الحذف تلقائياً
alter default privileges for role postgres in schema public
  revoke delete, truncate, references, trigger on tables from anon, authenticated;
