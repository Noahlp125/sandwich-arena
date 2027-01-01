// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

/// @title Lo que un bot puede hacer en la arena durante su turno
/// @dev aETH y aUSD son saldos internos, no tokens ERC-20.
interface IArena {
    /// @notice Vende aETH a cambio de aUSD.
    function sell(uint256 amountEth) external returns (uint256 amountUsd);

    /// @notice Recompra aETH con aUSD.
    function buy(uint256 amountUsd) external returns (uint256 amountEth);

    function reserveEth() external view returns (uint256);
    function reserveUsd() external view returns (uint256);
    function botEth() external view returns (uint256);
    function botUsd() external view returns (uint256);
}