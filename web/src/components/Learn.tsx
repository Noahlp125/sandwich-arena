"use client";

import { useMemo, useState } from "react";
import { simulate, type Mode } from "@/lib/amm";
import { AttackPanel } from "./AttackPanel";
import { CoinStack } from "./Coin";
import { Icon } from "./Icon";
import { ResultPanel } from "./ResultPanel";
import { SwapPanel } from "./SwapPanel";

type Screen = "welcome" | "swap" | "attack" | "result";

/**
 * Simulador para entender el ataque. No toca la cadena.
 * En móvil se ve una pantalla cada vez (la que diga `screen`).
 * En PC, globals.css muestra swap, ataque y resultado a la vez.
 */
export function Learn() {
  const [screen, setScreen] = useState<Screen>("welcome");
  const [amount, setAmount] = useState(10);
  const [mode, setMode] = useState<Mode>("open");
  const [step, setStep] = useState(3);

  const sim = useMemo(() => simulate(amount, mode), [amount, mode]);

  function go(next: Screen) {
    setScreen(next);
    if (window.matchMedia("(max-width: 1023px)").matches) window.scrollTo(0, 0);
  }

  function launch() {
    setStep(1);
    go("attack");
  }

  function back() {
    if (step > 1) setStep(step - 1);
    else go("swap");
  }

  return (
    <main className="app" data-screen={screen}>
      <h1 className="only-desktop">Haz un swap. Mira cómo te lo muerden.</h1>

      <section className="screen welcome" data-name="welcome">
        <h1>Haz un swap.<br />Mira cómo te<br />lo muerden.</h1>
        <p>Aprende cómo atacan los bots, con dinero de prueba.</p>
        <button type="button" className="button button-light" onClick={() => go("swap")}>
          Empezar <Icon name="right" size={20} />
        </button>
        <CoinStack className="coin-stack" />
      </section>

      <div className="columns">
        <section className="screen" data-name="swap">
          <SwapPanel
            amount={amount}
            mode={mode}
            sim={sim}
            onAmount={setAmount}
            onMode={setMode}
            onLaunch={launch}
          />
        </section>
        <section className="screen" data-name="attack">
          <AttackPanel
            amount={amount}
            mode={mode}
            sim={sim}
            step={step}
            onBack={back}
            onNext={() => setStep(step + 1)}
            onResult={() => go("result")}
            onReplay={() => setStep(1)}
          />
        </section>
        <section className="screen screen-result" data-name="result">
          <ResultPanel amount={amount} mode={mode} sim={sim} finished={step === 3} onRetry={() => go("swap")} />
        </section>
      </div>
    </main>
  );
}