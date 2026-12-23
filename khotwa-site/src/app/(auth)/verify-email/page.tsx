import { AccountPage } from "@/components/auth/account-page";

export const metadata = { title: "تأكيد البريد الإلكتروني" };

export default function Page() {
  return <AccountPage initial="verify" />;
}
