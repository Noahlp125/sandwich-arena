import Link from "next/link";
import { Coin } from "./Coin";
import { Icon } from "./Icon";
import { Ranking } from "./Ranking";

export function Home() {
  return (
    <main className="page">
      <section className="hero">
        <div>
          <h1>¿Puede tu bot morder este swap?</h1>
          <p>Prográmalo en Solidity, enfréntalo a tres defensas y entra en el ranking.</p>
          <div className="row">
            <Link href="/tu-bot" className="button button-light">Crear mi bot</Link>
            <Link href="/duelo" className="button button-glass">Ver un duelo</Link>
          </div>
        </div>
        <Coin bite={0.24} className="hero-coin" />
      </section>

      <section className="block">
        <h2>Elige defensa</h2>
        <div className="cards">
          <article className="glass card">
            <div className="between"><Icon name="noShield" size={32} /><strong>Entrenamiento</strong></div>
            <h3>Sin proteger</h3>
            <p>La víctima acepta cualquier precio. Sirve para aprender, no puntúa.</p>
            <Link href="/duelo?defensa=open" className="button button-glass button-small">Entrenar</Link>
          </article>
          <article className="card card-main">
            <div className="between"><Icon name="percent" size={32} /><strong>Puntúa</strong></div>
            <h3>Slippage</h3>
            <p>Cada orden tolera un límite distinto. Si te pasas, se cancela y no muerdes nada.</p>
            <Link href="/duelo" className="button button-light button-small">Lanzar un duelo</Link>
          </article>
          <article className="glass card">
            <div className="between"><Icon name="lock" size={32} /><strong>El jefe final</strong></div>
            <h3>Lote sellado</h3>
            <p>Las órdenes van ocultas. Si algún bot consigue morder aquí, habrá roto la defensa.</p>
            <button type="button" disabled className="button button-glass button-small">Llega en la fase 2</button>
          </article>
        </div>
      </section>

      <Ranking />
    </main>
  );
}