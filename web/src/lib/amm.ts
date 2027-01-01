// La misma matemática que ArenaPool.sol: x * y = k, sin comisiones.
// De momento la web simula el ataque aquí. En el siguiente bloque leerá Sepolia.

export type Mode = "open" | "slip" | "sealed";

export const POOL_ETH = 100;
export const POOL_USDC = 300_000;
export const START_PRICE = POOL_USDC / POOL_ETH;
export const MAX_SLIPPAGE = 0.01;

const K = POOL_ETH * POOL_USDC;

/** Precio del ETH cuando el pool tiene `eth` dentro. */
const priceAt = (eth: number) => K / (eth * eth);

export type Simulation = {
  /** Lo que recibirías sin ataque. */
  expected: number;
  /** Lo que habrías recibido con el bot delante. */
  attacked: number;
  /** Lo que recibes de verdad con la protección elegida. */
  received: number;
  /** USDC que te quita el bot. */
  stolen: number;
  /** ETH que gana el bot. */
  botProfit: number;
  /** Precio del ETH al empezar y después de cada paso. */
  prices: [number, number, number, number];
};

/** El bot ataca con la misma cantidad que tú, como en Sandwich.t.sol. */
export function simulate(amount: number, mode: Mode): Simulation {
  const expected = POOL_USDC - K / (POOL_ETH + amount);

  const usdcAfterBot = K / (POOL_ETH + amount);
  const usdcAfterYou = K / (POOL_ETH + 2 * amount);
  const attacked = usdcAfterBot - usdcAfterYou;

  const ethAtEnd = K / (usdcAfterYou + expected);
  const botProfit = POOL_ETH + 2 * amount - ethAtEnd - amount;

  const afterOneSale = priceAt(POOL_ETH + amount);

  if (mode === "open") {
    return {
      expected,
      attacked,
      received: attacked,
      stolen: expected - attacked,
      botProfit,
      prices: [START_PRICE, afterOneSale, priceAt(POOL_ETH + 2 * amount), priceAt(ethAtEnd)],
    };
  }

  // Con slippage, tu swap se cancela si el ataque empeora el precio más del 1 %.
  // Pasa incluso con 1 ETH, la cantidad mínima de la app.
  if (mode === "slip") {
    return {
      expected,
      attacked,
      received: 0,
      stolen: 0,
      botProfit: 0,
      prices: [START_PRICE, afterOneSale, afterOneSale, START_PRICE],
    };
  }

  return {
    expected,
    attacked,
    received: expected,
    stolen: 0,
    botProfit: 0,
    prices: [START_PRICE, START_PRICE, START_PRICE, afterOneSale],
  };
}

/** Formato español: 27273 -> "27.273". */
export function format(value: number, decimals = 0): string {
  const [whole, fraction] = value.toFixed(decimals).split(".");
  const grouped = whole.replace(/\B(?=(\d{3})+(?!\d))/g, ".");
  return fraction ? `${grouped},${fraction}` : grouped;
}