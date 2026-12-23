import { AccountPage } from "@/components/auth/account-page";

export const metadata = { title: "إنشاء حساب" };

export default function Page() {
  return <AccountPage initial="register" />;
}
