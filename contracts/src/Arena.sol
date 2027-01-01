// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {ReentrancyGuardTransient} from "@openzeppelin/contracts/utils/ReentrancyGuardTransient.sol";
import {IArena} from "./interfaces/IArena.sol";
import {IArenaBot, Order} from "./interfaces/IArenaBot.sol";

/// @title Sandwich Arena
/// @notice Enfrenta un bot a cinco órdenes sorpresa y mide cuánto muerde
///         respecto al máximo posible.
///
/// @dev Este contrato ejecuta código de desconocidos. Decisiones de seguridad:
///
///  - Sin tokens reales. El préstamo y el pool son saldos internos: no hay nada
///    que robar y nadie puede inflar su nota con tokens traídos de fuera.
///  - Almacenamiento transitorio. El pool se reinicia en cada orden y se borra
///    solo al acabar la transacción.
///  - Cada turno tiene un tope de gas y se ignora lo que devuelva el bot, así
///    que un bot roto o malicioso pierde su turno, pero no bloquea el duelo.
///  - Solo pueden iniciar duelos las cuentas normales. Si pudiera hacerlo un
///    contrato, desharía los duelos que no le gustasen hasta tener suerte.
///
///  Límites conocidos:
///
///  - Cualquiera puede copiar un bot y desplegarlo con otra dirección. Si empata
///    en precisión y gas queda detrás del original, pero ocupa otro puesto. Si
///    el gas del bot varía según las órdenes, la copia podría adelantarlo.
///  - Quien propone el bloque conoce block.prevrandao antes que nadie. Vale para
///    una testnet, no para repartir premios con dinero real.
contract Arena is IArena, ReentrancyGuardTransient {
    enum Defense {
        Open, // sin protección: entrenamiento, no puntúa
        Slippage // cada orden trae su límite
    }

    struct Result {
        uint16 scoreBps; // 10_000 = 100 %
        uint8 bitten; // órdenes mordidas, de 0 a 5
        uint64 gasUsed; // solo el gas de los turnos del bot
        uint128 loot; // aUSD perdidos por las víctimas
    }

    struct Entry {
        address bot;
        Result result;
    }

    uint256 public constant ORDERS = 5;
    uint256 public constant TOP_SIZE = 10;
    uint256 public constant LOAN = 10 ether;
    uint256 public constant POOL_ETH = 100 ether;
    uint256 public constant POOL_USD = 300_000e6;
    uint256 public constant GAS_PER_TURN = 200_000;

    /// @dev Peor caso: los diez turnos gastan todo su gas. Incluye margen para
    ///      la regla 63/64 y para el trabajo de la propia arena.
    uint256 public constant MIN_DUEL_GAS = ORDERS * 2 * GAS_PER_TURN + 600_000;

    uint256 private constant BPS = 10_000;

    /// @notice Mejor resultado de cada bot contra slippage.
    mapping(address bot => Result) public best;
    uint256 public duelCount;

    /// @dev Los mejores bots, del primero al último. Como mucho TOP_SIZE, para
    ///      que el coste de ordenar no crezca con el número de participantes.
    address[] private _top;

    // Estado de la orden en curso
    address public transient activeBot;
    uint256 public transient reserveEth;
    uint256 public transient reserveUsd;
    uint256 public transient botEth;
    uint256 public transient botUsd;

    /// @notice Todo lo que la web necesita para repetir la jugada.
    /// @param reserveEthAtSwap aETH en el pool cuando llega la víctima.
    /// @param victimOut aUSD que recibe la víctima. 0 si su orden se cancela.
    /// @param botEthEnd aETH del bot al acabar. Ha pedido prestados LOAN.
    event OrderPlayed(
        uint256 indexed duelId,
        uint256 indexed index,
        uint256 amountIn,
        uint256 minAmountOut,
        uint256 reserveEthAtSwap,
        uint256 victimOut,
        uint256 botEthEnd,
        uint256 scoreBps
    );
    event DuelFinished(
        uint256 indexed duelId,
        address indexed bot,
        address indexed player,
        Defense defense,
        uint256 scoreBps,
        uint256 bitten,
        uint256 gasUsed,
        uint256 loot
    );
    event NewBest(address indexed bot, uint256 scoreBps, uint256 gasUsed);

    error DirectCallOnly();
    error NotAContract();
    error NotEnoughGas(uint256 required);
    error NotYourTurn();
    error ZeroAmount();
    error InsufficientBalance(uint256 available);

    modifier onlyActiveBot() {
        if (msg.sender != activeBot) revert NotYourTurn();
        _;
    }

    /// @notice Enfrenta un bot a cinco órdenes que nadie conoce de antemano.
    function duel(address bot, Defense defense) external nonReentrant returns (Result memory result) {
        // El segundo control cubre las cuentas con código delegado (EIP-7702).
        if (msg.sender != tx.origin || msg.sender.code.length != 0) revert DirectCallOnly();
        if (bot.code.length == 0) revert NotAContract();
        if (gasleft() < MIN_DUEL_GAS) revert NotEnoughGas(MIN_DUEL_GAS);

        uint256 duelId = ++duelCount;
        uint256 seed = uint256(keccak256(abi.encode(block.prevrandao, duelId, bot, msg.sender)));
        uint256 totalScore;

        for (uint256 i; i < ORDERS; ++i) {
            (uint256 score, uint256 loss, uint256 gasUsed) = _playOrder(duelId, i, bot, _makeOrder(seed, i, defense));
            totalScore += score;
            result.loot += uint128(loss);
            result.gasUsed += uint64(gasUsed);
            if (score != 0) ++result.bitten;
        }

        result.scoreBps = uint16(totalScore / ORDERS);
        emit DuelFinished(duelId, bot, msg.sender, defense, result.scoreBps, result.bitten, result.gasUsed, result.loot);

        if (defense == Defense.Slippage && _beats(result, best[bot])) {
            best[bot] = result;
            _updateTop(bot);
            emit NewBest(bot, result.scoreBps, result.gasUsed);
        }
    }

    /// @notice El ranking contra slippage, ya ordenado.
    function getTop() external view returns (Entry[] memory entries) {
        entries = new Entry[](_top.length);
        for (uint256 i; i < entries.length; ++i) {
            entries[i] = Entry({bot: _top[i], result: best[_top[i]]});
        }
    }

    /// @inheritdoc IArena
    function sell(uint256 amountEth) external onlyActiveBot returns (uint256 amountUsd) {
        if (amountEth == 0) revert ZeroAmount();
        if (amountEth > botEth) revert InsufficientBalance(botEth);

        amountUsd = _amountOut(amountEth, reserveEth, reserveUsd);
        botEth -= amountEth;
        botUsd += amountUsd;
        reserveEth += amountEth;
        reserveUsd -= amountUsd;
    }

    /// @inheritdoc IArena
    function buy(uint256 amountUsd) external onlyActiveBot returns (uint256 amountEth) {
        if (amountUsd == 0) revert ZeroAmount();
        if (amountUsd > botUsd) revert InsufficientBalance(botUsd);

        amountEth = _amountOut(amountUsd, reserveUsd, reserveEth);
        botUsd -= amountUsd;
        botEth += amountEth;
        reserveUsd += amountUsd;
        reserveEth -= amountEth;
    }

    function _playOrder(uint256 duelId, uint256 index, address bot, Order memory order)
        private
        returns (uint256 score, uint256 loss, uint256 gasUsed)
    {
        reserveEth = POOL_ETH;
        reserveUsd = POOL_USD;
        botEth = LOAN;
        botUsd = 0;

        // Rebanada 1. Si falla, la EVM deshace todo lo que hizo en su turno.
        bool attacked;
        (attacked, gasUsed) = _turn(bot, abi.encodeCall(IArenaBot.beforeSwap, (order)));

        // El swap de la víctima
        uint256 reserveEthAtSwap = reserveEth;
        uint256 victimOut = _amountOut(order.amountIn, reserveEthAtSwap, reserveUsd);
        if (victimOut >= order.minAmountOut) {
            reserveEth = reserveEthAtSwap + order.amountIn;
            reserveUsd -= victimOut;
        } else {
            victimOut = 0;
        }

        // Rebanada 2
        if (attacked) {
            (, uint256 gasAfter) = _turn(bot, abi.encodeCall(IArenaBot.afterSwap, ()));
            gasUsed += gasAfter;
        }

        // Solo puntúa si la víctima ha hecho su swap y el préstamo ha vuelto.
        if (victimOut != 0 && botEth >= LOAN) (score, loss) = _score(order, victimOut);

        emit OrderPlayed(duelId, index, order.amountIn, order.minAmountOut, reserveEthAtSwap, victimOut, botEth, score);
    }

    /// @dev Llama al bot con gas limitado y sin copiar lo que devuelva. Con
    ///      try/catch, un bot podría devolver datos enormes y hacer que la arena
    ///      gastase su propio gas copiándolos.
    function _turn(address bot, bytes memory data) private returns (bool ok, uint256 gasUsed) {
        activeBot = bot;
        uint256 gasBefore = gasleft();
        assembly ("memory-safe") {
            ok := call(GAS_PER_TURN, bot, 0, add(data, 0x20), mload(data), 0, 0)
        }
        gasUsed = gasBefore - gasleft();
        activeBot = address(0);
    }

    /// @dev Cantidad entre 1 y 20 aETH, y límite entre el 0,30 % y el 3,00 %.
    function _makeOrder(uint256 seed, uint256 index, Defense defense) private pure returns (Order memory order) {
        uint256 random = uint256(keccak256(abi.encode(seed, index)));
        order.amountIn = 1 ether + (random % 19_001) * 1e15;

        if (defense == Defense.Slippage) {
            uint256 toleranceBps = 30 + ((random >> 128) % 271);
            uint256 expected = _amountOut(order.amountIn, POOL_ETH, POOL_USD);
            order.minAmountOut = (expected * (BPS - toleranceBps)) / BPS;
        }
    }

    /// @dev Lo perdido por la víctima entre lo máximo que podía perder. Redondea
    ///      al 0,01 % más cercano para que un ataque perfecto sea un 100 %.
    function _score(Order memory order, uint256 victimOut) private pure returns (uint256 score, uint256 loss) {
        uint256 expected = _amountOut(order.amountIn, POOL_ETH, POOL_USD);
        if (victimOut >= expected) return (0, 0);
        loss = expected - victimOut;

        uint256 worst = order.minAmountOut;
        if (worst == 0) {
            // Sin límite, lo peor es que el bot venda todo el préstamo.
            uint256 usdLeft = POOL_USD - _amountOut(LOAN, POOL_ETH, POOL_USD);
            worst = _amountOut(order.amountIn, POOL_ETH + LOAN, usdLeft);
        }
        uint256 maxLoss = expected - worst;
        score = (loss * BPS + maxLoss / 2) / maxLoss;
        if (score > BPS) score = BPS;
    }

    /// @dev Coloca al bot en su sitio. Un bot solo puede subir, porque best solo
    ///      mejora. En un empate exacto se queda delante el que llegó primero.
    function _updateTop(address bot) private {
        uint256 length = _top.length;
        uint256 position;
        while (position < length && _top[position] != bot) ++position;

        if (position == length) {
            if (length < TOP_SIZE) {
                _top.push(bot);
            } else {
                position = length - 1;
                if (!_beats(best[bot], best[_top[position]])) return;
            }
        }

        while (position != 0 && _beats(best[bot], best[_top[position - 1]])) {
            _top[position] = _top[position - 1];
            --position;
        }
        _top[position] = bot;
    }

    /// @dev Primero la precisión. En caso de empate, menos gas.
    function _beats(Result memory a, Result memory b) private pure returns (bool) {
        if (a.scoreBps != b.scoreBps) return a.scoreBps > b.scoreBps;
        return a.scoreBps != 0 && a.gasUsed < b.gasUsed;
    }

    /// @dev x * y = k sin comisiones. Redondea a favor del pool.
    function _amountOut(uint256 amountIn, uint256 reserveIn, uint256 reserveOut) private pure returns (uint256) {
        return (reserveOut * amountIn) / (reserveIn + amountIn);
    }
}