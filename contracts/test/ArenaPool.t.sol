// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Test} from "forge-std/Test.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {TestToken} from "../src/TestToken.sol";
import {ArenaPool} from "../src/ArenaPool.sol";

abstract contract PoolSetup is Test {
    TestToken internal eth;
    TestToken internal usd;
    ArenaPool internal pool;

    function _deployPool() internal {
        eth = new TestToken("Arena ETH", "aETH", 18, 1_000_000 ether, 24 ether);
        usd = new TestToken("Arena USD", "aUSD", 6, 1_000_000_000e6, 10_000e6);
        pool = new ArenaPool(eth, usd);
        eth.approve(address(pool), type(uint256).max);
        usd.approve(address(pool), type(uint256).max);
    }
}

contract ArenaPoolTest is PoolSetup {
    function setUp() public {
        _deployPool();
        pool.seed(100 ether, 300_000e6);
    }

    function test_Revert_SeedDosVeces() public {
        vm.expectRevert(ArenaPool.AlreadySeeded.selector);
        pool.seed(1 ether, 3_000e6);
    }

    function test_Revert_SeedSinSerOwner() public {
        ArenaPool other = new ArenaPool(eth, usd);
        address stranger = makeAddr("stranger");
        vm.expectRevert(abi.encodeWithSelector(Ownable.OwnableUnauthorizedAccount.selector, stranger));
        vm.prank(stranger);
        other.seed(1 ether, 3_000e6);
    }

    function test_Revert_SwapSinLiquidez() public {
        ArenaPool other = new ArenaPool(eth, usd);
        vm.expectRevert(ArenaPool.NotSeeded.selector);
        other.swap(address(eth), 1 ether, 0, block.timestamp);
    }

    function test_Revert_SwapCaducado() public {
        uint256 deadline = block.timestamp;
        vm.warp(deadline + 1);
        vm.expectRevert(abi.encodeWithSelector(ArenaPool.Expired.selector, deadline));
        pool.swap(address(eth), 1 ether, 0, deadline);
    }

    function test_Revert_TokenDesconocido() public {
        vm.expectRevert(ArenaPool.InvalidToken.selector);
        pool.swap(makeAddr("token"), 1 ether, 0, block.timestamp);
    }

    function test_Revert_CantidadCero() public {
        vm.expectRevert(ArenaPool.ZeroAmount.selector);
        pool.swap(address(eth), 0, 0, block.timestamp);
    }

    function test_DonarTokens_NoMueveElPrecio() public {
        uint256 before = pool.quote(address(eth), 10 ether);
        usd.transfer(address(pool), 100_000e6);
        assertEq(pool.quote(address(eth), 10 ether), before);
    }

    function test_Faucet_UnaVezAlDia() public {
        address user = makeAddr("user");
        vm.startPrank(user);
        eth.faucet();
        assertEq(eth.balanceOf(user), 24 ether);

        uint256 availableAt = eth.nextFaucetAt(user);
        vm.expectRevert(abi.encodeWithSelector(TestToken.FaucetCooldown.selector, availableAt));
        eth.faucet();

        vm.warp(availableAt);
        eth.faucet();
        assertEq(eth.balanceOf(user), 48 ether);
        vm.stopPrank();
    }

    /// @notice Ir y volver nunca puede dar beneficio.
    function testFuzz_IdaYVuelta_NoRegalaDinero(uint256 amount) public {
        amount = bound(amount, 1e12, 10_000 ether);
        uint256 out = pool.swap(address(eth), amount, 0, block.timestamp);
        uint256 back = pool.swap(address(usd), out, 0, block.timestamp);
        assertLe(back, amount);
    }
}

/// @dev Hace swaps aleatorios en los dos sentidos para el test de invariantes.
contract SwapHandler is Test {
    ArenaPool internal immutable pool;
    TestToken internal immutable eth;
    TestToken internal immutable usd;
    uint256 public swaps;

    constructor(ArenaPool pool_, TestToken eth_, TestToken usd_) {
        pool = pool_;
        eth = eth_;
        usd = usd_;
        eth_.approve(address(pool_), type(uint256).max);
        usd_.approve(address(pool_), type(uint256).max);
    }

    function sellEth(uint256 amount) external {
        _swap(eth, bound(amount, 1e12, 50 ether));
    }

    function sellUsd(uint256 amount) external {
        _swap(usd, bound(amount, 1, 100_000e6));
    }

    function _swap(TestToken token, uint256 amount) internal {
        if (token.balanceOf(address(this)) < amount) return;
        if (pool.quote(address(token), amount) == 0) return;
        pool.swap(address(token), amount, 0, block.timestamp);
        swaps++;
    }
}

contract ArenaPoolInvariantTest is PoolSetup {
    uint256 internal initialK;
    SwapHandler internal handler;

    function setUp() public {
        _deployPool();
        pool.seed(100 ether, 300_000e6);
        initialK = pool.reserve0() * pool.reserve1();

        handler = new SwapHandler(pool, eth, usd);
        eth.transfer(address(handler), 10_000 ether);
        usd.transfer(address(handler), 30_000_000e6);
        targetContract(address(handler));
    }

    /// @notice x * y nunca baja, se haga lo que se haga.
    function invariant_KNuncaBaja() public view {
        assertGe(pool.reserve0() * pool.reserve1(), initialK);
    }

    /// @notice El pool siempre tiene los tokens que dice tener.
    function invariant_ReservasRespaldadas() public view {
        assertEq(eth.balanceOf(address(pool)), pool.reserve0());
        assertEq(usd.balanceOf(address(pool)), pool.reserve1());
    }

    /// @dev Evita que los invariantes pasen por no haber hecho ningún swap.
    function afterInvariant() public view {
        assertGt(handler.swaps(), 0);
    }
}