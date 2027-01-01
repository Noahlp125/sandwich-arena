// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Script, console2} from "forge-std/Script.sol";
import {SealedArena} from "../src/SealedArena.sol";
import {PatientBot} from "../src/bots/PatientBot.sol";
import {RecklessBot} from "../src/bots/RecklessBot.sol";

/// @notice Despliega el lote sellado y sella la primera partida de sus dos bots.
/// @dev No toca la arena que ya está desplegada. Solo red local y Sepolia.
contract DeploySealed is Script {
    error WrongNetwork(uint256 chainId);

    function run() external {
        if (block.chainid != 11_155_111 && block.chainid != 31_337) revert WrongNetwork(block.chainid);

        vm.startBroadcast();
        SealedArena arena = new SealedArena();
        PatientBot patient = new PatientBot();
        RecklessBot reckless = new RecklessBot();
        arena.seal(address(patient));
        arena.seal(address(reckless));
        vm.stopBroadcast();

        console2.log("SealedArena:", address(arena));
        console2.log("PatientBot: ", address(patient));
        console2.log("RecklessBot:", address(reckless));
    }
}
