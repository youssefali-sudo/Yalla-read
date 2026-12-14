# Yalla Read


<img width="735" height="903" alt="1000067381" src="https://github.com/user-attachments/assets/f1406a78-7aba-49b8-a240-a7dcade1dcc6" />
منصة عربية للمكتبة الرقمية ومجتمع القراء والناشرين.

## ما يتضمنه المشروع

- واجهة مكتبة عامة مع البحث والتصنيفات وتفاصيل الكتب.
- تسجيل دخول OAuth عبر Google وFacebook وGitHub فقط.
- لوحة قارئ، ملف شخصي وصورة حساب، مفضلة، قنوات ومحادثات مباشرة.
- قارئ ملفات PDF، وطلبات وصول يدوية للكتب المدفوعة.
- طلبات ناشرين ومراجعة إدارية للكتب والناشرين والتوثيق وطلبات الشراء.
- 3 كتب مجانية شهريًا للناشر المعتمد؛ Premium يفتح النشر غير المحدود.
- Premium مجاني عبر 100 دعوة تسجيل جديدة مؤهلة، دون أي مدفوعات.
- خلفيات مخصصة للقنوات للمستخدمين الحاصلين على Premium.
- Supabase RLS وسياسات تخزين خاصة للكتب.

## التقنيات

- Next.js 15 / React 19 / TypeScript
- Supabase Auth, PostgreSQL, Storage, Realtime
- Vercel

## متغيرات البيئة

انسخ `.env.example` إلى `.env.local` محليًا، أو أضف القيم في Vercel:

- `NEXT_PUBLIC_SUPABASE_URL`
- `NEXT_PUBLIC_SUPABASE_ANON_KEY` (يمكن استخدام Supabase publishable key)

لا تضع Service Role Key في المتصفح أو في متغير يبدأ بـ `NEXT_PUBLIC_`.

## إعداد Supabase قبل أول تشغيل

1. افتح Supabase → SQL Editor.
2. نفّذ ملفات `supabase/migrations` بالترتيب الرقمي من `0001` حتى `0011`، مرة واحدة لكل ملف.
3. اتبع `supabase/ADMIN_SETUP.md` لتعيين حساب المدير وتفعيل روابط OAuth.
4. فعّل Google وFacebook وGitHub من Authentication → Sign In / Providers، وأضف رابط `/auth/callback` ضمن Redirect URLs.
5. تأكد أن Storage buckets وسياسات RLS تم إنشاؤها من ملفات SQL.

## تشغيل محلي

```bash
npm install
cp .env.example .env.local
npm run dev
```

## التحقق

```bash
npm run lint
npm run build
```

يعمل GitHub Actions على فحص build تلقائيًا عند كل push إلى main.

## ملاحظات الإطلاق

- واجهة القراءة الحالية تعرض PDF داخل المتصفح. EPUB يمكن رفعه، لكن يحتاج قارئ EPUB مخصص قبل اعتباره مدعومًا للقراءة داخل الموقع.
- طلبات الكتب المدفوعة تُدار يدويًا من الناشر أو المدير؛ لا يوجد بوابة دفع إلكترونية مدمجة.
- اعتماد الناشر ونشر الكتاب وتوثيق الحساب يتطلب حساب مدير مضبوطًا كما في دليل الإدارة.
- لا تفتح الوصول العام قبل تطبيق جميع migrations وإعداد مزودي OAuth.
- شعار Yalla Read الأصلي يجب استبدال علامة SVG المؤقتة في `public/yalla-read-mark.svg` بالملف الأصلي المعتمد.

