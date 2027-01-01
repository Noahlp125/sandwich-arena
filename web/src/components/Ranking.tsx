"use client";

import Link from "next/link";
import { isAddressEqual, type Address } from "viem";
import { useBotName, useTop } from "@/hooks/useArena";
import { format } from "@/lib/amm";
import { EXPLORER, HOUSE_BOT } from "@/lib/contracts";
import { shortAddress } from "@/lib/duel";
import { Icon } from "./Icon";

export function BotName({ bot }: { bot: Address }) {
  return <>{useBotName(bot)}</>;
}

export function Ranking() {
  const { data: top, isPending, isError, refetch } = useTop();

  return (
    <section className="block">
      <div className="block-head">
        <h2>Ranking contra slippage</h2>
        <span className="muted">En vivo desde Sepolia</span>
      </div>

      {isPending && <p className="glass notice">Leyendo el ranking…</p>}
      {isError && (
        <div className="glass notice" role="alert">
          <p>No he podido leer el ranking de Sepolia.</p>
          <button type="button" className="button button-glass button-small" onClick={() => refetch()}>Reintentar</button>
        </div>
      )}
      {top?.length === 0 && <p className="glass notice">Todavía no ha puntuado nadie. El primer puesto está libre.</p>}

      {!!top?.length && (
        <table className="glass ranking">
          <thead>
            <tr><th scope="col">Nº</th><th scope="col">Bot</th><th scope="col">Precisión</th><th scope="col">Gas</th></tr>
          </thead>
          <tbody>
            {top.map(({ bot, result }, i) => (
              <tr key={bot}>
                <td>{i + 1}</td>
                <th scope="row">
                  <span className={`bot-disc ${isAddressEqual(bot, HOUSE_BOT) ? "bot-disc-house" : ""}`}>
                    <Icon name="bot" size={22} />
                  </span>
                  <span>
                    <Link href={`/duelo?bot=${bot}`}><BotName bot={bot} /></Link>
                    <a href={`${EXPLORER}/address/${bot}`} target="_blank" rel="noreferrer" className="address">
                      {shortAddress(bot)}
                    </a>
                  </span>
                </th>
                <td>{format(result.scoreBps / 100, 2)} %</td>
                <td>{format(Number(result.gasUsed))}</td>
              </tr>
            ))}
          </tbody>
        </table>
      )}

      <p className="lead">
        La precisión es cuánto has mordido respecto al máximo posible, de media en cinco órdenes. Si dos bots empatan,
        gana el que gasta menos gas.
      </p>
    </section>
  );
}