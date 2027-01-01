// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {SealedArena} from "../src/SealedArena.sol";
import {BlindBot, ReentrantSealedBot, ShortAnswerBot, StuckSealedBot} from "./bots/SealedBots.sol";

contract SealedArenaTest is Test {
    SealedArena internal arena;
    address internal bot;

    function setUp() public {
        arena = new SealedArena();
        bot = address(new BlindBot(5 ether));
        vm.roll(1_000);
    }

    /// @dev Juega una partida completa con el blockhash que le pasemos.
    function _play(address who, bytes32 hash) internal {
        arena.seal(who);
        uint256 revealBlock = arena.ticketOf(who).revealBlock;
        vm.roll(revealBlock + 1);
        vm.setBlockhash(revealBlock, hash);
        arena.settle(who);
    }

    function _net(address who) internal view returns (int256 net) {
        (, net,) = arena.stats(who);
    }

    // ---------- La idea ----------

    /// @notice Acertar da menos de lo que cuesta fallar, sea cual sea el ataque.
    function testFuzz_AtacarACiegas_PierdeDeMedia(uint256 attack, uint256 amount) public view {
        attack = bound(attack, 0.01 ether, 10 ether);
        amount = bound(amount, 1 ether, 20 ether);
        int256 hit = arena.batchResult(attack, amount, true);
        int256 miss = arena.batchResult(attack, amount, false);
        assertGt(hit, 0, "si acierta, gana");
        assertLt(miss, 0, "si falla, pierde");
        assertLt(hit + miss, 0, "de media, pierde");
    }

    /// @notice Por qué la dirección tiene que ser secreta: si la víctima solo
    ///         vendiera, el precio único no bastaría para protegerla.
    function test_SiSoloVendiera_ElLoteSePodriaMorder() public view {
        int256 profit = arena.batchResult(5 ether, 10 ether, true);
        assertApproxEqAbs(profit, 0.47619 ether, 0.00001 ether);
    }

    /// @notice Cálculo exacto, sin azar: todas las víctimas, en las dos direcciones.
    function test_MediaExacta_AtacarPierdeYNoAtacarEmpata() public view {
        for (uint256 attack; attack <= 10 ether; attack += 1 ether) {
            int256 sum;
            for (uint256 amount = 1 ether; amount <= 20 ether; amount += 0.5 ether) {
                sum += arena.batchResult(attack, amount, true) + arena.batchResult(attack, amount, false);
            }
            if (attack == 0) assertEq(sum, 0);
            else assertLt(sum, 0);
        }
    }

    /// @notice Con estos blockhash, el bot va ganando tras mil partidas. Es una
    ///         racha real, y el contrato no la confunde con romper la defensa.
    function test_UnaRachaDeSuerte_NoRompeLaDefensa() public {
        for (uint256 i; i < 1_000; ++i) {
            _play(bot, keccak256(abi.encode("partida", i)));
        }
        assertGt(_net(bot), 0, "va ganando");
        assertFalse(arena.isBroken(bot), "pero es suerte");
    }

    /// @notice El riesgo aceptado: quien elige el blockhash sí rompe la defensa,
    ///         y el contrato lo detecta.
    function test_SiEligesElBlockhash_LaRompes() public {
        for (uint256 i; i < 10; ++i) {
            bytes32 best;
            int256 bestNet = type(int256).min;
            uint256 snapshot = vm.snapshotState();
            for (uint256 j; j < 64; ++j) {
                bytes32 hash = keccak256(abi.encode(i, j));
                int256 before = _net(bot);
                _play(bot, hash);
                int256 gain = _net(bot) - before;
                vm.revertToState(snapshot);
                if (gain > bestNet) (bestNet, best) = (gain, hash);
            }
            _play(bot, best);
        }
        assertTrue(arena.isBroken(bot));
    }

    function test_PocasPartidas_NoBastan() public {
        for (uint256 i; i < 9; ++i) {
            _play(bot, keccak256(abi.encode("partida", i)));
        }
        assertFalse(arena.isBroken(bot), "45 ordenes son pocas");
    }

    // ---------- El mecanismo ----------

    function test_Total_SumaTodosLosBots() public {
        address other = address(new BlindBot(2 ether));
        _play(bot, keccak256("a"));
        _play(other, keccak256("b"));
        (uint64 orders, int128 net,) = arena.total();
        assertEq(orders, 10);
        assertEq(net, _net(bot) + _net(other));
    }

    function test_Esperar_NoCambiaElResultado() public {
        arena.seal(bot);
        uint256 revealBlock = arena.ticketOf(bot).revealBlock;
        vm.roll(revealBlock + 1);
        vm.setBlockhash(revealBlock, keccak256("fijo"));
        uint256 snapshot = vm.snapshotState();
        arena.settle(bot);
        int256 soon = _net(bot);

        vm.revertToState(snapshot);
        vm.roll(revealBlock + 200);
        vm.setBlockhash(revealBlock, keccak256("fijo"));
        vm.prevrandao(uint256(99));
        arena.settle(bot);
        assertEq(_net(bot), soon);
    }

    function test_DejarCaducar_EsPeorQueCualquierDerrota() public {
        arena.seal(bot);
        vm.roll(arena.ticketOf(bot).revealBlock + 300);
        arena.settle(bot);
        assertEq(_net(bot), -6.25 ether, "cinco veces el 25 % de 5 aETH");
        assertLt(_net(bot) / 5, arena.batchResult(5 ether, 20 ether, false));
    }

    function test_GetBots_PorPaginasYSinRepetir() public {
        address other = address(new BlindBot(1 ether));
        _play(bot, keccak256("a"));
        _play(bot, keccak256("b"));
        _play(other, keccak256("c"));
        assertEq(arena.botCount(), 2);
        assertEq(arena.getBots(0, 1)[0], bot);
        assertEq(arena.getBots(1, type(uint256).max)[0], other);
        assertEq(arena.getBots(2, 10).length, 0);
    }

    // ---------- Tramposos ----------

    function test_Trampa_LiquidarAntesDeTiempo() public {
        arena.seal(bot);
        uint256 revealBlock = arena.ticketOf(bot).revealBlock;
        vm.roll(revealBlock);
        vm.expectRevert(abi.encodeWithSelector(SealedArena.TooEarly.selector, revealBlock));
        arena.settle(bot);
    }

    function test_Trampa_CambiarElAtaqueYaSellado() public {
        arena.seal(bot);
        uint256 revealBlock = arena.ticketOf(bot).revealBlock;
        vm.expectRevert(abi.encodeWithSelector(SealedArena.AlreadySealed.selector, revealBlock));
        arena.seal(bot);
    }

    function test_Trampa_LiquidarDosVeces() public {
        _play(bot, keccak256("a"));
        vm.expectRevert(SealedArena.NothingSealed.selector);
        arena.settle(bot);
    }

    function test_Trampa_AtacarConMasDelMaximo() public {
        address big = address(new BlindBot(10 ether + 1));
        vm.expectRevert(abi.encodeWithSelector(SealedArena.AttackTooBig.selector, 10 ether + 1));
        arena.seal(big);
    }

    function test_Trampa_Reentrar() public {
        address reentrant = address(new ReentrantSealedBot());
        arena.seal(reentrant);
        assertEq(arena.botCount(), 1, "solo ha entrado una vez");
    }

    function test_Trampa_RespuestaCorta() public {
        address short = address(new ShortAnswerBot());
        vm.expectRevert(SealedArena.BotFailed.selector);
        arena.seal(short);
    }

    function test_Trampa_BucleInfinito() public {
        address stuck = address(new StuckSealedBot());
        vm.expectRevert(SealedArena.BotFailed.selector);
        arena.seal(stuck);
    }

    function test_Revert_BotSinCodigo() public {
        vm.expectRevert(SealedArena.NotAContract.selector);
        arena.seal(makeAddr("nadie"));
    }
}
