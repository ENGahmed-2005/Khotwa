# مكوّنات الصفحة التعريفية ومصادرها

الملفات أدناه من جذر `khotwa-site`. التصميم التحريري الحالي وتركيبته وألوانه وموتيف بطاقات القراءة خاصّة بـ«خطوة»؛ ليست لقطة من التطبيق ولا تعرض بيانات طالب. المكوّنات الموضّحة في الجدول تستعيد بعض البنى المجانية من Flowbite وقد عُدّلت جذريًا لملاءمة العربية. لا يوجد اعتماد على Flowbite JS، ولم يُستخدم شعار القالب أو صوره أو كود Pro.

| المكوّن | المصدر | موقع الاستخدام | التكييف الحالي |
|---|---|---|---|
| `MarketingNavbar` | [Flowbite: Default navbar](https://flowbite.com/docs/components/navbar/) | `src/components/landing/marketing-home.tsx` | علامة المشروع وروابط الأقسام؛ فتح القائمة بالـ HTML الأصلي بدل JavaScript. |
| `MarketingHero` و`ReadingComposition` | تصميم وتأليف أصليان لمشروع «خطوة» | الملف نفسه | النص الرئيسي وزر واحد، ورسم CSS لورق بطاقات القراءة بدل معاينة أو صورة من المنتج. |
| `WorkflowSection` | تصميم تحريري أصلي لمشروع «خطوة» | الملف نفسه | خطوات بخطوط فاصلة وأرقام بسيطة وبدون شبكة بطاقات؛ تستعمل محتوى `src/lib/site.ts` الموجود. |
| `MarketingFaq` | [Flowbite: FAQ as accordion](https://flowbite.com/blocks/marketing/faq/) و[Default accordion](https://flowbite.com/docs/components/accordion/) | الملف نفسه | صفوف أسئلة وأجوبة قابلة للفتح عبر `details/summary` الأصلي؛ النص والتنسيق محليان. |
| `MarketingFooter` | [Flowbite: Default footer](https://flowbite.com/docs/components/footer/) | الملف نفسه | شعار المشروع وروابط داخلية ونص يوضّح أن «خطوة» ليس للتشخيص. |
| `Brand` | شعار «خطوة» الأصلي من أصول المشروع | `src/components/shared/brand.tsx` + `public/brand/khotwa-logo.png` | يُعاد استخدامه في الرأس والتذييل. |
| الأيقونات | [React Icons – Feather set](https://react-icons.github.io/react-icons/icons/fi/) و[Feather license](https://github.com/feathericons/feather/blob/main/LICENSE) | `src/components/landing/marketing-home.tsx` | أيقونات زخرفية مستوردة من `react-icons/fi`. |
| التنسيق | CSS محلي لـ«خطوة» | `src/components/landing/marketing-home.module.css` | لوحة ألوان دافئة وتنسيق متجاوب وخصائص منطقية لـ RTL. |

## الترخيص والمصدر

[Flowbite license](https://flowbite.com/docs/getting-started/license/): Copyright (c) Themesberg (Bergside Inc.). أمثلة Flowbite المُصدرة تخضع لترخيص MIT. هذا الملف يوثّق إسناد الأمثلة المجانية المستخدمة.

```text
MIT License

Copyright (c) Themesberg (Bergside Inc.)

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in
all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
THE SOFTWARE.
```
