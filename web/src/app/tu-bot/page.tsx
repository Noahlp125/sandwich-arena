import type { Metadata } from "next";
import { BotPage } from "@/components/BotPage";

export const metadata: Metadata = { title: "Tu bot | Sandwich Arena" };

export default function Page() {
  return <BotPage />;
}
