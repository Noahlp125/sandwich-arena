// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Test, console2} from "forge-std/Test.sol";
import {TestToken} from "../src/TestToken.sol";
import {ArenaPool} from "../src/ArenaPool.sol";
import {SandwichBot} from "../src/SandwichBot.sol";

/// @notice Las mismas cifras que se ven en el diseño de la app.
contract SandwichTest is Test {
    TestToken internal eth;
    TestToken internal usd;
    ArenaPool internal pool;
    SandwichBot internal bot;

    address internal victim = makeAddr("victim");

    uint256 internal constant AMOUNT = 10 ether;

    function setUp() public {
        eth = new TestToken("Arena ETH", "aETH", 18, 1_000 ether, 24 ether);
        usd = new TestToken("Arena USD", "aUSD", 6, 1_000_000e6, 10_000e6);

        pool = new ArenaPool(eth, usd);
        eth.approve(address(pool), 100 ether);
        usd.approve(address(pool), 300_000e6);
        pool.seed(100 ether, 300_000e6);

        bot = new SandwichBot(pool);
        eth.transfer(address(bot), 100 ether);
        eth.transfer(victim, AMOUNT);

        vm.prank(victim);
        eth.approve(address(pool), type(uint256).max);
    }

    function test_SinAtaque_RecibeLoEsperado() public {
        vm.prank(victim);
        uint256 received = pool.swap(address(eth), AMOUNT, 0, block.timestamp);

        assertEq(received, 27_272_727272); // 27.272,727272 aUSD
        assertEq(usd.balanceOf(victim), received);
    }

    function test_SinProteger_ElBotMuerde() public {
        uint256 expected = pool.quote(address(eth), AMOUNT);
        uint256 botBefore = eth.balanceOf(address(bot));

        bot.frontRun(AMOUNT);
        vm.prank(victim);
        uint256 received = pool.swap(address(eth), AMOUNT, 0, block.timestamp);
        bot.backRun();

        uint256 stolen = expected - received;
        uint256 profit = eth.balanceOf(address(bot)) - botBefore;

        console2.log("Esperaba (aUSD): ", expected / 1e6);
        console2.log("Recibe (aUSD):   ", received / 1e6);
        console2.log("Le quitan (aUSD):", stolen / 1e6);
        console2.log("Gana el bot (milesimas de aETH):", profit / 1e15);

        assertApproxEqAbs(received, 22_727e6, 1e6);
        assertApproxEqAbs(stolen, 4_545e6, 1e6);
        assertApproxEqAbs(profit, 1.803 ether, 0.001 ether);
    }

    function test_ConSlippage_ElAtaqueFalla() public {
        uint256 minOut = (pool.quote(address(eth), AMOUNT) * 99) / 100;
        uint256 botBefore = eth.balanceOf(address(bot));

        bot.frontRun(AMOUNT);
        uint256 badQuote = pool.quote(address(eth), AMOUNT);

        vm.expectRevert(abi.encodeWithSelector(ArenaPool.SlippageExceeded.selector, badQuote, minOut));
        vm.prank(victim);
        pool.swap(address(eth), AMOUNT, minOut, block.timestamp);

        bot.backRun();

        assertEq(eth.balanceOf(victim), AMOUNT, "la victima conserva su ETH");
        assertLe(eth.balanceOf(address(bot)), botBefore, "el bot no gana nada");
    }

    /// @notice El slippage limita el robo, pero no lo elimina: un bot más fino
    ///         busca el ataque más grande que aún pasa el filtro del 1 %.
    function test_ConSlippage_UnBotFinoAunMuerde() public {
        uint256 expected = pool.quote(address(eth), AMOUNT);
        uint256 minOut = (expected * 99) / 100;
        uint256 botBefore = eth.balanceOf(address(bot));

        uint256 attack = _largestAttack(minOut);
        bot.frontRun(attack);
        vm.prank(victim);
        uint256 received = pool.swap(address(eth), AMOUNT, minOut, block.timestamp);
        bot.backRun();

        uint256 stolen = expected - received;
        console2.log("Ataque del bot fino (milesimas de aETH):", attack / 1e15);
        console2.log("Le quitan (aUSD):", stolen / 1e6);

        assertGt(eth.balanceOf(address(bot)), botBefore, "el bot aun gana");
        assertLe(stolen, expected / 100 + 1, "nunca mas del 1 %");
    }

    /// @dev Búsqueda binaria del mayor ataque que la víctima todavía acepta.
    function _largestAttack(uint256 minOut) internal view returns (uint256 low) {
        uint256 k = pool.reserve0() * pool.reserve1();
        uint256 high = AMOUNT;
        while (high - low > 1) {
            uint256 mid = (low + high) / 2;
            uint256 r0 = pool.reserve0() + mid;
            uint256 r1 = (k + r0 - 1) / r0;
            if ((r1 * AMOUNT) / (r0 + AMOUNT) >= minOut) low = mid;
            else high = mid;
        }
    }
}