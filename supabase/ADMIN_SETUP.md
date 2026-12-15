# إعداد إدارة Yalla Read

1. شغّل ملفات SQL بالترتيب داخل Supabase SQL Editor:
   - `0001_initial_schema.sql`
   - `0002_security_entitlements.sql`
   - `0003_storage_favorites_channels.sql`
   - `0004_purchase_review.sql`
   - `0005_admin_moderation.sql`
   - `0006_admin_queue_access.sql`
   - `0007_channel_background_storage.sql`
   - `0008_referral_and_content_limits.sql`
   - `0009_profile_avatars.sql`
   - `0010_realtime_community.sql`
   - `0011_security_hardening.sql`
   - `0012_user_presence.sql`
2. من Authentication → Users، افتح حساب المالك، واضبط **app_metadata** إلى:
   `{"role":"admin"}`
   لا تضع الدور في user_metadata؛ المستخدم يستطيع تعديل بياناته بنفسه.
3. من Authentication → URL Configuration أضف:
   - Site URL: رابط موقع Vercel النهائي.
   - Redirect URL: `https://YOUR-DOMAIN/auth/callback`
4. فعّل Google وFacebook وGitHub من Authentication → Sign In / Providers، وأدخل مفاتيح OAuth الخاصة بكل مزود.
5. لا تضع Service Role Key في المتصفح أو في متغير يبدأ بـ `NEXT_PUBLIC_`.

## مهام الإدارة

- اعتماد ناشر: استدعاء `yalla_admin_approve_publisher(user_id, true)`.
- اعتماد كتاب: `yalla_admin_review_book(book_id, 'published', null)`.
- رفض كتاب: `yalla_admin_review_book(book_id, 'rejected', 'سبب الرفض')`.
- توثيق مستخدم: `yalla_admin_verify_user(user_id, true)`.
- إلغاء التوثيق: استدعاء الدالة نفسها مع `false`.

يمكن تنفيذ الدوال من SQL Editor بصلاحية المالك أو من جلسة حساب مدير موثوق.
