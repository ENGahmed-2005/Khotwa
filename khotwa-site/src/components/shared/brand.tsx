import Image from "next/image";
import Link from "next/link";
export function Brand() {
  return <Link href="/" className="brand"><Image src="/brand/khotwa-logo.png" alt="" width={44} height={44} unoptimized priority /><span>خطوة</span></Link>;
}
