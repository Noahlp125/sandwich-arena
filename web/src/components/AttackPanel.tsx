import { useId } from "react";
import { format, START_PRICE, type Mode, type Simulation } from "@/lib/amm";
import { Icon } from "./Icon";

type Play = { who: "bot" | "you"; title: string; text: string; figure: string };

function getPlays(mode: Mode, amount: number, sim: Simulation): Play[] {
  const expected = `+${format(sim.expected)} USDC`;

  if (mode === "open") {
    return [
      { who: "bot", title: "El bot se cuela", text: "Ve tu orden y vende antes para hundir el precio.", figure: expected },
      { who: "you", title: "Entra tu swap", text: "Vendes al precio que acaba de estropear.", figure: `+${format(sim.received)} USDC` },
      { who: "bot", title: "El bot recompra", text: "Recupera su ETH más barato y se queda la diferencia.", figure: `+${format(sim.botProfit, 2)} ETH` },
    ];
  }
  if (mode === "slip") {
    return [
      { who: "bot", title: "El bot se cuela", text: "Intenta el mismo ataque y hunde el precio.", figure: expected },
      { who: "you", title: "Tu swap se cancela", text: "El precio ha empeorado más de un 1 %.", figure: "0 USDC" },
      { who: "bot", title: "El bot se retira", text: "Deshace la jugada sin ganar nada.", figure: "0 ETH" },
    ];
  }
  return [
    { who: "you", title: "Orden sellada", text: "En la cadena solo se ve una huella, no tu orden.", figure: "0x????" },
    { who: "you", title: "Se cierra el lote", text: "Revelas cuando ya no puede entrar nadie más.", figure: `${amount} ETH` },
    { who: "you", title: "Precio único", text: "Todas las órdenes se ejecutan a la vez.", figure: expected },
  ];
}

export function PriceChart({ prices, step, safe }: { prices: number[]; step: number; safe: boolean }) {
  const id = "c" + useId().replace(/[^a-zA-Z0-9]/g, "");
  const color = safe ? "#A48CFF" : "#FFB224";

  // La escala llega siempre hasta el precio más bajo del ataque.
  const lowest = Math.min(...prices);
  const range = START_PRICE - lowest || 1;
  const points = prices
    .slice(0, step + 1)
    .map((price, i) => ({ x: 20 + i * 103, y: 18 + ((START_PRICE - price) / range) * 100 }));
  const last = points[points.length - 1];

  const line = points
    .map((p, i) => {
      if (i === 0) return `M${p.x} ${p.y}`;
      const prev = points[i - 1];
      const middle = (p.x + prev.x) / 2;
      return `C${middle} ${prev.y} ${middle} ${p.y} ${p.x} ${p.y}`;
    })
    .join("");

  return (
    <svg aria-hidden="true" viewBox="0 0 350 150" className="chart">
      <defs>
        <linearGradient id={id} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor={color} stopOpacity=".5" />
          <stop offset="1" stopColor={color} stopOpacity="0" />
        </linearGradient>
      </defs>
      <path d="M20 18H330" stroke="#fff" strokeOpacity=".28" strokeWidth="1.5" strokeDasharray="2 6" />
      <path d={`${line}L${last.x} 150L20 150Z`} fill={`url(#${id})`} />
      <path d={line} fill="none" stroke={color} strokeWidth="12" strokeOpacity=".2" strokeLinecap="round" />
      <path d={line} fill="none" stroke={color} strokeWidth="3.5" strokeLinecap="round" />
      <circle cx={last.x} cy={last.y} r="13" fill={color} fillOpacity=".35" />
      <circle cx={last.x} cy={last.y} r="6.5" fill="#fff" />
    </svg>
  );
}

type Props = {
  amount: number;
  mode: Mode;
  sim: Simulation;
  step: number;
  onBack: () => void;
  onNext: () => void;
  onResult: () => void;
  onReplay: () => void;
};

export function AttackPanel({ amount, mode, sim, step, onBack, onNext, onResult, onReplay }: Props) {
  return (
    <>
      <div className="between">
        <h2>El ataque</h2>
        <span className="chip">Paso {step} de 3</span>
      </div>

      <div className="glass chart-card">
        <div className="between">
          <span className="muted">Precio del ETH</span>
          <span className="price">${format(sim.prices[step])}</span>
        </div>
        <PriceChart prices={sim.prices} step={step} safe={mode === "sealed"} />
      </div>

      <ol className="sandwich" aria-live="polite">
        {getPlays(mode, amount, sim).map((play, i) => {
          const shown = i < step;
          return (
            <li key={i} className={`layer ${shown ? `layer-${play.who}` : "layer-waiting"}`}>
              <span className="layer-icon"><Icon name={shown ? play.who : "clock"} /></span>
              <div>
                <strong>{shown ? play.title : `Paso ${i + 1}`}</strong>
                <p>{shown ? play.text : "Pulsa Siguiente para verlo."}</p>
                {shown && <strong>{play.figure}</strong>}
              </div>
            </li>
          );
        })}
      </ol>

      <div className="actions">
        <button type="button" aria-label="Atrás" className="button button-glass button-round" onClick={onBack}>
          <Icon name="left" />
        </button>
        {step < 3 ? (
          <button type="button" className="button button-light" onClick={onNext}>Siguiente</button>
        ) : (
          <>
            <button type="button" className="button button-light only-mobile" onClick={onResult}>Ver resultado</button>
            <button type="button" className="button button-light only-desktop" onClick={onReplay}>Repetir</button>
          </>
        )}
      </div>
    </>
  );
}