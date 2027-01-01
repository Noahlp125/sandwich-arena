"use client";

import { useRouter, useSearchParams } from "next/navigation";
import { useState } from "react";
import { isAddress, isAddressEqual, isHash, type Address } from "viem";
import { useConnection } from "wagmi";
import { explainError, useDuel, useRunDuel, useTop } from "@/hooks/useArena";
import { EXPLORER, FIRST_DUEL, HOUSE_BOT, type Defense } from "@/lib/contracts";
import { DuelReplay } from "./DuelReplay";
import { BotName } from "./Ranking";

const DEFENSES: { id: Defense; name: string }[] = [
  { id: "open", name: "Sin proteger" },
  { id: "slippage", name: "Slippage" },
];

export function DuelPage() {
  const router = useRouter();
  const params = useSearchParams();
  const tx = params.get("tx");
  const botParam = params.get("bot");
  const hash = tx && isHash(tx) ? tx : FIRST_DUEL;

  const { isConnected } = useConnection();
  const { data: top } = useTop();
  const duel = useDuel(hash);
  const run = useRunDuel();

  const [chosenBot, setChosenBot] = useState<Address | null>(null);
  const [defense, setDefense] = useState<Defense>(params.get("defensa") === "open" ? "open" : "slippage");

  const invited = botParam && isAddress(botParam) ? botParam : null;
  const bot = chosenBot ?? invited ?? HOUSE_BOT;
  const bots = [invited, HOUSE_BOT, ...(top ?? []).map((entry) => entry.bot)]
    .filter((b): b is Address => !!b)
    .filter((b, i, all) => all.findIndex((other) => isAddressEqual(other, b)) === i);

  function launch() {
    run.mutate({ bot, defense }, { onSuccess: (newTx) => router.push(`/duelo?tx=${newTx}&bot=${bot}`) });
  }

  return (
    <main className="page">
      <h1>Duelo</h1>

      <section className="glass runner">
        <div>
          <p className="muted" id="pick-bot">Bot</p>
          <div role="group" aria-labelledby="pick-bot" className="chips">
            {bots.map((b) => (
              <button key={b} type="button" aria-pressed={isAddressEqual(b, bot)} onClick={() => setChosenBot(b)}>
                <BotName bot={b} />
              </button>
            ))}
          </div>
        </div>
        <div>
          <p className="muted" id="pick-defense">Defensa</p>
          <div role="group" aria-labelledby="pick-defense" className="chips">
            {DEFENSES.map((d) => (
              <button key={d.id} type="button" aria-pressed={d.id === defense} onClick={() => setDefense(d.id)}>{d.name}</button>
            ))}
          </div>
        </div>
        <button type="button" className="button button-light" disabled={!isConnected || run.isPending} onClick={launch}>
          {run.isPending ? "Duelo en marcha…" : "Lanzar duelo"}
        </button>
        <p className="status" role="status">
          {run.isPending && "Firma en tu wallet y espera a que Sepolia lo confirme."}
          {run.isError && explainError(run.error)}
          {!isConnected && !run.isPending && "Conecta tu wallet en Sepolia para lanzar un duelo."}
        </p>
      </section>

      {duel.isPending && <p className="glass notice">Leyendo el duelo…</p>}
      {(duel.isError || duel.data === null) && (
        <p className="glass notice" role="alert">No he encontrado ese duelo en Sepolia. Puede que aún se esté confirmando.</p>
      )}
      {duel.data && (
        <>
          <DuelReplay key={hash} duel={duel.data} />
          <a href={`${EXPLORER}/tx/${hash}`} target="_blank" rel="noreferrer" className="lead">Ver la transacción en Etherscan</a>
        </>
      )}
    </main>
  );
}