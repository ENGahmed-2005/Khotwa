import type { Metadata } from "next";
import type { ReactNode } from "react";
import { site } from "@/lib/site";
import "./globals.css";
export const metadata: Metadata = { title: { default: "خطوة | من التقييم إلى المتابعة", template: "%s | خطوة" }, description: site.description, icons: { icon: "/brand/khotwa-logo.png" } };
export default function RootLayout({ children }: { children: ReactNode }) {
  return <html lang="ar" dir="rtl"><body>{children}</body></html>;
}
