// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {ReentrancyGuardTransient} from "@openzeppelin/contracts/utils/ReentrancyGuardTransient.sol";
import {ISealedBot} from "./interfaces/ISealedBot.sol";

/// @title Lote sellado, el jefe final
/// @notice El bot fija sus ataques antes de que existan las órdenes de las
///         víctimas. Luego, todo el lote se ejecuta a un precio único.
///
/// @dev Por qué no se puede morder:
///
///  - En un lote con precio único el orden no importa: nadie va "antes".
///  - La víctima compra o vende, al azar, la misma cantidad de aETH. Si acierta
///    la dirección, el bot gana x·a/(X+x); si falla, pierde x·a/X, que siempre
///    es más. Atacar a ciegas pierde de media. La mejor jugada es no atacar.
///
///  Si la víctima solo vendiera, el bot ganaría siempre, aun con precio único.
///  Lo que protege no es solo el lote: es que nadie conozca la dirección.
///
///  Límites conocidos:
///
///  - Quien construye el bloque de la revelación puede probar variantes hasta
///    dar con un blockhash que le convenga. Vale para una testnet.
///  - La última derrota se puede dejar sin liquidar, pero ese bot ya no puede
///    volver a jugar hasta que alguien la liquide.
contract SealedArena is ReentrancyGuardTransient {
    struct Ticket {
        uint64 revealBlock; // 0 = no hay partida pendiente
        uint64[5] attacks; // caben: el máximo es 10e18 y uint64 llega a 18e18
    }

    struct Stats {
        uint64 orders;
        int128 net; // aETH ganado o perdido en total
        uint256 sumSquares; // para distinguir ventaja de suerte
    }

    uint256 public constant ORDERS = 5;
    uint256 public constant MAX_ATTACK = 10 ether;
    uint256 public constant POOL_ETH = 100 ether;
    uint256 public constant POOL_USD = 300_000e6;
    uint256 public constant REVEAL_DELAY = 2;
    uint256 public constant GAS_PER_TURN = 200_000;

    /// @notice Órdenes mínimas para poder decir que la defensa está rota.
    uint256 public constant MIN_ORDERS = 50;

    mapping(address bot => Ticket) private _tickets;
    mapping(address bot => Stats) public stats;

    /// @notice El marcador del jefe: la suma de todos los bots.
    Stats public total;

    address[] private _bots;

    event Sealed(address indexed bot, address indexed player, uint256 revealBlock);
    event BatchPlayed(
        address indexed bot, uint256 indexed index, uint256 attack, uint256 victimAmount, bool victimSells, int256 net
    );
    event Settled(address indexed bot, int256 net, bool expired);

    error NotAContract();
    error BotFailed();
    error AttackTooBig(uint256 amount);
    error AlreadySealed(uint256 revealBlock);
    error NothingSealed();
    error TooEarly(uint256 revealBlock);

    /// @notice Paso 1: el bot fija sus cinco ataques a ciegas.
    function seal(address bot) external nonReentrant {
        if (bot.code.length == 0) revert NotAContract();
        uint256 pending = _tickets[bot].revealBlock;
        if (pending != 0) revert AlreadySealed(pending);

        uint256[5] memory amounts = _askBot(bot);
        Ticket storage ticket = _tickets[bot];
        for (uint256 i; i < ORDERS; ++i) {
            if (amounts[i] > MAX_ATTACK) revert AttackTooBig(amounts[i]);
            // forge-lint: disable-next-line(unsafe-typecast)
            ticket.attacks[i] = uint64(amounts[i]);
        }

        uint256 revealBlock = block.number + REVEAL_DELAY;
        ticket.revealBlock = uint64(revealBlock);
        if (stats[bot].orders == 0) _bots.push(bot);
        emit Sealed(bot, msg.sender, revealBlock);
    }

    /// @notice Paso 2: aparecen las víctimas y se ejecutan los lotes.
    /// @dev Puede llamarlo cualquiera, así nadie esconde una derrota. El
    ///      resultado ya está decidido por revealBlock: esperar no lo cambia.
    function settle(address bot) external nonReentrant {
        Ticket memory ticket = _tickets[bot];
        if (ticket.revealBlock == 0) revert NothingSealed();
        if (block.number <= ticket.revealBlock) revert TooEarly(ticket.revealBlock);
        delete _tickets[bot];

        // Pasados 256 bloques ya no hay blockhash: cuenta como derrota total.
        bytes32 seed = blockhash(ticket.revealBlock);
        int256 sum;
        uint256 squares;
        for (uint256 i; i < ORDERS; ++i) {
            uint256 attack = ticket.attacks[i];
            int256 net;
            if (seed == 0) {
                net = -int256(attack / 4); // la peor derrota normal es el 20 %
            } else {
                uint256 random = uint256(keccak256(abi.encode(seed, bot, i)));
                uint256 amount = 1 ether + (random % 19_001) * 1e15;
                bool victimSells = (random >> 128) & 1 == 1;
                net = batchResult(attack, amount, victimSells);
                emit BatchPlayed(bot, i, attack, amount, victimSells, net);
            }
            sum += net;
            squares += uint256(net * net);
        }

        _record(stats[bot], sum, squares);
        _record(total, sum, squares);
        emit Settled(bot, sum, seed == 0);
    }

    /// @notice Lo que gana o pierde un ataque en un lote.
    /// @dev Precio único: p = (aUSD del pool + compras) / (aETH del pool + ventas).
    ///      Después le damos ventaja al bot: recompra el primero, sin competencia.
    function batchResult(uint256 attack, uint256 victimAmount, bool victimSells) public pure returns (int256) {
        if (attack == 0) return 0;

        uint256 reserveEth;
        uint256 reserveUsd;
        uint256 botUsd;
        if (victimSells) {
            uint256 sold = attack + victimAmount;
            reserveEth = POOL_ETH + sold;
            uint256 usdOut = (POOL_USD * sold) / reserveEth;
            reserveUsd = POOL_USD - usdOut;
            botUsd = (usdOut * attack) / sold;
        } else {
            // Lo que le costaría comprar esa misma cantidad de aETH sin ataque
            uint256 usdIn = (POOL_USD * victimAmount) / (POOL_ETH - victimAmount) + 1;
            uint256 allEth = POOL_ETH + attack;
            uint256 allUsd = POOL_USD + usdIn;
            reserveEth = allEth - (usdIn * allEth) / allUsd;
            botUsd = (allUsd * attack) / allEth;
            reserveUsd = allUsd - botUsd;
        }

        uint256 ethBack = (reserveEth * botUsd) / (reserveUsd + botUsd);
        return int256(ethBack) - int256(attack);
    }

    /// @notice ¿Ha roto este bot la defensa? Exige al menos 50 órdenes y una
    ///         ganancia de más de cuatro desviaciones típicas: la suerte no basta.
    function isBroken(address bot) external view returns (bool) {
        Stats memory s = stats[bot];
        if (s.orders < MIN_ORDERS || s.net <= 0) return false;
        uint256 net = uint256(int256(s.net));
        return net * net > 16 * s.sumSquares;
    }

    function ticketOf(address bot) external view returns (Ticket memory) {
        return _tickets[bot];
    }

    function botCount() external view returns (uint256) {
        return _bots.length;
    }

    /// @notice Lista de bots por páginas, para que nunca sea demasiado larga.
    function getBots(uint256 from, uint256 size) external view returns (address[] memory page) {
        uint256 length = _bots.length;
        if (from >= length) return page;
        uint256 end = size > length - from ? length : from + size;
        page = new address[](end - from);
        for (uint256 i = from; i < end; ++i) {
            page[i - from] = _bots[i];
        }
    }

    function _record(Stats storage s, int256 sum, uint256 squares) private {
        s.orders += uint64(ORDERS);
        // forge-lint: disable-next-line(unsafe-typecast)
        s.net += int128(sum);
        s.sumSquares += squares;
    }

    /// @dev Gas limitado y solo se copian los 160 bytes esperados, devuelva lo
    ///      que devuelva el bot.
    function _askBot(address bot) private returns (uint256[5] memory amounts) {
        bytes memory data = abi.encodeCall(ISealedBot.sealedAttack, ());
        bool ok;
        assembly ("memory-safe") {
            ok := call(GAS_PER_TURN, bot, 0, add(data, 0x20), mload(data), amounts, 160)
            ok := and(ok, gt(returndatasize(), 159))
        }
        if (!ok) revert BotFailed();
    }
}
