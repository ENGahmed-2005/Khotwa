"use client";

import { useState } from "react";
import styles from "./marketing-home.module.css";

const examples = [
  {
    field: "القراءة",
    question: "كم كلمة يقرأ الطالب من دون تلميح؟",
    example: "قرأ ثلاث كلمات من خمس بمفرده، ثم أربعًا في الجلسة التالية. في «خطوة»، سجّل الكلمات التي قرأها باستقلال وتلك التي احتاج فيها إلى تلميح، لتختار ما ستراجعه معه.",
  },
  {
    field: "الكتابة",
    question: "هل يضع النقاط في مواضعها؟",
    example: "كتب الطالب شكل الحرف، لكنه احتاج إلى تذكير بوضع النقاط. في «خطوة»، حدّد كتابة الحرف بنقاطه هدفًا، وتابع المحاولات التي نجح فيها دون تذكير.",
  },
  {
    field: "الحساب",
    question: "كيف يصل الطالب إلى ناتج الجمع؟",
    example: "حلّ الطالب مسألة جمع باستخدام المكعّبات، وتردّد عند عرضها بالأرقام فقط. في «خطوة»، دوّن نوع المساعدة وقارن أداءه في مسائل مشابهة في اللقاء القادم.",
  },
];

export function LearningExamples() {
  const [index, setIndex] = useState(0);
  return <div className={styles.examples}>
    <div className={styles.fields} role="group" aria-label="اختر مجالًا لعرض مثال تعليمي">
      {examples.map(({field}, i) => <button key={field} type="button" aria-pressed={i === index}
        aria-controls="learning-example" onClick={() => setIndex(i)}>{field}</button>)}
    </div>
    <div id="learning-example" aria-live="polite" aria-atomic="true">
      <h3>{examples[index].question}</h3>
      <p>{examples[index].example}</p>
    </div>
  </div>;
}
