// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Script, console2} from "forge-std/Script.sol";
import {Arena} from "../src/Arena.sol";
import {ArenaPool} from "../src/ArenaPool.sol";
import {TestToken} from "../src/TestToken.sol";
import {HouseBot} from "../src/bots/HouseBot.sol";

/// @notice Despliega la arena, el bot de la casa y el pool de "Aprende".
/// @dev Solo red local y Sepolia: en cualquier otra red se niega a continuar.
contract Deploy is Script {
    uint256 internal constant SEPOLIA = 11_155_111;
    uint256 internal constant LOCAL = 31_337;

    error WrongNetwork(uint256 chainId);

    function run() external {
        if (block.chainid != SEPOLIA && block.chainid != LOCAL) revert WrongNetwork(block.chainid);

        vm.startBroadcast();

        Arena arena = new Arena();
        HouseBot house = new HouseBot();

        TestToken eth = new TestToken("Arena ETH", "aETH", 18, 100 ether, 24 ether);
        TestToken usd = new TestToken("Arena USD", "aUSD", 6, 300_000e6, 10_000e6);
        ArenaPool pool = new ArenaPool(eth, usd);
        eth.approve(address(pool), 100 ether);
        usd.approve(address(pool), 300_000e6);
        pool.seed(100 ether, 300_000e6);

        vm.stopBroadcast();

        console2.log("Arena:    ", address(arena));
        console2.log("HouseBot: ", address(house));
        console2.log("aETH:     ", address(eth));
        console2.log("aUSD:     ", address(usd));
        console2.log("ArenaPool:", address(pool));
    }
}