"use client";

import { useMemo, useState } from "react";
import { simulate, type Mode } from "@/lib/amm";
import { AttackPanel } from "./AttackPanel";
import { Coin, CoinStack } from "./Coin";
import { Icon, type IconName } from "./Icon";
import { ResultPanel } from "./ResultPanel";
import { SwapPanel, Token } from "./SwapPanel";

type Screen = "welcome" | "home" | "swap" | "attack" | "result";

const TABS: { screen: Screen; name: string; icon: IconName }[] = [
  { screen: "home", name: "Cartera", icon: "wallet" },
  { screen: "swap", name: "Swap", icon: "swap" },
  { screen: "attack", name: "Ataque", icon: "bolt" },
];

/**
 * En móvil se ve una pantalla cada vez (la que diga `screen`).
 * En PC, globals.css muestra swap, ataque y resultado a la vez.
 */
export function Arena() {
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
      <header className="topbar only-desktop">
        <strong>Sandwich Arena</strong>
        <div className="topbar-right">
          <span className="chip">24 ETH y 10.000 USDC de prueba</span>
          <button type="button" className="button button-light button-small" disabled>Conectar wallet</button>
        </div>
      </header>
      <h1 className="only-desktop">Haz un swap. Mira cómo te lo muerden.</h1>

      <section className="screen welcome" data-name="welcome">
        <h1>Haz un swap.<br />Mira cómo te<br />lo muerden.</h1>
        <p>Aprende cómo atacan los bots, con dinero de prueba.</p>
        <button type="button" className="button button-light" onClick={() => go("home")}>
          Empezar <Icon name="right" size={20} />
        </button>
        <CoinStack className="coin-stack" />
      </section>

      <section className="screen" data-name="home">
        <div className="between">
          <strong className="brand">Sandwich Arena</strong>
          <span className="chip">Sepolia</span>
        </div>
        <div className="balance">
          <span className="muted">Saldo de prueba</span>
          <span>$82.000</span>
        </div>
        <div className="tiles">
          <button type="button" className="tile tile-main" onClick={() => go("swap")}><Icon name="swap" />Swap</button>
          <button type="button" className="tile" onClick={() => go("attack")}><Icon name="bolt" />Ataque</button>
          <button type="button" className="tile" disabled><Icon name="drop" />Tokens</button>
        </div>
        <button type="button" className="banner" onClick={() => go("swap")}>
          <strong>¿Llegará entero tu swap?</strong>
          <span>Ponlo a prueba</span>
          <Coin bite={0.22} />
        </button>
        <div className="holdings">
          <div className="glass"><Token symbol="ETH" /><div><strong>24 ETH</strong><span>$72.000</span></div></div>
          <div className="glass"><Token symbol="USDC" /><div><strong>10.000</strong><span>USDC</span></div></div>
        </div>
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

      {(screen === "home" || screen === "swap") && (
        <nav className="tabs" aria-label="Secciones">
          {TABS.map((tab) => (
            <button
              key={tab.screen}
              type="button"
              aria-label={tab.name}
              aria-current={screen === tab.screen ? "page" : undefined}
              onClick={() => go(tab.screen)}
            >
              <Icon name={tab.icon} />
              {screen === tab.screen && tab.name}
            </button>
          ))}
        </nav>
      )}
    </main>
  );
}