// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Test, console2} from "forge-std/Test.sol";
import {Arena} from "../src/Arena.sol";
import {HouseBot} from "../src/bots/HouseBot.sol";
import {
    FixedBot,
    ReentrantBot,
    GasBurnerBot,
    InfiniteLoopBot,
    ReturnBombBot,
    ThiefBot,
    OverdraftBot,
    ProxyBot,
    CherryPicker,
    ConstructorPicker
} from "./bots/TestBots.sol";

contract ArenaTest is Test {
    Arena internal arena;
    address internal house;
    address internal player = makeAddr("player");

    function setUp() public {
        arena = new Arena();
        house = address(new HouseBot());
        vm.prevrandao(uint256(2026));
    }

    function _duel(address bot, Arena.Defense defense) internal returns (Arena.Result memory) {
        vm.prank(player, player);
        return arena.duel(bot, defense);
    }

    function _duel(address bot) internal returns (Arena.Result memory) {
        return _duel(bot, Arena.Defense.Slippage);
    }

    function _assertHarmless(address bot) internal {
        Arena.Result memory result = _duel(bot);
        assertEq(result.scoreBps, 0, "no puntua");
        assertEq(result.bitten, 0, "no muerde");
        assertEq(result.loot, 0, "sin botin");
        assertEq(_duel(house).scoreBps, 10_000, "la arena sigue sana");
    }

    // ---------- Juego limpio ----------

    /// @notice La Casa clava el 100 % sean cuales sean las órdenes.
    function testFuzz_LaCasa_SiempreEsPerfecta(uint256 random) public {
        vm.prevrandao(random);
        Arena.Result memory result = _duel(house);
        assertEq(result.scoreBps, 10_000);
        assertEq(result.bitten, 5);
    }

    /// @notice Ningún ataque fijo supera el 100 % ni rompe nada.
    function testFuzz_AtaqueFijo_NuncaPasaDel100(uint256 random, uint256 amount) public {
        vm.prevrandao(random);
        amount = bound(amount, 1, arena.LOAN());
        Arena.Result memory result = _duel(address(new FixedBot(amount)));
        assertLe(result.scoreBps, 10_000);
        assertLe(result.bitten, 5);
    }

    function test_Goloso_SePasaYNoMuerde() public {
        address greedy = address(new FixedBot(10 ether));
        assertEq(_duel(greedy).scoreBps, 0);
        assertEq(_duel(greedy, Arena.Defense.Open).scoreBps, 10_000, "sin limite, todo vale");
    }

    function test_Entrenamiento_NoPuntua() public {
        _duel(house, Arena.Defense.Open);
        (uint16 score,,,) = arena.best(house);
        assertEq(score, 0);
    }

    function test_Best_GuardaElMejor() public {
        address bot = address(new FixedBot(0.25 ether));
        uint256 top;
        for (uint256 i; i < 10; ++i) {
            vm.prevrandao(i);
            uint256 score = _duel(bot).scoreBps;
            if (score > top) top = score;
            (uint16 saved,,,) = arena.best(bot);
            assertEq(saved, top);
        }
    }

    function test_Gas_DeUnDuelo() public {
        vm.prank(player, player);
        uint256 before = gasleft();
        Arena.Result memory result = arena.duel(house, Arena.Defense.Slippage);
        console2.log("Gas de los turnos de La Casa:", result.gasUsed);
        console2.log("Gas del duelo completo:     ", before - gasleft());
        console2.log("Botin (aUSD):               ", result.loot / 1e6);
    }

    // ---------- Tramposos ----------

    function test_Trampa_Reentrar() public {
        _assertHarmless(address(new ReentrantBot()));
        assertEq(arena.duelCount(), 2, "el duelo de dentro no ha contado");
    }

    function test_Trampa_GastarTodoElGas() public {
        address burner = address(new GasBurnerBot());
        uint256 minGas = arena.MIN_DUEL_GAS();
        // Con el gas mínimo exigido, el duelo tiene que terminar igualmente.
        vm.prank(player, player);
        Arena.Result memory result = arena.duel{gas: minGas + 10_000}(burner, Arena.Defense.Slippage);
        assertEq(result.scoreBps, 0);
        assertGt(result.gasUsed, 1_900_000, "ha apurado los diez turnos");
    }

    function test_Trampa_BucleInfinito() public {
        _assertHarmless(address(new InfiniteLoopBot()));
    }

    function test_Trampa_BombaDeDatos() public {
        _assertHarmless(address(new ReturnBombBot()));
    }

    function test_Trampa_QuedarseElPrestamo() public {
        _assertHarmless(address(new ThiefBot()));
    }

    function test_Trampa_VenderDeMas() public {
        _assertHarmless(address(new OverdraftBot()));
    }

    function test_Trampa_UsarUnComplice() public {
        _assertHarmless(address(new ProxyBot()));
    }

    function test_Trampa_RepetirHastaTenerSuerte() public {
        CherryPicker picker = new CherryPicker();
        vm.expectRevert(Arena.DirectCallOnly.selector);
        vm.prank(player, player);
        picker.tryDuel(arena, house);
    }

    function test_Trampa_DesdeUnConstructor() public {
        vm.expectRevert(Arena.DirectCallOnly.selector);
        vm.prank(player, player);
        new ConstructorPicker(arena, house);
    }

    function test_Trampa_CuentaConCodigoDelegado() public {
        vm.etch(player, hex"ef0100000000000000000000000000000000000000beef");
        vm.expectRevert(Arena.DirectCallOnly.selector);
        vm.prank(player, player);
        arena.duel(house, Arena.Defense.Slippage);
    }

    function test_Trampa_DarPocoGas() public {
        uint256 minGas = arena.MIN_DUEL_GAS();
        vm.expectRevert(abi.encodeWithSelector(Arena.NotEnoughGas.selector, minGas));
        vm.prank(player, player);
        arena.duel{gas: minGas - 100_000}(house, Arena.Defense.Slippage);
    }

    function test_Trampa_OperarFueraDeTurno() public {
        vm.startPrank(house);
        vm.expectRevert(Arena.NotYourTurn.selector);
        arena.sell(1 ether);
        vm.expectRevert(Arena.NotYourTurn.selector);
        arena.buy(1e6);
        vm.stopPrank();
    }

    function test_Revert_BotSinCodigo() public {
        vm.expectRevert(Arena.NotAContract.selector);
        vm.prank(player, player);
        arena.duel(makeAddr("nadie"), Arena.Defense.Slippage);
    }
}