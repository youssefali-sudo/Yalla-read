import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = {
  title: "Yalla Read — عالم من المعرفة",
  description: "مكتبة رقمية ومجتمع للقراء والناشرين.",
  icons: { icon: "/yalla-read-mark.svg", apple: "/yalla-read-mark.svg" },
  openGraph: {
    title: "Yalla Read — عالم من المعرفة",
    description: "افتح كتابًا، وافتح عالمًا.",
    type: "website",
    locale: "ar_EG"
  }
};
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="ar" dir="rtl"><body>{children}</body></html>;
}
