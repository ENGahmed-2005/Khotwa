"use client";

import { AccountField, checkFields } from "./account-field";
import Link from "next/link";
import { useState, type FormEvent } from "react";

const screens = {
  register: ["إنشاء حساب", "سنطلب منك تأكيد بريدك قبل الدخول إلى مساحة العمل.", "إنشاء حساب"],
  verify: ["تأكيد البريد الإلكتروني", "أدخل رمز التأكيد الوارد في بريدك مع كلمة مرور الحساب نفسه.", "تأكيد البريد"],
  forgot: ["نسيت كلمة المرور؟", "أدخل بريد الحساب لطلب تعليمات الاستعادة.", "طلب رمز الاستعادة"],
  reset: ["تعيين كلمة مرور جديدة", "انسخ رمز الاستعادة من الرسالة واختر كلمة مرور جديدة.", "حفظ كلمة المرور"],
} as const;
type Stage = keyof typeof screens;
const routes = {
  register: "register", verify: "email-verification/confirm", resend: "email-verification/resend",
  forgot: "password-reset/request", reset: "password-reset/confirm",
};
const errors: Record<string,string> = {
  EMAIL_VERIFICATION_UNAVAILABLE: "التسجيل متوقف مؤقتًا لعدم توفّر خدمة تأكيد البريد.",
  EMAIL_VERIFICATION_REQUIRED: "لا يمكن إكمال التسجيل دون تأكيد البريد. لم تُفتح جلسة.",
  ACCOUNT_UNAVAILABLE: "تعذّر إنشاء الحساب بهذه البيانات. راجعها أو انتقل إلى تسجيل الدخول.",
  EMAIL_VERIFICATION_INVALID: "تعذّر التأكيد. راجع الرمز والبريد وكلمة المرور أو اطلب رمزًا جديدًا.",
  RESET_INVALID: "رمز الاستعادة غير صالح أو منتهي الصلاحية. اطلب رمزًا جديدًا.",
  RATE_LIMITED: "محاولات كثيرة. انتظر قليلًا ثم حاول مجددًا.",
  INVALID_REQUEST: "تحقق من الحقول المطلوبة.",
};

export function AccountForm({ initial, workspaceUrl }: { initial: Stage; workspaceUrl: string }) {
  const [stage, setStage] = useState(initial);
  const [busy, setBusy] = useState(false);
  const [done, setDone] = useState(false);
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");
  const [title, help, action] = screens[stage];

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (busy) return;
    const form = event.currentTarget;
    const resend = (event.nativeEvent as SubmitEvent).submitter?.getAttribute("value") === "resend";
    setError(""); setMessage("");
    if (!checkFields(form, resend)) return;
    const fields = new FormData(form);
    const email = String(fields.get("email") ?? "").trim();
    const password = String(fields.get("password") ?? "");
    const token = String(fields.get("token") ?? "").trim();
    const body = resend ? { email, password } : stage === "verify" ? { email, password, token }
      : stage === "forgot" ? { email } : stage === "reset" ? { token, password } : { email, password };
    setBusy(true);
    try {
      const result = await fetch("/api/auth/" + routes[resend ? "resend" : stage], {
        method: "POST", headers: { "Content-Type": "application/json" },
        cache: "no-store", signal: AbortSignal.timeout(60000), body: JSON.stringify(body),
      });
      const data = result.status === 204 ? null : await result.json();
      if (!result.ok) {
        const code = data?.error?.code;
        setError(typeof code === "string" && Object.hasOwn(errors,code) ? errors[code] : "تعذّر إتمام الطلب الآن. حاول لاحقًا.");
      } else if (resend && result.status === 202) {
        setMessage("إذا كان الحساب ينتظر التأكيد، فسيصلك رمز جديد. استخدم أحدث رمز.");
      } else if (stage === "register" && result.status === 202 && data?.verificationRequired === true) {
        setStage("verify");
        requestAnimationFrame(() => form.querySelector<HTMLInputElement>('[name="token"]')?.focus());
      } else if (stage === "forgot" && result.status === 202) {
        form.reset();
        setStage("reset");
        setMessage("إذا كان البريد مسجّلًا، فستصلك تعليمات الاستعادة.");
      } else if (stage === "reset" && result.status === 204) {
        form.reset(); setDone(true);
      } else if (data?.user && stage === "verify" && result.status === 200) {
        form.reset(); window.location.assign(workspaceUrl);
      } else setError("تعذّر التحقق من نتيجة الطلب.");
    } catch { setError("تعذّر الاتصال بالخدمة. حاول مرة أخرى."); }
    finally { setBusy(false); }
  }

  if (done) return <><h1>تغيّرت كلمة المرور</h1><p role="status">يمكنك تسجيل الدخول بكلمة المرور الجديدة.</p>
    <Link className="button primary" href="/login">تسجيل الدخول</Link></>;
  return <>
    <h1 aria-live="polite">{title}</h1>
    <p className="muted">{help}</p>
    <form noValidate method="post" className="fields" aria-busy={busy} onSubmit={submit}>
      {message && <p role="status" className="notice">{message}</p>}
      {stage !== "reset" && <AccountField key="email" name="email" label="البريد الإلكتروني" busy={busy}/>}
      {(stage === "verify" || stage === "reset") && <AccountField key="token" name="token" label={stage === "verify" ? "رمز التأكيد" : "رمز الاستعادة"} busy={busy}/>}
      {stage !== "forgot" && <AccountField key="password" name="password" label={stage === "reset" ? "كلمة المرور الجديدة" : "كلمة المرور"} creating={stage !== "verify"} busy={busy}/>}
      {error && <p className="notice" role="alert">{error}</p>}
      <button className="button primary" type="submit" disabled={busy}>{busy ? "جارٍ التحقق…" : action}</button>
      {stage === "verify" && <button className="button outline" type="submit" value="resend" formNoValidate disabled={busy}>إعادة إرسال الرمز</button>}
    </form>
    <nav className="account-links">
      <Link href="/login">تسجيل الدخول</Link>
      {stage === "verify" && <Link href="/forgot-password">نسيت كلمة المرور؟</Link>}
      {stage === "register" && <Link href="/verify-email">لديّ رمز تأكيد</Link>}
      {stage === "forgot" && <Link href="/reset-password">لديّ رمز استعادة</Link>}
      {stage === "reset" && <Link href="/forgot-password" onClick={()=>{setStage("forgot");setError("");setMessage("")}}>طلب رمز جديد</Link>}
    </nav>
  </>;
}
