"use client";

import { useRouter } from "next/navigation";
import { useState } from "react";
import { isAddress } from "viem";
import { useConnection } from "wagmi";
import { explainError, useRunDuel, useTryBot } from "@/hooks/useArena";
import { format } from "@/lib/amm";
import { Icon, type IconName } from "./Icon";

const INTERFACE = `// Lo que ve tu bot de cada orden
struct Order {
    uint256 amountIn;
    uint256 minAmountOut;
}

interface IArenaBot {
    // Tu turno antes de la víctima
    function beforeSwap(
        Order calldata order
    ) external;

    // Tu turno después de la víctima
    function afterSwap() external;
}

// Lo que puedes hacer en tu turno
interface IArena {
    function sell(uint256 eth) external;
    function buy(uint256 usd) external;
    function botUsd()
        external view returns (uint256);
}`;

const RULES: { icon: IconName; title: string; text: string }[] = [
  { icon: "drop", title: "Juegas con dinero prestado", text: "La arena te deja 10 aETH por orden. Si no los devuelves, esa orden no puntúa." },
  { icon: "percent", title: "Las órdenes te pillan por sorpresa", text: "Cambian la cantidad y el límite, así que un ataque fijo no sirve." },
  { icon: "wallet", title: "Lo que traigas de casa no puntúa", text: "Solo cuenta lo que le quitas a la víctima en el pool." },
  { icon: "bolt", title: "Tienes un tope de gas", text: "Son 200.000 por turno. Si te lo gastas, pierdes el turno, pero la arena sigue." },
  { icon: "lock", title: "No puedes volver a entrar", text: "Mientras dura tu turno, la arena está cerrada con llave." },
];

export function BotPage() {
  const router = useRouter();
  const { isConnected } = useConnection();
  const [input, setInput] = useState("");
  const attempt = useTryBot();
  const run = useRunDuel();

  const value = input.trim();
  const bot = isAddress(value) ? value : null;
  const busy = attempt.isPending || run.isPending;

  function change(next: string) {
    setInput(next);
    attempt.reset();
    run.reset();
  }

  function compete() {
    if (!bot) return;
    run.mutate({ bot, defense: "slippage" }, { onSuccess: (tx) => router.push(`/duelo?tx=${tx}&bot=${bot}`) });
  }

  return (
    <main className="page">
      <h1>Dos funciones y ya tienes bot</h1>

      <div className="workshop">
        <div>
          <div className="glass code">
            <div><Icon name="code" size={22} />Lo que necesitas</div>
            <pre tabIndex={0}>{INTERFACE}</pre>
          </div>

          <div className="card card-main">
            <label htmlFor="bot">Dirección de tu bot en Sepolia</label>
            <input
              id="bot"
              value={input}
              onChange={(e) => change(e.target.value)}
              placeholder="0x…"
              spellCheck={false}
              autoComplete="off"
              aria-describedby="bot-status"
            />
            <div className="row">
              <button type="button" className="button button-light" disabled={!bot || busy} onClick={() => bot && attempt.mutate(bot)}>
                {attempt.isPending ? "Probando…" : "Probar gratis"}
              </button>
              <button type="button" className="button button-dark" disabled={!bot || busy || !isConnected} onClick={compete}>
                {run.isPending ? "Duelo en marcha…" : "Competir"}
              </button>
            </div>
            <p id="bot-status" role="status">
              {value && !bot
                ? "Esa dirección no es válida. Son 42 caracteres y empieza por 0x."
                : attempt.isError || run.isError
                  ? explainError(attempt.error ?? run.error)
                  : attempt.data
                    ? `En el ensayo ha mordido ${attempt.data.bitten} de 5, con un ${format(attempt.data.scoreBps / 100, 2)} % de precisión y ${format(Number(attempt.data.gasUsed))} de gas.`
                    : run.isPending
                      ? "Firma en tu wallet y espera a que Sepolia lo confirme."
                      : isConnected
                        ? "El ensayo no gasta nada ni se guarda. Competir sí cuenta para el ranking."
                        : "El ensayo es gratis y no pide wallet. Para competir, conéctala."}
            </p>
          </div>
        </div>

        <section className="glass rules">
          <h2>Las reglas</h2>
          <ul>
            {RULES.map((rule) => (
              <li key={rule.title}>
                <span><Icon name={rule.icon} size={22} /></span>
                <div><strong>{rule.title}</strong><p>{rule.text}</p></div>
              </li>
            ))}
          </ul>
        </section>
      </div>
    </main>
  );
}