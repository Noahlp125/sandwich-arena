import type { Metadata, Viewport } from "next";
import { GeistSans } from "geist/font/sans";
import "./globals.css";

export const metadata: Metadata = {
  title: "Sandwich Arena",
  description: "Haz un swap y mira cómo te lo muerde un bot. Demo educativa con dinero de prueba.",
  icons: { icon: "/icon.svg" },
};

export const viewport: Viewport = {
  themeColor: "#37209B",
  viewportFit: "cover",
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="es" className={GeistSans.className}>
      <body>{children}</body>
    </html>
  );
}