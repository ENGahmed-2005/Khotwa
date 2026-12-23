# صور الصفحة التعريفية

يقتصر الفيديو على خلفية المقدمة. بقية الصفحة صور ثابتة. المجلد العام هو public/media. لا تُنسخ مواد المونتاج الأصلية إلى الموقع.

| الملف | المصدر | المعالجة |
|---|---|---|
| reading-poster.webp وreading-720.webp وreading-480.webp | لقطة قراءة ثابتة موجودة سابقًا من [Pavel Danilyuk، Pexels](https://www.pexels.com/video/person-reading-a-book-3969600/) وفق [الترخيص](https://www.pexels.com/license/) | خلفية احتياطية بعروض 960 و720 و480 بكسل. يختار المتصفح موردًا واحدًا بأولوية عالية. |
| presenting.webp | مواد 21 ديسمبر، WhatsApp Image 2026-12-21 at 8.41.37 AM (2).jpeg | قصّ جانبي يستبعد الحضور ويحفظ اسم فريق الورشة على السبورة. |
| hall.webp | مواد 20 ديسمبر، independent/hall.jpg | لقطة واسعة مع طمس الوجوه وإبقاء السبورة. |
| handout.webp | مواد 21 ديسمبر، WhatsApp Image 2026-12-21 at 8.43.34 AM.jpeg | الاحتفاظ بأسماء فريق الإعداد على النشرة. |
| planning-notebook.webp | [Ann poan، Pexels](https://www.pexels.com/photo/opened-diary-with-pencil-placed-on-desk-5797898/) | خلفية زخرفية للأسئلة الشائعة. |

توجد المواد الأصلية تحت Documents/Codex في 2026-12-21/new-chat-2/work/raw و2026-12-20/new-chat/work/independent. صورتا المعرض وصورة المثال ثابتة بلا روابط أو أزرار تكبير. لم تتغير ملفات المونتاج.

## فيديو المقدمة

ملف reading-intro.mp4 مقتطف محلي من مصدر القراءة الموثّق أعلاه. يحتوي على 106 إطارات بمعدل 24 إطارًا في الثانية (4.42 ثانية)، بلا مسار صوتي. يعمل تلقائيًا ويتكرر مع إمكانية الإيقاف والاستئناف. تُعرض صورة WebP عند تعذّر التشغيل، ولا يُطلب الفيديو عند تفضيل تقليل الحركة أو عند إبلاغ المتصفح بتوفير البيانات. يستند اختيار المدة إلى [شرح W3C لمعيار 2.2.2](https://www.w3.org/WAI/WCAG22/Understanding/pause-stop-hide.html).

## مراجع التنفيذ

- [Nielsen Norman Group](https://www.nngroup.com/articles/homepage-design-principles/) لتقديم الفائدة والجمهور وزر الدخول في بداية الصفحة.
- [web.dev](https://web.dev/articles/optimize-lcp) لاكتشاف صورة البداية من HTML وتحميلها مبكرًا وتأجيل صور المعرض.
- [WAI](https://www.w3.org/WAI/tutorials/images/) للوصف البديل للصورة وتمييز المحتوى عن الزخرفة.
- [WCAG 2.2](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum) لتباين النصوص مع خلفياتها. يُعرض نص المقدمة فوق تدرج داكن ثابت.
