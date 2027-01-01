import { format, type Mode, type Simulation } from "@/lib/amm";
import { Coin } from "./Coin";

function getResult(mode: Mode, amount: number, sim: Simulation) {
  if (mode === "open") {
    return {
      label: "El bot te ha quitado",
      figure: `${format(sim.stolen)} USDC`,
      text: "En un lote sellado, el mismo swap habría salido entero.",
    };
  }
  if (mode === "slip") {
    return {
      label: "Conservas tus",
      figure: `${amount} ETH`,
      text: "Este ataque falla, pero te quedas sin swap. Un bot más fino aún podría morderte hasta un 1 %.",
    };
  }
  return {
    label: "Has recibido",
    figure: `${format(sim.received)} USDC`,
    text: "Lo que esperabas. A cambio, has tenido que esperar a que se cierre el lote.",
  };
}

type Props = {
  amount: number;
  mode: Mode;
  sim: Simulation;
  finished: boolean;
  onRetry: () => void;
};

export function ResultPanel({ amount, mode, sim, finished, onRetry }: Props) {
  const result = getResult(mode, amount, sim);
  const bite = finished ? sim.stolen / sim.expected : 0;

  return (
    <>
      <Coin bite={bite} label={bite > 0 ? "Tu moneda con un mordisco" : "Tu moneda entera"} className="coin-hero" />

      {finished ? (
        <>
          <div className="result">
            <p className="muted">{result.label}</p>
            <p className={`big ${mode === "open" ? "danger" : "safe"}`}>{result.figure}</p>
            <p>{result.text}</p>
          </div>
          <dl className="glass receipt">
            <div className="between"><dt>Esperabas</dt><dd>{format(sim.expected)} USDC</dd></div>
            <div className="between"><dt>Has recibido</dt><dd>{format(sim.received)} USDC</dd></div>
            <div className="between"><dt>Gana el bot</dt><dd>{format(sim.botProfit, sim.botProfit > 0 ? 2 : 0)} ETH</dd></div>
          </dl>
          <p className="note">Simulación sin comisiones ni gas. El bot ataca con la misma cantidad que tú.</p>
        </>
      ) : (
        <p className="hint">Tu moneda sigue entera. Pulsa Siguiente para ver cómo acaba.</p>
      )}

      <button type="button" className="button button-light only-mobile" onClick={onRetry}>Probar otra protección</button>
    </>
  );
}