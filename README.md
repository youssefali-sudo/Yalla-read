# Yalla Read

منصة مكتبة رقمية ومجتمع للقراء والناشرين.

## التشغيل

```bash
npm install
cp .env.example .env.local
npm run dev
```

## التقنيات
- Next.js 15 + TypeScript
- Supabase Auth / Database / Storage
- Tailwind CSS

## تسجيل الدخول
Google وFacebook وGitHub عبر Supabase OAuth. أضف مفاتيح المشروع ومزودي OAuth من لوحة Supabase قبل تفعيل تسجيل الدخول.

## حالة النسخة
واجهة MVP أولية. بيانات الكتب المعروضة تجريبية، والشات والقنوات والناشر والدعوات تحتاج ربط قاعدة البيانات وسياسات RLS قبل الإطلاق العام.
