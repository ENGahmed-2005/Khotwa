export const site = { name: "خطوة", description: "مساحة عمل لمختصي ومعلمي التربية الخاصة لتنظيم التقييم وخطط الدعم والمتابعة." };
export const workflow = [
  { number: "١", title: "التقييم", description: "سجّل ما قرأه الطالب باستقلال ومتى احتاج إلى تلميح." },
  { number: "٢", title: "الخطة", description: "اختر هدفًا قابلًا للقياس، مثل قراءة أربع كلمات من خمس دون تلميح." },
  { number: "٣", title: "الجلسات", description: "قارن عدد الكلمات التي قرأها بنفسه في كل جلسة، مع توثيق نوع المساعدة." },
  { number: "٤", title: "التقرير", description: "راجع التقدّم مع الأسرة وحدّد الكلمات التي تحتاج إلى تدريب إضافي." },
];
export const dashboardUrl = process.env.NEXT_PUBLIC_DASHBOARD_URL ?? "";
