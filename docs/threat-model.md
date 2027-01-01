# Threat model

*[Versión en español](modelo-de-amenazas.md)*

Scope: `Arena.sol` and the web app. `Arena.sol` calls contracts deployed by anyone, so **every bot is treated as hostile**.

## What we protect

1. **Fair scores.** A bot can only score by extracting value from the victim inside the pool.
2. **Availability.** A broken or malicious bot loses its turn, never the whole arena.
3. **Leaderboard integrity.** Sorted, without duplicates and bounded in size.

No real value is at stake: the arena holds no tokens and no ETH.

## Who might attack

| Actor | Controls |
|---|---|
| Bot author | All the code that runs during the bot's two turns |
| Player | The account that starts the duel, its gas limit and when it is sent |
| Block proposer | `block.prevrandao` and transaction ordering |
| Visitor to the web app | The URL, the inputs and the bot's `name()` |

## Threats and mitigations

| Threat | Mitigation | Test |
|---|---|---|
| Start another duel during a turn | `nonReentrant` with transient storage | `test_Trampa_Reentrar` |
| Burn all the gas to block the duel | Each turn is capped at 200,000 gas and the duel requires enough gas for the worst case upfront | `test_Trampa_GastarTodoElGas`, `test_Trampa_BucleInfinito` |
| Return huge data so the arena pays to copy it | Low-level `call` that copies no return data | `test_Trampa_BombaDeDatos` |
| Keep the loan | No score unless the bot ends with at least 10 aETH | `test_Trampa_QuedarseElPrestamo` |
| Sell more than it was lent | Balance check and checked arithmetic | `test_Trampa_VenderDeMas` |
| Inflate the score with outside tokens | Impossible by design: balances are internal, there are no tokens | None needed |
| Trade outside its turn or through another contract | Only `activeBot` can call `sell` and `buy` | `test_Trampa_OperarFueraDeTurno`, `test_Trampa_UsarUnComplice` |
| Revert unlucky duels from a contract and retry for free | The caller must be `tx.origin` and have no code, which also covers constructors and EIP-7702 accounts | `test_Trampa_RepetirHastaTenerSuerte`, `test_Trampa_DesdeUnConstructor`, `test_Trampa_CuentaConCodigoDelegado` |
| Send too little gas so a bot fails | `NotEnoughGas`, and only the best result is stored | `test_Trampa_DarPocoGas` |
| Make sorting more expensive with many bots | The leaderboard never exceeds ten entries | `testFuzz_SiempreBienOrdenado` |
| Impersonate the house bot or inject HTML through `name()` | The web app identifies the house by address, strips invisible characters, trims the name and renders it as text | Checked by hand in a local copy |
| Emit fake arena events from a bot | The web app only reads events emitted by the arena address | Not automated |

## Accepted risks

- **The proposer knows `block.prevrandao` first**, and could choose whether to include a duel. Acceptable on a testnet; real prizes would need a VRF or commit-reveal.
- **Atomic bundles can discard bad duels.** A private bundle may include a second transaction that fails if the score is low, so neither is included. `tx.origin` does not prevent this. The impact is limited: anyone can already repeat duels by paying gas, and luck cannot beat a bot that computes the exact attack.
- **Copies can take several places.** Anyone can redeploy someone else's bot. On an exact tie the copy stays behind the original, but it fills another slot. If a bot's gas use depends on the orders, a copy could overtake it.
- **Smart accounts cannot play.** This is the price of blocking free retries.
- **The gas margin is smaller on Sepolia than in local tests.** The first duel used 566,836 gas, against about 220,000 locally, while the bot's own gas was identical. The arena reserves 600,000 gas on top of the bot's turns. The worst case has not been measured on Sepolia, and the margin should be raised in the next deployment.
- **The web app depends on a public RPC.** If it fails or lies, the page shows wrong or missing data. The contract is the source of truth.

## Static analysis

Slither 0.11.6 on `src/`: 21 results, none of high severity. The five medium ones were reviewed:

| Finding | Assessment |
|---|---|
| `reentrancy-no-eth` in `SandwichBot.frontRun` | Only the owner can call it, and it only talks to our own pool, which is non-reentrant |
| `uninitialized-local` in `Arena.duel` | Intended: Solidity initialises `totalScore` to zero |
| `write-after-write` on `activeBot` | False positive: the bot runs between both writes |
| `unused-return` in `HouseBot` (two) | Intended: it reads its balance from the arena instead |

This is a self-review, not an independent audit.
