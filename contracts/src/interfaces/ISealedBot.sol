// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

/// @title Bot para el lote sellado
interface ISealedBot {
    /// @notice Cuánto aETH vendes en cada uno de los cinco lotes, de 0 a 10.
    /// @dev Decides a ciegas: las órdenes de las víctimas todavía no existen.
    function sealedAttack() external returns (uint256[5] memory amounts);
}
