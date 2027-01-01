// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {ISealedBot} from "../interfaces/ISealedBot.sol";

/// @title La Paciente
/// @notice La mejor estrategia conocida contra el lote sellado: no atacar.
contract PatientBot is ISealedBot {
    string public constant name = "La Paciente";

    function sealedAttack() external pure returns (uint256[5] memory amounts) {
        return amounts;
    }
}
