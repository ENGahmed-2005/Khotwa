export const site = { name: "خطوة", description: "مساحة عمل لمختصي ومعلمي التربية الخاصة لتنظيم التقييم وخطط الدعم والمتابعة." };
export const workflow = [
  { number: "١", title: "التقييم", description: "وثّق ما يتقنه الطالب وما يحتاج إلى دعم." },
  { number: "٢", title: "الخطة", description: "حدّد هدفًا قابلًا للقياس ومعيارًا لإتقانه." },
  { number: "٣", title: "الجلسات", description: "سجّل المحاولات الصحيحة ومستوى المساعدة." },
  { number: "٤", title: "التقرير", description: "لخّص التقدّم نحو الهدف وحدّد ما يحتاج إلى متابعة." },
];
export const dashboardUrl = process.env.NEXT_PUBLIC_DASHBOARD_URL ?? "";
