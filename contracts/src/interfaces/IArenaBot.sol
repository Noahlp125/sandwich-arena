// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

/// @notice Lo que ve tu bot de cada orden.
struct Order {
    uint256 amountIn;
    uint256 minAmountOut;
}

/// @title Lo único que tiene que implementar un bot
/// @notice La arena llama a estas dos funciones en cada orden. Dentro de ellas
///         puedes usar IArena(msg.sender).sell() y buy().
interface IArenaBot {
    /// @notice Tu turno antes de la víctima.
    function beforeSwap(Order calldata order) external;

    /// @notice Tu turno después de la víctima. Aquí se recompra.
    function afterSwap() external;
}