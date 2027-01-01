// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Math} from "@openzeppelin/contracts/utils/math/Math.sol";
import {IArena} from "../interfaces/IArena.sol";
import {IArenaBot, Order} from "../interfaces/IArenaBot.sol";

/// @title La Casa
/// @notice Calcula el ataque más grande que la víctima todavía acepta.
///
/// @dev Si el pool tiene X aETH cuando llega la víctima, ella recibe
///      k * a / (X * (X + a)). Igualando eso a su mínimo m sale una ecuación de
///      segundo grado, X² + a·X − k·a/m = 0, y su solución positiva es
///      X = (√(a² + 4·k·a/m) − a) / 2. El ataque es X menos lo que ya había.
contract HouseBot is IArenaBot {
    /// @notice Opcional. Si tu bot tiene name(), la web lo usa en el ranking.
    string public constant name = "La Casa";

    function beforeSwap(Order calldata order) external {
        IArena arena = IArena(msg.sender);
        uint256 attack = arena.botEth();

        if (order.minAmountOut != 0) {
            uint256 a = order.amountIn;
            uint256 reserve = arena.reserveEth();
            uint256 k = reserve * arena.reserveUsd();
            uint256 target = (Math.sqrt(a * a + (4 * k * a) / order.minAmountOut) - a) / 2;
            attack = Math.min(attack, target - reserve);
        }
        arena.sell(attack);
    }

    function afterSwap() external {
        IArena arena = IArena(msg.sender);
        arena.buy(arena.botUsd());
    }
}