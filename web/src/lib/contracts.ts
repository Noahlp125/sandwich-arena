import { parseAbi, type Address, type Hash } from "viem";

// Desplegados en Sepolia con contracts/script/Deploy.s.sol.
// Son datos públicos: aquí nunca va ninguna clave.
export const ARENA: Address = "0xd7b4004eA35E720F11536AB2481E036Ea3d97AC4";
export const HOUSE_BOT: Address = "0x7F68917aF9E9b46c4c0F84917013C4c2De09413f";

/** El primer duelo de la arena. Se enseña cuando no se ha elegido ninguno. */
export const FIRST_DUEL: Hash = "0x5d03c095607292262dc09d91222caa084292bd8d32bc821fd36360c428fb29e6";

/** La arena exige 2,6 millones por si el bot lo gasta todo. Lo que sobra se devuelve. */
export const DUEL_GAS = 3_000_000n;

export const EXPLORER = "https://sepolia.etherscan.io";

/** Mismo orden que el enum Defense de Arena.sol. */
export const DEFENSE = { open: 0, slippage: 1 } as const;
export type Defense = keyof typeof DEFENSE;

export const arenaAbi = parseAbi([
  "struct Result { uint16 scoreBps; uint8 bitten; uint64 gasUsed; uint128 loot; }",
  "struct Entry { address bot; Result result; }",
  "function duel(address bot, uint8 defense) returns (Result result)",
  "function getTop() view returns (Entry[] entries)",
  "event OrderPlayed(uint256 indexed duelId, uint256 indexed index, uint256 amountIn, uint256 minAmountOut, uint256 reserveEthAtSwap, uint256 victimOut, uint256 botEthEnd, uint256 scoreBps)",
  "event DuelFinished(uint256 indexed duelId, address indexed bot, address indexed player, uint8 defense, uint256 scoreBps, uint256 bitten, uint256 gasUsed, uint256 loot)",
  "error DirectCallOnly()",
  "error NotAContract()",
  "error NotEnoughGas(uint256 required)",
]);

export const botAbi = parseAbi(["function name() view returns (string)"]);
