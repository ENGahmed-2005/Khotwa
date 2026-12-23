/*
 * Contains adapted structural patterns from Flowbite's free Navbar, Accordion
 * and Footer. Copyright (c) Themesberg (Bergside Inc.).
 * See COMPONENT-SOURCES.md. The editorial and reading-card design is original.
 */
import Link from "next/link";
import { FiArrowLeft, FiChevronDown } from "react-icons/fi";
import { ReadingBackdrop } from "./reading-backdrop";
import { Brand } from "@/components/shared/brand";
import { workflow } from "@/lib/site";
import styles from "./marketing-home.module.css";

const navigation = [
  { href: "#example", label: "مثال تعليمي" },
  { href: "#workflow", label: "كيف يعمل؟" },
  { href: "#workshop", label: "من الورشة" },
  { href: "#faq", label: "أسئلة شائعة" },
] as const;

const questions = [
  {
    question: "لمن صُمّم «خطوة»؟",
    answer: "لمعلّمي ومختصي التربية الخاصة المخوّلين بتوثيق التقييم وإعداد خطط الدعم ومتابعة نتائج الجلسات.",
  },
  {
    question: "هل يقدّم «خطوة» تشخيصًا لصعوبات التعلّم؟",
    answer: "لا. يساعد في تنظيم الملاحظات والتقييم والمتابعة، وتبقى القرارات المهنية بيد المختص.",
  },
  {
    question: "كيف أحافظ على خصوصية الطالب؟",
    answer: "استخدم رمزًا للطالب، واحتفظ بربطه بالاسم خارج التطبيق. تجنّب كتابة الأسماء أو أي معلومات تعريفية في الملاحظات.",
  },
] as const;

function NavigationLinks() {
  return (
    <ul>
      {navigation.map(({ href, label }) => <li key={href}><a href={href}>{label}</a></li>)}
    </ul>
  );
}

function MarketingNavbar() {
  return (
    <header className={styles.navbar}>
      <div className={styles.navInner}>
        <div className={styles.navBrand}><Brand /></div>
        <Link className={styles.headerLogin} href="/login">
          تسجيل الدخول <FiArrowLeft aria-hidden="true" />
        </Link>
        <nav className={styles.sectionNav} aria-label="أقسام صفحة خطوة">
          <NavigationLinks />
        </nav>
      </div>
    </header>
  );
}

function MarketingHero() {
  return (
    <section className={styles.hero} aria-labelledby="hero-title">
      <div className={styles.heroCopy}>
        <p className={styles.eyebrow}>مساحة عمل لمعلّمي التربية الخاصة</p>
        <h1 id="hero-title">من تقييم الطالب<br />إلى <span>متابعة تقدّمه</span></h1>
        <p className={styles.lead}>راجع التقييمات وخطط الدعم ونتائج الجلسات لكل طالب، من مكان واحد وباستخدام رمزه فقط.</p>
        <div className={styles.heroActions}>
          <Link href="/login">دخول مساحة المتابعة <FiArrowLeft aria-hidden /></Link>
          <a href="#example">شاهد مثالًا <FiChevronDown aria-hidden /></a>
        </div>

      </div>
      <ReadingBackdrop />
    </section>
  );
}

function LearningExample() {
  return (
    <section className={styles.example} id="example" aria-labelledby="example-title">
      <div>
        <p className={styles.eyebrow}>مثال تعليمي توضيحي</p>
        <h2 id="example-title">هل يقرأ الكلمة<br /> من دون مساعدة؟</h2>
        <p className={styles.story}>في الجلسة الأولى، قرأ الطالب ثلاث كلمات من خمس بمفرده. احتاج إلى تلميح في كلمتين، فركّز المعلّم على تدريبه على قراءة الكلمة كاملة.</p>
        <p className={styles.story}>في الجلسة التالية قرأ أربع كلمات بمفرده. بقيت كلمة واحدة يبدأ بها المعلّم اللقاء القادم.</p>
      </div>
      <figure className={styles.readingPhoto}>
        <img src="/media/handout.webp" alt="يد تحمل نشرة عن صعوبات القراءة من ورشة خطوة" loading="lazy" decoding="async" />
        <figcaption>من مواد ورشة «خطوة» حول صعوبات القراءة</figcaption>
      </figure>
    </section>
  );
}

const gallery = [
  { file: "presenting", title: "شرح فكرة خطوة", alt: "مقدّم الورشة يشرح أمام السبورة وبيده ورقة" },
  { file: "hall", title: "من داخل قاعة الورشة", alt: "لقطة واسعة من بين المقاعد تظهر تدوين الملاحظات أثناء الشرح" },
] as const;

function WorkshopSection() {
  return (
    <section className={styles.workshop} id="workshop" aria-labelledby="workshop-title">
      <p className={styles.eyebrow}>خطوة في الميدان</p>
      <h2 id="workshop-title">من ورشة صعوبات التعلّم</h2>
      <p className={styles.workshopNote}>عرضنا «خطوة» على مختصين في التربية الخاصة، ونرحّب بملاحظاتهم حول استخدامه في التقييم والمتابعة.</p>
      <div className={styles.gallery}>
        {gallery.map(({ file, title, alt }) => (
          <figure key={file}>
            <img src={`/media/${file}.webp`} alt={alt} loading="lazy" decoding="async" />
            <figcaption>{title}</figcaption>
          </figure>
        ))}
      </div>
    </section>
  );
}

function WorkflowSection() {
  return (
    <section className={styles.workflow} id="workflow" aria-labelledby="workflow-title">
      <div className={styles.workflowIntro}>
        <p className={styles.eyebrow}>طريقة العمل</p>
        <h2 id="workflow-title">من الملاحظة الأولى إلى التقرير</h2>
      </div>
      <ol className={styles.steps}>
        {workflow.map((step) => (
          <li key={step.number}>
            <span className={styles.stepNumber} aria-hidden="true">{step.number}</span>
            <div><h3>{step.title}</h3><p>{step.description}</p></div>
          </li>
        ))}
      </ol>
    </section>
  );
}

function MarketingFaq() {
  return (
    <section className={styles.faq} id="faq" aria-labelledby="faq-title">
      <div><p className={styles.eyebrow}>قبل أن تبدأ</p><h2 id="faq-title">أسئلة شائعة</h2></div>
      <div className={styles.accordion}>
        {questions.map(({ question, answer }) => (
          <details key={question}>
            <summary>{question}<FiChevronDown aria-hidden="true" /></summary>
            <p>{answer}</p>
          </details>
        ))}
      </div>
    </section>
  );
}

function MarketingFooter() {
  return (
    <footer className={styles.footer}>
      <div className={`shell ${styles.footerInner}`}>
        <Brand />
        <p>أداة لمساندة العمل المهني، وليست للتشخيص.</p>
        <nav aria-label="روابط التذييل"><NavigationLinks /></nav>
      </div>
    </footer>
  );
}

export function MarketingHome() {
  return (
    <div className={styles.page}>
      <a className={styles.skip} href="#main">انتقل للمحتوى</a>
      <MarketingNavbar />
      <main id="main">
        <MarketingHero />
        <LearningExample />
        <WorkflowSection />
        <WorkshopSection />
        <MarketingFaq />
      </main>
      <MarketingFooter />
    </div>
  );
}
