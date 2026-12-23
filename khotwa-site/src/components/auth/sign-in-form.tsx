"use client";

import Link from "next/link";
import axios from "axios";
import { type FormEvent, useState } from "react";
import { AccountField, checkFields } from "./account-field";
import { FiLogIn } from "react-icons/fi";

const messages: Record<string, string> = {
  INVALID_CREDENTIALS: "البريد الإلكتروني أو كلمة المرور غير صحيحة.",
  INVALID_REQUEST: "تحقّق من البريد وكلمة المرور ثم حاول مرة أخرى.",
  EMAIL_VERIFICATION_REQUIRED: "فعّل بريد الحساب أولًا. استخدم رسالة التأكيد التي وصلتك سابقًا.",
  RATE_LIMITED: "محاولات كثيرة. انتظر قليلًا ثم حاول مرة أخرى.",
  SERVICE_UNAVAILABLE: "ما قدرنا نتصل بخادم خطوة الآن. جرّب مرة ثانية بعد قليل.",
};
const fallback = "تعذّر تسجيل الدخول. جرّب مرة أخرى.";

export function SignInForm({ workspaceUrl }: { workspaceUrl: string }) {
  const [pending,setPending] = useState(false);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState("");
  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (busy) return;
    if (!checkFields(event.currentTarget)) return;
    const fields = new FormData(event.currentTarget);
    setMessage(""); setPending(false);
    setBusy(true);
    try {
      await axios.post("/api/auth/login", { email: fields.get("email"), password: fields.get("password") }, { timeout: 60_000 });
      window.location.assign(workspaceUrl);
    } catch (error) {
      const code = axios.isAxiosError(error) ? error.response?.data?.error?.code : undefined;
      setPending(code === "EMAIL_VERIFICATION_REQUIRED");
      setMessage(typeof code === "string" && Object.hasOwn(messages, code) ? messages[code] : fallback);
      setBusy(false);
    }
  }
  return <form noValidate method="post" className="fields" onSubmit={submit} aria-busy={busy} aria-describedby="signin-note">
    <AccountField name="email" label="البريد الإلكتروني" busy={busy} />
    <AccountField name="password" label="كلمة المرور" busy={busy} />
    <button type="submit" className="button primary sign-in-button" disabled={busy}><FiLogIn aria-hidden="true" />{busy ? "جارٍ تسجيل الدخول…" : "تسجيل الدخول"}</button>
    {message && <p className="notice" role="alert">{message}</p>}
    {pending && <Link className="button outline" href="/verify-email">تأكيد البريد الإلكتروني</Link>}
    <p id="signin-note" className="muted">استخدم حساب اختبار فقط. لا تُدخل بيانات طلبة حقيقية.</p>
  </form>;
}
