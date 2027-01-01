import { formatUnits, isAddressEqual, parseEventLogs, type Address, type Log } from "viem";
import { POOL_ETH, POOL_USDC, START_PRICE } from "./amm";
import { ARENA, arenaAbi, type Defense } from "./contracts";

const K = POOL_ETH * POOL_USDC;
const LOAN = 10;

export type OrderView = {
  /** aETH que vende la víctima. */
  amount: number;
  /** Pérdida máxima que acepta, en %. null si acepta cualquier precio. */
  limit: number | null;
  /** De 0 a 100. */
  score: number;
  /** aETH que vendió el bot antes que la víctima, y lo que cobró en aUSD. */
  attack: number;
  attackUsd: number;
  /** aUSD que esperaba y que recibió la víctima. 0 si se canceló. */
  expected: number;
  received: number;
  /** aETH que gana o pierde el bot al acabar. */
  profit: number;
  /** Precio al empezar y después de cada paso. */
  prices: number[];
};

export type DuelView = {
  id: bigint;
  bot: Address;
  player: Address;
  defense: Defense;
  score: number;
  bitten: number;
  gasUsed: number;
  loot: number;
  orders: OrderView[];
};

const eth = (value: bigint) => Number(formatUnits(value, 18));
const usd = (value: bigint) => Number(formatUnits(value, 6));

/** Reconstruye un duelo con los eventos de su transacción. */
export function parseDuel(allLogs: Log[]): DuelView | null {
  // Un bot puede emitir eventos idénticos a los nuestros: solo valen los de la arena.
  const logs = parseEventLogs({
    abi: arenaAbi,
    logs: allLogs.filter((log) => isAddressEqual(log.address, ARENA)),
  });
  const finished = logs.find((log) => log.eventName === "DuelFinished");
  if (!finished) return null;

  const orders = logs
    .filter((log) => log.eventName === "OrderPlayed")
    .map(({ args }): OrderView => {
      const amount = eth(args.amountIn);
      const expected = (POOL_USDC * amount) / (POOL_ETH + amount);
      const received = usd(args.victimOut);
      const executed = args.victimOut !== 0n;

      const ethAtSwap = eth(args.reserveEthAtSwap);
      const usdAtSwap = K / ethAtSwap;
      const ethAfterSwap = ethAtSwap + (executed ? amount : 0);
      // El aETH no se crea ni se destruye: lo que no tiene el bot está en el pool.
      const botEnd = eth(args.botEthEnd);
      const ethAtEnd = POOL_ETH + LOAN + (executed ? amount : 0) - botEnd;
      const priceAt = (reserve: number) => K / (reserve * reserve);

      return {
        amount,
        limit: args.minAmountOut === 0n ? null : (1 - usd(args.minAmountOut) / expected) * 100,
        score: Number(args.scoreBps) / 100,
        attack: ethAtSwap - POOL_ETH,
        attackUsd: POOL_USDC - usdAtSwap,
        expected,
        received,
        profit: botEnd - LOAN,
        prices: [START_PRICE, priceAt(ethAtSwap), priceAt(ethAfterSwap), priceAt(ethAtEnd)],
      };
    });

  const { args } = finished;
  return {
    id: args.duelId,
    bot: args.bot,
    player: args.player,
    defense: args.defense === 0 ? "open" : "slippage",
    score: Number(args.scoreBps) / 100,
    bitten: Number(args.bitten),
    gasUsed: Number(args.gasUsed),
    loot: usd(args.loot),
    orders,
  };
}

export const shortAddress = (address: string) => `${address.slice(0, 6)}…${address.slice(-4)}`;