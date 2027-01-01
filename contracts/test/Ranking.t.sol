// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {Arena} from "../src/Arena.sol";
import {HouseBot} from "../src/bots/HouseBot.sol";
import {FixedBot} from "./bots/TestBots.sol";

contract RankingTest is Test {
    Arena internal arena;
    address internal player = makeAddr("player");

    function setUp() public {
        arena = new Arena();
        vm.prevrandao(uint256(2027));
    }

    function _duel(address bot) internal returns (Arena.Result memory) {
        vm.prank(player, player);
        return arena.duel(bot, Arena.Defense.Slippage);
    }

    function test_EmpiezaVacio() public view {
        assertEq(arena.getTop().length, 0);
    }

    function test_LaCasa_VaPrimera() public {
        _duel(address(new FixedBot(0.1 ether)));
        address house = address(new HouseBot());
        _duel(house);

        Arena.Entry[] memory top = arena.getTop();
        assertEq(top.length, 2);
        assertEq(top[0].bot, house);
        assertEq(top[0].result.scoreBps, 10_000);
    }

    function test_UnCeroNoEntra() public {
        _duel(address(new FixedBot(10 ether)));
        assertEq(arena.getTop().length, 0);
    }

    function test_EnEmpate_MandaElQueLlegoPrimero() public {
        address original = address(new HouseBot());
        address copy = address(new HouseBot());
        uint64 gasOriginal = _duel(original).gasUsed;
        vm.prevrandao(uint256(1));
        assertEq(_duel(copy).gasUsed, gasOriginal, "La Casa gasta siempre lo mismo");

        Arena.Entry[] memory top = arena.getTop();
        assertEq(top[0].bot, original);
        assertEq(top[1].bot, copy);
    }

    function test_Lleno_ElMejorEchaAlUltimo() public {
        for (uint256 i = 1; i <= 10; ++i) {
            _duel(address(new FixedBot(i * 0.005 ether)));
        }
        address last = arena.getTop()[9].bot;
        address house = address(new HouseBot());
        _duel(house);

        Arena.Entry[] memory top = arena.getTop();
        assertEq(top.length, 10);
        assertEq(top[0].bot, house);
        for (uint256 i; i < 10; ++i) {
            assertTrue(top[i].bot != last);
        }
    }

    /// @notice Pase lo que pase: ordenado, sin repetidos y con los diez mejores.
    function testFuzz_SiempreBienOrdenado(uint256 seed) public {
        address[] memory bots = new address[](14);
        for (uint256 i; i < bots.length; ++i) {
            bots[i] = address(new FixedBot(1 + uint256(keccak256(abi.encode(seed, i))) % 0.6 ether));
        }
        for (uint256 i; i < 40; ++i) {
            uint256 random = uint256(keccak256(abi.encode(seed, "duel", i)));
            vm.prevrandao(random);
            _duel(bots[random % bots.length]);
        }

        Arena.Entry[] memory top = arena.getTop();
        assertLe(top.length, 10);

        for (uint256 i; i < top.length; ++i) {
            for (uint256 j = i + 1; j < top.length; ++j) {
                assertTrue(top[i].bot != top[j].bot, "repetido");
                assertFalse(_better(top[j].result, top[i].result), "desordenado");
            }
        }
        for (uint256 i; i < bots.length; ++i) {
            bool inside;
            for (uint256 j; j < top.length; ++j) {
                if (top[j].bot == bots[i]) inside = true;
            }
            if (inside) continue;
            (uint16 score, uint8 bitten, uint64 gasUsed, uint128 loot) = arena.best(bots[i]);
            if (score == 0) continue;
            assertEq(top.length, 10, "habia sitio");
            assertFalse(_better(Arena.Result(score, bitten, gasUsed, loot), top[9].result), "merecia entrar");
        }
    }

    function _better(Arena.Result memory a, Arena.Result memory b) internal pure returns (bool) {
        if (a.scoreBps != b.scoreBps) return a.scoreBps > b.scoreBps;
        return a.gasUsed < b.gasUsed;
    }
}