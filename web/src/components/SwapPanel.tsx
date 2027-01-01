import { format, MAX_SLIPPAGE, type Mode, type Simulation } from "@/lib/amm";
import { Icon, type IconName } from "./Icon";

const PROTECTIONS: { mode: Mode; name: string; icon: IconName }[] = [
  { mode: "open", name: "Sin proteger", icon: "noShield" },
  { mode: "slip", name: "Slippage 1 %", icon: "percent" },
  { mode: "sealed", name: "Lote sellado", icon: "lock" },
];

const RISK: Record<Mode, string> = {
  open: "Alto",
  slip: "Hasta un 1 %",
  sealed: "Muy bajo",
};

export function Token({ symbol }: { symbol: "ETH" | "USDC" }) {
  return (
    <span aria-hidden="true" className={`token token-${symbol.toLowerCase()}`}>
      {symbol === "ETH" ? "Ξ" : "$"}
    </span>
  );
}

type Props = {
  amount: number;
  mode: Mode;
  sim: Simulation;
  onAmount: (amount: number) => void;
  onMode: (mode: Mode) => void;
  onLaunch: () => void;
};

export function SwapPanel({ amount, mode, sim, onAmount, onMode, onLaunch }: Props) {
  const minimum = {
    open: "Ninguno",
    slip: `${format(sim.expected * (1 - MAX_SLIPPAGE))} USDC`,
    sealed: "El precio del lote",
  }[mode];

  return (
    <>
      <h2>Swap</h2>

      <div className="pair">
        <div className="glass field">
          <div className="between muted">
            <label htmlFor="amount">Vendes</label>
            <span>Tienes 24 ETH</span>
          </div>
          <div className="between">
            <output htmlFor="amount" className="big">{amount}</output>
            <span className="pill"><Token symbol="ETH" />ETH</span>
          </div>
          <input
            id="amount"
            type="range"
            min={1}
            max={20}
            value={amount}
            aria-valuetext={`${amount} ETH`}
            onChange={(e) => onAmount(Number(e.target.value))}
          />
        </div>

        <span aria-hidden="true" className="flip"><Icon name="flip" /></span>

        <div className="glass field field-out">
          <div className="muted">Deberías recibir</div>
          <div className="between">
            <span className="medium">{format(sim.expected)}</span>
            <span className="pill"><Token symbol="USDC" />USDC</span>
          </div>
        </div>
      </div>

      <div role="group" aria-label="Protección" className="tiles">
        {PROTECTIONS.map((p) => (
          <button
            key={p.mode}
            type="button"
            aria-pressed={mode === p.mode}
            className="tile"
            onClick={() => onMode(p.mode)}
          >
            <Icon name={p.icon} size={26} />
            {p.name}
          </button>
        ))}
      </div>

      <dl className="facts">
        <div className="between"><dt>Mínimo que aceptas</dt><dd>{minimum}</dd></div>
        <div className="between">
          <dt>Riesgo de mordisco</dt>
          <dd className={mode === "sealed" ? "safe" : "danger"}>{RISK[mode]}</dd>
        </div>
      </dl>

      <button type="button" className="button button-light" onClick={onLaunch}>Lanzar swap</button>
    </>
  );
}