"use client";

import { useState } from "react";
import { FiEye, FiEyeOff } from "react-icons/fi";

type FieldName = "email" | "password" | "token";
type Props = { name: FieldName; label: string; busy: boolean; creating?: boolean };

function issue(input: HTMLInputElement) {
  const value = input.value;
  if (!value) return "هذا الحقل مطلوب.";
  if (input.name === "email" && (input.validity.typeMismatch || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value.trim())))
    return "اكتب بريدًا إلكترونيًا كاملًا مثل name@example.com.";
  if (input.name === "password" && (value.length < 12 || value.length > 128))
    return "يجب أن تتكوّن كلمة المرور من ١٢ إلى ١٢٨ حرفًا.";
  if (input.name === "token" && !/^[A-Za-z0-9_-]{43}$/.test(value.trim()))
    return "انسخ الرمز كاملًا من الرسالة، وطوله ٤٣ حرفًا.";
  return "";
}

export function checkFields(form: HTMLFormElement, resend = false) {
  let first: HTMLInputElement | undefined;
  for (const input of form.querySelectorAll("input")) {
    if (resend && input.name === "token") continue;
    if (issue(input)) input.dispatchEvent(new Event("invalid"));
    if (issue(input)) first ??= input;
  }
  first?.focus();
  return !first;
}

export function AccountField({ name, label, busy, creating }: Props) {
  const [visible, show] = useState(false);
  const [error, setError] = useState("");
  const [valid, setValid] = useState(false);
  const password = name === "password";
  const id = "account-" + name;
  function validate(input: HTMLInputElement) {
    setError(issue(input));
    setValid(!issue(input));
  }
  return <div className="account-field">
    <label htmlFor={id}>{label}</label>
    <div className="account-input">
      <input onInvalid={event => validate(event.currentTarget)} id={id} name={name} dir="ltr" required readOnly={busy}
        type={name === "email" ? "email" : password && visible ? "text" : "password"}
        autoComplete={name === "email" ? "username" : password ? creating ? "new-password" : "current-password" : "one-time-code"}
        maxLength={name === "email" ? 254 : password ? 128 : 64}
        minLength={password ? 12 : undefined} autoCapitalize="none" spellCheck={false}
        aria-invalid={!!error} aria-describedby={id+"-hint"}
        placeholder={name === "email" ? "name@example.com" : undefined}
        onBlur={event => validate(event.currentTarget)}
        onInput={event => {
          const problem = issue(event.currentTarget);
          setValid(!problem);
          if (error) setError(problem);
        }} />
      {password && <button type="button" className="reveal" aria-controls={id}
        aria-label={visible ? "إخفاء كلمة المرور" : "إظهار كلمة المرور"}
        onClick={() => show(!visible)}>{visible ? <FiEyeOff aria-hidden /> : <FiEye aria-hidden />}</button>}
    </div>
    <div id={id+"-hint"} aria-live="polite" className={error ? "input-error" : "input-hint"}>
      {error || (password && creating ? (valid ? "✓ الطول مناسب" : "من ١٢ إلى ١٢٨ حرفًا") : "")}
    </div>
  </div>;
}
