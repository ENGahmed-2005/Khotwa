import { AccountPage } from "@/components/auth/account-page";

export const metadata = { title: "نسيت كلمة المرور؟" };

export default function Page() {
  return <AccountPage initial="forgot" />;
}
