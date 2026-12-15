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
   - `0013_open_publishing.sql`
2. من Authentication → URL Configuration أضف:
   - Site URL: رابط موقع Vercel النهائي.
   - Redirect URL: `https://YOUR-DOMAIN/auth/callback`
3. فعّل Google وFacebook وGitHub من Authentication → Sign In / Providers، وأدخل مفاتيح OAuth الخاصة بكل مزود.
4. لا تضع Service Role Key في المتصفح أو في متغير يبدأ بـ `NEXT_PUBLIC_`.

## طريقة النشر
- أي عضو مسجل يستطيع رفع كتاب ونشره مباشرة.
- لا توجد لوحة إدارة أو موافقة ناشر قبل النشر.
- الناشر مسؤول عن امتلاك حقوق المحتوى أو الحصول على إذن نشره.
- يمكن لمسؤول المشروع توثيق الحسابات من خلال أدوات قاعدة البيانات الموثوقة فقط، دون لوحة إدارة عامة.
