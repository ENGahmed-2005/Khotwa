import Link from "next/link";
import { Brand } from "@/components/shared/brand";
import { dashboardUrl } from "@/lib/site";
import { AccountForm } from "./account-form";
import styles from "@/app/(auth)/login/login.module.css";

export function AccountPage({ initial }: { initial: "register" | "verify" | "forgot" | "reset" }) {
  return <main dir="rtl" className={styles.shell}>
    <section className={styles.main}>
      <header className={styles.header}><Brand /><Link href="/">العودة للرئيسية</Link></header>
      <div className={styles.formCard}>
        <p className="eyebrow">حساب خطوة</p>
        {initial === "register" && process.env.KHOTWA_REGISTRATION_MODE !== "verified-only" ?
          <><h1>إنشاء حساب</h1><p>التسجيل متوقف مؤقتًا إلى حين تفعيل تأكيد البريد. يمكنك الدخول بحسابك الحالي.</p><Link className="button primary" href="/login">تسجيل الدخول</Link></>
          : <AccountForm initial={initial} workspaceUrl={dashboardUrl + "/workspace/students"} />}
      </div>
      <footer className={styles.footer}>خطوة · مساحة عمل لمعلّمي التربية الخاصة</footer>
    </section>
    <aside className={styles.side}>
      <div className={styles.sideInner}>
        <p>خصوصية حسابك</p>
        <h2>احتفظ برمزك لنفسك.</h2>
        <small>أدخل الرمز في صفحة خطوة فقط. لن يطلب منك فريق الدعم مشاركة رمزك أو كلمة مرورك.</small>
      </div>
    </aside>
  </main>;
}
