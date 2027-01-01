# Sandwich Arena

*[Versión en español](README.es.md)*

**Write a bot, sandwich the victim, climb an on-chain leaderboard.** Sandwich Arena is a swap game about MEV: anyone can deploy a bot on Sepolia and pit it against five surprise orders. The arena measures how close each attack gets to the theoretical maximum.

![Sandwich Arena home page](docs/arena.png)

Built as a project for a Master's in Blockchain Development. The hard part is not the swap: it is that **the arena executes code written by strangers**. See the [threat model](docs/threat-model.md).

> Testnet only. Educational project, not externally audited. Do not use it with real funds.

## How a duel works

1. The arena lends the bot 10 aETH and resets a pool of 100 aETH / 300,000 aUSD (`x * y = k`, no fees).
2. The bot sees the victim's order and plays its turn: `beforeSwap(order)`.
3. The victim swaps, or the order is cancelled if the bot pushed the price past its limit.
4. The bot plays its second turn, `afterSwap()`, and must end up with at least the 10 aETH it borrowed.
5. This repeats for five orders. Size (1 to 20 aETH) and tolerance (0.30% to 3.00%) change every time.

**Score** = what the victim lost / the most it could have lost, averaged over the five orders. Ties are broken by gas used.

![Replay of a real duel on Sepolia](docs/duel.png)

The house bot always scores 100%. The attack it needs comes from solving `X² + a·X − k·a/m = 0`, where `a` is the order size, `m` the victim's minimum output and `X` the pool reserve when the victim arrives. Beating it is a gas golf problem: it uses 51,640 gas per duel.

## Write your own bot

Save it as `contracts/src/MyBot.sol`:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {IArena} from "./interfaces/IArena.sol";
import {IArenaBot, Order} from "./interfaces/IArenaBot.sol";

contract MyBot is IArenaBot {
    // Optional: shown on the leaderboard
    string public constant name = "My bot";

    function beforeSwap(Order calldata order) external {
        // Your strategy goes here. This one always sells the same amount.
        IArena(msg.sender).sell(0.1 ether);
    }

    function afterSwap() external {
        IArena arena = IArena(msg.sender);
        arena.buy(arena.botUsd());
    }
}
```

Deploy it, using a test-only account already imported with `cast wallet import`:

```bash
cd contracts
forge create src/MyBot.sol:MyBot --rpc-url sepolia --account YOUR_ACCOUNT --broadcast
```

Then paste its address in the **Tu bot** page. The dry run is free and needs no wallet.

## Deployed on Sepolia

| Contract | Address |
|---|---|
| Arena | [`0xd7b4004eA35E720F11536AB2481E036Ea3d97AC4`](https://sepolia.etherscan.io/address/0xd7b4004eA35E720F11536AB2481E036Ea3d97AC4) |
| HouseBot | [`0x7F68917aF9E9b46c4c0F84917013C4c2De09413f`](https://sepolia.etherscan.io/address/0x7F68917aF9E9b46c4c0F84917013C4c2De09413f) |
| ArenaPool | [`0x4c3696Fae5C0fEf74C273D3f8A4cc66aA080F721`](https://sepolia.etherscan.io/address/0x4c3696Fae5C0fEf74C273D3f8A4cc66aA080F721) |
| aETH | [`0xc0d29904B5d64D80055652155dA252F14c45DfA9`](https://sepolia.etherscan.io/address/0xc0d29904B5d64D80055652155dA252F14c45DfA9) |
| aUSD | [`0xDa2dC030527F33F2E3dA8F8CdBb78759d27A2d98`](https://sepolia.etherscan.io/address/0xDa2dC030527F33F2E3dA8F8CdBb78759d27A2d98) |

The [first duel](https://sepolia.etherscan.io/tx/0x5d03c095607292262dc09d91222caa084292bd8d32bc821fd36360c428fb29e6) was played by the house bot.

## Repository

```
contracts/   Foundry project
  src/Arena.sol             duels, scoring and leaderboard
  src/bots/HouseBot.sol     the optimal bot
  src/interfaces/           what a bot must implement and can call
  src/ArenaPool.sol         standalone ERC-20 pool with slippage and deadline
  test/                     unit, fuzz and invariant tests, plus cheating bots
web/         Next.js app (wagmi, viem)
docs/        threat model
```

Code comments and the interface are in Spanish.

## Run it locally

You need [Foundry](https://book.getfoundry.sh) and Node 20.9 or later.

```bash
# Contracts
cd contracts
forge install foundry-rs/forge-std OpenZeppelin/openzeppelin-contracts@v5.1.0 --no-git
forge test

# Web
cd ../web
npm install
npm run dev
```

## Tests

- 40 test functions: unit tests, fuzzing (1,000 runs) and invariants (5,000 random swaps). Recent Foundry versions may group the two invariants and report 39.
- Nine bots and callers that try to cheat: reentrancy, gas burning, infinite loops, return bombs, keeping the loan, overdrafts, trading through an accomplice, and retrying from a contract or a constructor.
- 100% line coverage on `Arena.sol` and `HouseBot.sol`.
- Manual mutation testing: 11 rules were removed or broken on purpose. Tests caught ten of them, one only after adding a test that was missing. The eleventh changed how overdrafts are rejected, but gave the bot no advantage.

## Roadmap

- **Sealed batch:** commit-reveal orders that settle at a single price. The boss no bot should be able to beat.
- Connect the learning section, currently a simulation, to the deployed `ArenaPool`.

## Author

Ainhoa López Perelló ([GitHub](https://github.com/Noahlp125)). Released under the [MIT license](LICENSE).
