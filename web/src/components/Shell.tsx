"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import type { ReactNode } from "react";
import { Icon, type IconName } from "./Icon";
import { WalletButton } from "./WalletButton";

const SECTIONS: { href: string; name: string; icon: IconName }[] = [
  { href: "/", name: "Arena", icon: "cup" },
  { href: "/duelo", name: "Duelo", icon: "bolt" },
  { href: "/tu-bot", name: "Tu bot", icon: "code" },
  { href: "/aprende", name: "Aprende", icon: "book" },
];

export function Shell({ children }: { children: ReactNode }) {
  const path = usePathname();

  return (
    <div className="site">
      <header className="site-header">
        <Link href="/" className="brand">Sandwich Arena</Link>
        <nav className="site-nav" aria-label="Secciones">
          {SECTIONS.map((section) => (
            <Link
              key={section.href}
              href={section.href}
              aria-label={section.name}
              aria-current={path === section.href ? "page" : undefined}
            >
              <Icon name={section.icon} />
              <span>{section.name}</span>
            </Link>
          ))}
        </nav>
        <WalletButton />
      </header>
      {children}
    </div>
  );
}