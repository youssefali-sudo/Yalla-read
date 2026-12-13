import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = { title: "Yalla Read — عالم من المعرفة", description: "مكتبة رقمية ومجتمع للقراء والناشرين." };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) { return <html lang="ar" dir="rtl"><body>{children}</body></html>; }
