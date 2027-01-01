// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {ISealedBot} from "../interfaces/ISealedBot.sol";

/// @title Kamikaze
/// @notice Ataca a ciegas con 5 aETH. A veces gana una partida; a la larga, pierde.
contract RecklessBot is ISealedBot {
    string public constant name = "Kamikaze";

    function sealedAttack() external pure returns (uint256[5] memory amounts) {
        for (uint256 i; i < 5; ++i) {
            amounts[i] = 5 ether;
        }
    }
}
