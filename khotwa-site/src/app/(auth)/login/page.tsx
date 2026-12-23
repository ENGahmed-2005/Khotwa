import { FiCheckCircle } from "react-icons/fi";
import type { Metadata } from "next";
import Link from "next/link";
import { Brand } from "@/components/shared/brand";
import { Card, CardContent, CardHeader } from "@/components/shared/card";
import { SignInForm } from "@/components/auth/sign-in-form";
import { dashboardUrl } from "@/lib/site";
import styles from "./login.module.css";

export const metadata: Metadata = { title: "تسجيل الدخول" };

// shadcn/ui login-02: split form and companion panel; adapted to Arabic, RTL and Khotwa.
export default function LoginPage() {
  return (
    <main className={styles.shell}>
      <section className={styles.main} aria-labelledby="login-title">
        <header className={styles.header}><Brand /><Link href="/">العودة للرئيسية</Link></header>
        <Card className={styles.formCard}>
          <CardHeader><p className="eyebrow">مساحة عمل المختص</p>
            <h1 id="login-title">تسجيل الدخول</h1>
            <p className="muted">استخدم بريدك المؤكد للوصول إلى ملفات الطلبة وخططهم.</p>
          </CardHeader>
          <CardContent>
            <SignInForm workspaceUrl={dashboardUrl + "/workspace/students"} />
            <nav aria-label="خيارات الحساب" className="account-links">
              {process.env.KHOTWA_REGISTRATION_MODE === "verified-only" && <Link href="/register">إنشاء حساب</Link>}
              <Link href="/forgot-password">نسيت كلمة المرور؟</Link>
            </nav>
          </CardContent>
        </Card>
        <footer className={styles.footer}>خطوة · أداة مساندة لمختصي التربية الخاصة</footer>
      </section>
      <aside className={styles.side} aria-label="مسار العمل على خطوة">
        <div className={styles.sideInner}>
          <p>من الملاحظة إلى المتابعة</p><h2>كل خطة تبدأ بفهم احتياج الطالب.</h2>
          <ul>
            <li><FiCheckCircle aria-hidden="true" /> راجع نتائج التقييم.</li>
            <li><FiCheckCircle aria-hidden="true" /> تتبّع أهداف الخطة الفردية.</li>
            <li><FiCheckCircle aria-hidden="true" /> راجع نتائج الجلسات مع المختص.</li>
          </ul>
          <small>تبقى مراجعة الخطة واعتمادها قرارًا مهنيًا.</small>
        </div>
      </aside>
    </main>
  );
}
