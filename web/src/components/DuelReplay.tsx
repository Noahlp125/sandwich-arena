"use client";

import { useState } from "react";
import { useBotName } from "@/hooks/useArena";
import { format } from "@/lib/amm";
import type { DuelView, OrderView } from "@/lib/duel";
import { PriceChart } from "./AttackPanel";
import { Coin } from "./Coin";
import { Icon } from "./Icon";

/** "+1.575" o "−0,110": el signo siempre delante. */
const signed = (value: number, decimals = 0) => `${value < 0 ? "−" : "+"}${format(Math.abs(value), decimals)}`;
const isZero = (value: number) => Math.abs(value) < 0.0005;

function getLayers(order: OrderView, name: string) {
  const executed = order.received > 0;
  const attacked = !isZero(order.attack);

  return [
    {
      who: "bot" as const,
      title: attacked ? `${name} se cuela` : `${name} no ataca`,
      text: attacked ? `Vende ${format(order.attack, 3)} aETH antes que la víctima.` : "Ha fallado en su turno o ha preferido esperar.",
      figure: `+${format(order.attackUsd)} aUSD`,
    },
    {
      who: "you" as const,
      title: executed ? `La víctima vende ${format(order.amount, 2)} aETH` : "La orden se cancela",
      text: executed
        ? `Esperaba ${format(order.expected)} aUSD.`
        : `El bot se ha pasado del límite del ${format(order.limit ?? 0, 2)} %.`,
      figure: `+${format(order.received)} aUSD`,
    },
    {
      who: "bot" as const,
      title: isZero(order.profit) ? "El bot se queda igual" : order.profit > 0 ? "El bot recompra" : "No devuelve el préstamo",
      text: isZero(order.profit)
        ? "No ha ganado nada."
        : order.profit > 0
          ? "Devuelve el préstamo y se queda la diferencia."
          : "Le falta aETH, así que esta orden no puntúa.",
      figure: `${signed(order.profit, 3)} aETH`,
    },
  ];
}

export function DuelReplay({ duel }: { duel: DuelView }) {
  const [selected, setSelected] = useState(0);
  const name = useBotName(duel.bot);
  const order = duel.orders[selected];
  const bite = order.score > 0 ? Math.max((order.expected - order.received) / order.expected, 0.001) : 0;

  return (
    <section className="block">
      <div className="block-head">
        <h2>{name} contra {duel.defense === "open" ? "un swap sin proteger" : "slippage"}</h2>
        <span className="muted">Duelo nº {duel.id.toString()}</span>
      </div>
      <p className="lead">Cinco órdenes, cada una con su límite de pérdida. Pulsa una para ver el ataque.</p>

      <div role="group" aria-label="Las cinco órdenes" className="orders">
        {duel.orders.map((o, i) => (
          <button key={i} type="button" aria-pressed={i === selected} onClick={() => setSelected(i)}>
            <span>{format(o.amount, 1)} aETH</span>
            <strong>{format(o.score)} %</strong>
            <span>{o.limit === null ? "Libre" : `≤ ${format(o.limit, 1)} %`}</span>
            <i style={{ width: `${o.score}%` }} />
          </button>
        ))}
      </div>

      <div className="replay">
        <div className="glass chart-card">
          <div className="between">
            <span className="muted">Precio del ETH</span>
            <span className="price">${format(order.prices[3])}</span>
          </div>
          <PriceChart prices={order.prices} step={3} safe={order.score === 0} />
        </div>

        <ol className="sandwich" aria-live="polite">
          {getLayers(order, name).map((layer, i) => (
            <li key={i} className={`layer layer-${layer.who}`}>
              <span className="layer-icon"><Icon name={layer.who} /></span>
              <div>
                <strong>{layer.title}</strong>
                <p>{layer.text}</p>
                <strong>{layer.figure}</strong>
              </div>
            </li>
          ))}
        </ol>

        <div className="verdict">
          <Coin
            bite={bite}
            label={bite > 0 ? "La moneda de la víctima, mordida" : "La moneda de la víctima, entera"}
            className="verdict-coin"
          />
          <p className="muted">Precisión media</p>
          <p className="big danger">{format(duel.score, 2)} %</p>
          <dl className="glass receipt">
            <div className="between"><dt>Órdenes mordidas</dt><dd>{duel.bitten} de {duel.orders.length}</dd></div>
            <div className="between"><dt>Botín total</dt><dd>{format(duel.loot)} aUSD</dd></div>
            <div className="between"><dt>Gas del bot</dt><dd>{format(duel.gasUsed)}</dd></div>
          </dl>
        </div>
      </div>
    </section>
  );
}