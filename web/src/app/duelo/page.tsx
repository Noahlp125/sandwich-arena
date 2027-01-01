import type { Metadata } from "next";
import { Suspense } from "react";
import { DuelPage } from "@/components/DuelPage";

export const metadata: Metadata = { title: "Duelo | Sandwich Arena" };

export default function Page() {
  return (
    <Suspense>
      <DuelPage />
    </Suspense>
  );
}
