# Sandwich Arena

*[English version](README.md)*

**Programa un bot, hazle un sándwich a la víctima y sube en un ranking en la cadena.** Sandwich Arena es un juego de swaps sobre MEV: cualquiera puede desplegar un bot en Sepolia y enfrentarlo a cinco órdenes sorpresa. La arena mide cuánto se acerca cada ataque al máximo teórico.

![Portada de Sandwich Arena](docs/arena.png)

Es un proyecto para un máster en desarrollo blockchain. Lo difícil no es el swap, sino que **la arena ejecuta código escrito por desconocidos**. Está explicado en el [modelo de amenazas](docs/modelo-de-amenazas.md).

> Solo para testnet. Proyecto educativo, sin auditoría externa. No lo uses con dinero real.

## Cómo funciona un duelo

1. La arena presta 10 aETH al bot y reinicia un pool de 100 aETH y 300.000 aUSD (`x * y = k`, sin comisiones).
2. El bot ve la orden de la víctima y juega su turno: `beforeSwap(order)`.
3. La víctima hace su swap, o la orden se cancela si el bot ha movido el precio más allá de su límite.
4. El bot juega su segundo turno, `afterSwap()`, y tiene que acabar con al menos los 10 aETH prestados.
5. Se repite con cinco órdenes. La cantidad (de 1 a 20 aETH) y el límite (del 0,30 % al 3,00 %) cambian siempre.

**Precisión** = lo que ha perdido la víctima entre lo máximo que podía perder, de media en las cinco órdenes. Los empates los gana quien gasta menos gas.

![Repetición de un duelo real en Sepolia](docs/duel.png)

La Casa siempre saca un 100 %. Calcula el ataque resolviendo `X² + a·X − k·a/m = 0`, donde `a` es la cantidad de la orden, `m` el mínimo que acepta la víctima y `X` la reserva del pool cuando ella llega. Ganarle es cuestión de ahorrar gas: gasta 51.640 por duelo.

## Programa tu bot

Guárdalo como `contracts/src/MyBot.sol`:

```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {IArena} from "./interfaces/IArena.sol";
import {IArenaBot, Order} from "./interfaces/IArenaBot.sol";

contract MyBot is IArenaBot {
    // Opcional: sale en el ranking
    string public constant name = "Mi bot";

    function beforeSwap(Order calldata order) external {
        // Aquí va tu estrategia. Esta vende siempre la misma cantidad.
        IArena(msg.sender).sell(0.1 ether);
    }

    function afterSwap() external {
        IArena arena = IArena(msg.sender);
        arena.buy(arena.botUsd());
    }
}
```

Despliégalo con una cuenta solo de pruebas que ya hayas importado con `cast wallet import`:

```bash
cd contracts
forge create src/MyBot.sol:MyBot --rpc-url sepolia --account TU_CUENTA --broadcast
```

Después pega su dirección en la sección **Tu bot** de la web. El ensayo es gratis y no pide wallet.

## Desplegado en Sepolia

| Contrato | Dirección |
|---|---|
| Arena | [`0xd7b4004eA35E720F11536AB2481E036Ea3d97AC4`](https://sepolia.etherscan.io/address/0xd7b4004eA35E720F11536AB2481E036Ea3d97AC4) |
| HouseBot | [`0x7F68917aF9E9b46c4c0F84917013C4c2De09413f`](https://sepolia.etherscan.io/address/0x7F68917aF9E9b46c4c0F84917013C4c2De09413f) |
| ArenaPool | [`0x4c3696Fae5C0fEf74C273D3f8A4cc66aA080F721`](https://sepolia.etherscan.io/address/0x4c3696Fae5C0fEf74C273D3f8A4cc66aA080F721) |
| aETH | [`0xc0d29904B5d64D80055652155dA252F14c45DfA9`](https://sepolia.etherscan.io/address/0xc0d29904B5d64D80055652155dA252F14c45DfA9) |
| aUSD | [`0xDa2dC030527F33F2E3dA8F8CdBb78759d27A2d98`](https://sepolia.etherscan.io/address/0xDa2dC030527F33F2E3dA8F8CdBb78759d27A2d98) |

El [primer duelo](https://sepolia.etherscan.io/tx/0x5d03c095607292262dc09d91222caa084292bd8d32bc821fd36360c428fb29e6) lo jugó La Casa.

## Repositorio

```
contracts/   Proyecto de Foundry
  src/Arena.sol             duelos, puntuación y ranking
  src/bots/HouseBot.sol     el bot óptimo
  src/interfaces/           lo que implementa un bot y lo que puede usar
  src/ArenaPool.sol         pool ERC-20 aparte, con slippage y deadline
  test/                     tests unitarios, fuzzing, invariantes y bots tramposos
web/         Aplicación Next.js (wagmi, viem)
docs/        modelo de amenazas
```

## Ejecutarlo en local

Necesitas [Foundry](https://book.getfoundry.sh) y Node 20.9 o superior.

```bash
# Contratos
cd contracts
forge install foundry-rs/forge-std OpenZeppelin/openzeppelin-contracts@v5.1.0 --no-git
forge test

# Web
cd ../web
npm install
npm run dev
```

## Tests

- 40 funciones de test: unitarios, fuzzing (1.000 repeticiones) e invariantes (5.000 swaps aleatorios). Las versiones recientes de Foundry pueden agrupar los dos invariantes y mostrar 39.
- Nueve bots y llamadas que intentan hacer trampas: reentrada, gastar todo el gas, bucles infinitos, bombas de datos, quedarse el préstamo, vender de más, operar con un cómplice y reintentar desde un contrato o un constructor.
- Cobertura de líneas del 100 % en `Arena.sol` y `HouseBot.sol`.
- Pruebas de mutación a mano: se quitaron o rompieron 11 reglas a propósito. Los tests detectaron diez, una de ellas solo tras añadir un test que faltaba. La undécima cambiaba cómo se rechaza vender de más, pero no daba ventaja al bot.

## Próximos pasos

- **Lote sellado:** órdenes con commit-reveal que se ejecutan a un precio único. El jefe final, que ningún bot debería poder morder.
- Conectar la sección «Aprende», que ahora es una simulación, al `ArenaPool` desplegado.

## Autora

Ainhoa López Perelló ([GitHub](https://github.com/Noahlp125)). Publicado con [licencia MIT](LICENSE).
