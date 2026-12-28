import type { Metadata } from 'next';
import './globals.css';
export const metadata: Metadata = { title: 'Socotra Explorer | مستكشف سقطرى', description: 'دليل سياحي تفاعلي لاستكشاف أرخبيل سقطرى ومقارنة الرحلات والباقات.' };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="ar" dir="rtl"><body>{children}</body></html>;
}
