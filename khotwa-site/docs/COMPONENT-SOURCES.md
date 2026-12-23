# مصادر مكوّنات موقع خطوة

**الصفحة التعريفية:** تصميم خطوة الخاص للعنوان وخلفية المقدمة ومسار العمل؛ استُخدمت مراجع Flowbite المجانية للتنقل والأسئلة والتذييل. **الدخول:** هيكل shadcn/ui مكيّف للعربية. **اللوحة:** TailAdmin React، مغلقة دون جلسة وتعرض البيانات من الـAPI فقط.

| المكوّن | المصدر الخارجي | مكانه في المشروع | ما الذي استُخدم؟ |
|---|---|---|---|
| Navbar | [Flowbite: Default Navbar](https://flowbite.com/docs/components/navbar/) | `khotwa-site/src/components/landing/marketing-home.tsx` → `MarketingNavbar` | هيكل التنقل، مع قائمة جوّال HTML أصلية. |
| اللوحة البصرية والعنوان | تصميم أصلي لموقع خطوة | `khotwa-site/src/components/landing/marketing-home.tsx` → `MarketingHero` و`WorkshopSection` | فيديو في المقدمة مع صورة بديلة متجاوبة ومعرض من ثلاث صور موثقة في MEDIA-SOURCES.md. |
| مسار العمل | تصميم أصلي لموقع خطوة | الملف نفسه → `WorkflowSection` | خطوات مرقّمة بدل بطاقات القالب. |
| الأسئلة الشائعة | [Flowbite: FAQ](https://flowbite.com/blocks/marketing/faq/) و[Accordion](https://flowbite.com/docs/components/accordion/) | الملف نفسه → `MarketingFaq` | شكل القائمة القابلة للفتح؛ التنفيذ بـ `details/summary` دون إضافات. |
| التذييل | [Flowbite: Default Footer](https://flowbite.com/docs/components/footer/) | الملف نفسه → `MarketingFooter` | توزيع الشعار وروابط الأقسام. |
| صفحة الدخول المقسّمة | [shadcn/ui: Login Blocks](https://ui.shadcn.com/blocks/login) → `login-02` | `khotwa-site/src/app/(auth)/login/page.tsx` و`login.module.css` | توزيع نموذج ولوحة جانبية؛ مع نموذج Axios الحالي، ليس تسجيل دخول شادكن الجاهز. |
| بطاقة النموذج | [shadcn/ui: Card](https://ui.shadcn.com/docs/components/base/card) | `khotwa-site/src/components/shared/card.tsx` | تكييف حاويات Card وCardHeader وCardContent؛ التنسيق محلي. |
| نموذج الدخول والحماية | كود خطوة المحلي | `khotwa-site/src/components/auth/sign-in-form.tsx` و`src/app/api/auth/` | الحقول والأخطاء وإدارة الجلسة خاصة بالمشروع وليست من قالب خارجي. |
| غلاف اللوحة والقائمة | [TailAdmin React](https://github.com/TailAdmin/free-react-tailwind-admin-dashboard) | `Khotwa-wep/src/components/layout/app-layout/` و`src/components/ui/sidebar.tsx` | استخدام غلاف TailAdmin الفعلي مع شعار خطوة وروابط اللوحة. |
| صفحات اللوحة المتصلة | تخطيط TailAdmin والمكوّنات الحالية، من المشروع نفسه | `Khotwa-wep/src/pages/main/dashboard/workspace/` | صفحات القراءة الأولية مخصّصة لخطوة؛ لا تنسخ صفحات تجارة إلكترونية. |
| الأيقونات | [Feather عبر React Icons](https://react-icons.github.io/react-icons/icons/fi/) | ملفات الواجهة التي تستورد `react-icons/fi` | أيقونات العرض والدخول. |
| الشعار | شعار خطوة الأصلي من ملفات المشروع | `khotwa-site/public/brand/khotwa-logo.png` و`Khotwa-wep/public/images/logo/khotwa-app-logo.png` | أصل محلي، **ليس** شعارًا من قالب. |

تفصيل قوالب التسويق وترخيص Flowbite محفوظ أيضًا في [مصادر مكوّنات التسويق](../src/components/landing/COMPONENT-SOURCES.md). مراجع الترخيص: [Flowbite](https://flowbite.com/docs/getting-started/license/)، [shadcn/ui](https://github.com/shadcn-ui/ui/blob/main/LICENSE.md)، [TailAdmin](https://github.com/TailAdmin/free-react-tailwind-admin-dashboard)، [Feather](https://github.com/feathericons/feather/blob/main/LICENSE).


## حالة الدخول
الموقع التعريفي عام. لوحة TailAdmin لوحة محمية بالجلسة وتعرض بيانات API فقط. أزيلت روابط ومسارات العرض غير المتصلة.

## التكوين التحريري للصفحة التعريفية

- [Linear](https://linear.app/) ألهم ترتيب الرسالة الأساسية قبل مراحل العمل الأربع، من تقييم الطالب إلى التقرير.
- [Notion](https://www.notion.com/) مرجع لمساحات الفصل بين العنوان والمثال والمعرض ولتركيز المقدمة على إجراء واحد.
- [Seesaw](https://seesaw.com/) مرجع للغة الصف والمعلّم في مثال القراءة بتلميح. المثال تعليمي افتراضي ولا يعرض بيانات طالب أو واجهة النظام.
- التنفيذ محلي في marketing-home.tsx وmarketing-home.module.css وreading-backdrop.tsx. الصور من مواد الورشة كما يوضح [سجل الوسائط](MEDIA-SOURCES.md). لا تُحمّل الصفحة ملفات من المواقع المرجعية.
