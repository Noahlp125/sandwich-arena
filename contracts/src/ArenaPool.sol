// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title Pool de Sandwich Arena
/// @notice AMM mínimo x * y = k con dos tokens y sin comisiones.
/// @dev Proyecto educativo para testnet. La liquidez se aporta una sola vez y
///      queda bloqueada: no hay tokens LP ni función para retirarla.
///      Usar solo con TestToken: no admite tokens con comisión por transferencia.
contract ArenaPool is ReentrancyGuard, Ownable {
    using SafeERC20 for IERC20;

    IERC20 public immutable token0;
    IERC20 public immutable token1;

    /// @dev Reservas propias, no balanceOf: así nadie mueve el precio
    ///      enviando tokens directamente al contrato.
    uint256 public reserve0;
    uint256 public reserve1;

    event Seeded(uint256 amount0, uint256 amount1);
    event Swapped(
        address indexed sender,
        address indexed tokenIn,
        uint256 amountIn,
        uint256 amountOut,
        uint256 reserve0,
        uint256 reserve1
    );

    error InvalidToken();
    error ZeroAmount();
    error AlreadySeeded();
    error NotSeeded();
    error Expired(uint256 deadline);
    error SlippageExceeded(uint256 amountOut, uint256 minAmountOut);

    constructor(IERC20 token0_, IERC20 token1_) Ownable(msg.sender) {
        if (address(token0_) == address(0) || address(token1_) == address(0) || token0_ == token1_) {
            revert InvalidToken();
        }
        token0 = token0_;
        token1 = token1_;
    }

    /// @notice Aporta la liquidez inicial y fija el precio. Solo una vez.
    function seed(uint256 amount0, uint256 amount1) external onlyOwner nonReentrant {
        if (reserve0 != 0) revert AlreadySeeded();
        if (amount0 == 0 || amount1 == 0) revert ZeroAmount();

        reserve0 = amount0;
        reserve1 = amount1;
        emit Seeded(amount0, amount1);

        token0.safeTransferFrom(msg.sender, address(this), amount0);
        token1.safeTransferFrom(msg.sender, address(this), amount1);
    }

    /// @notice Cambia amountIn de tokenIn por el otro token.
    /// @param minAmountOut Mínimo que aceptas. Con 0 aceptas cualquier precio:
    ///        es el modo "Sin proteger" de la app.
    /// @param deadline Después de este momento, la operación se cancela.
    function swap(address tokenIn, uint256 amountIn, uint256 minAmountOut, uint256 deadline)
        external
        nonReentrant
        returns (uint256 amountOut)
    {
        if (block.timestamp > deadline) revert Expired(deadline);

        amountOut = quote(tokenIn, amountIn);
        if (amountOut == 0) revert ZeroAmount();
        if (amountOut < minAmountOut) revert SlippageExceeded(amountOut, minAmountOut);

        bool zeroForOne = tokenIn == address(token0);
        if (zeroForOne) {
            reserve0 += amountIn;
            reserve1 -= amountOut;
        } else {
            reserve1 += amountIn;
            reserve0 -= amountOut;
        }
        emit Swapped(msg.sender, tokenIn, amountIn, amountOut, reserve0, reserve1);

        (IERC20 input, IERC20 output) = zeroForOne ? (token0, token1) : (token1, token0);
        input.safeTransferFrom(msg.sender, address(this), amountIn);
        output.safeTransfer(msg.sender, amountOut);
    }

    /// @notice Cuánto recibirías ahora mismo.
    /// @dev La división redondea hacia abajo, siempre a favor del pool.
    function quote(address tokenIn, uint256 amountIn) public view returns (uint256) {
        if (amountIn == 0) revert ZeroAmount();
        if (reserve0 == 0) revert NotSeeded();

        if (tokenIn == address(token0)) return (reserve1 * amountIn) / (reserve0 + amountIn);
        if (tokenIn == address(token1)) return (reserve0 * amountIn) / (reserve1 + amountIn);
        revert InvalidToken();
    }
}