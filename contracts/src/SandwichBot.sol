// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ArenaPool} from "./ArenaPool.sol";

/// @title Bot de la demo
/// @notice Las dos rebanadas del sándwich, solo contra nuestro ArenaPool.
/// @dev No vigila la red: quien lo llama decide cuándo ataca.
contract SandwichBot is Ownable {
    using SafeERC20 for IERC20;

    ArenaPool public immutable pool;
    IERC20 public immutable token0;
    IERC20 public immutable token1;

    /// @notice Token1 conseguido en la primera rebanada, pendiente de recomprar.
    uint256 public pendingToken1;

    event FrontRun(uint256 token0Sold, uint256 token1Received);
    event BackRun(uint256 token1Sold, uint256 token0Received);

    error AttackInProgress();
    error NothingToClose();

    constructor(ArenaPool pool_) Ownable(msg.sender) {
        pool = pool_;
        token0 = pool_.token0();
        token1 = pool_.token1();
    }

    /// @notice Rebanada 1: vende antes que la víctima y hunde el precio.
    function frontRun(uint256 amount0) external onlyOwner returns (uint256 received) {
        if (pendingToken1 != 0) revert AttackInProgress();

        token0.forceApprove(address(pool), amount0);
        received = pool.swap(address(token0), amount0, 0, block.timestamp);
        pendingToken1 = received;
        emit FrontRun(amount0, received);
    }

    /// @notice Rebanada 2: recompra más barato después de la víctima.
    function backRun() external onlyOwner returns (uint256 received) {
        uint256 amount1 = pendingToken1;
        if (amount1 == 0) revert NothingToClose();

        pendingToken1 = 0;
        token1.forceApprove(address(pool), amount1);
        received = pool.swap(address(token1), amount1, 0, block.timestamp);
        emit BackRun(amount1, received);
    }

    function withdraw(IERC20 token, uint256 amount) external onlyOwner {
        token.safeTransfer(msg.sender, amount);
    }
}