import type { Metadata, Viewport } from "next";
import { GeistSans } from "geist/font/sans";
import { Shell } from "@/components/Shell";
import { Providers } from "./providers";
import "./globals.css";
import "./arena.css";

export const metadata: Metadata = {
  title: "Sandwich Arena",
  description: "Programa un bot, enfréntalo a tres defensas y entra en el ranking. Demo educativa en Sepolia.",
  icons: { icon: "/icon.svg" },
};

export const viewport: Viewport = {
  themeColor: "#37209B",
  viewportFit: "cover",
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="es" className={GeistSans.className}>
      <body>
        <Providers>
          <Shell>{children}</Shell>
        </Providers>
      </body>
    </html>
  );
}