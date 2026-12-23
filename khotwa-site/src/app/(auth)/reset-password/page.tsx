import { AccountPage } from "@/components/auth/account-page";

export const metadata = { title: "تعيين كلمة مرور جديدة" };

export default function Page() {
  return <AccountPage initial="reset" />;
}
