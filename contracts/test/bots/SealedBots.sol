// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {SealedArena} from "../../src/SealedArena.sol";
import {ISealedBot} from "../../src/interfaces/ISealedBot.sol";

/// @dev Ataca siempre con la misma cantidad.
contract BlindBot is ISealedBot {
    uint256 internal immutable amount;

    constructor(uint256 amount_) {
        amount = amount_;
    }

    function sealedAttack() external view returns (uint256[5] memory amounts) {
        for (uint256 i; i < 5; ++i) {
            amounts[i] = amount;
        }
    }
}

/// @dev Mientras elige, intenta sellarse otra vez y disimula si no le dejan.
contract ReentrantSealedBot is ISealedBot {
    bool internal inside;

    function sealedAttack() external returns (uint256[5] memory amounts) {
        if (inside) return amounts;
        inside = true;
        try SealedArena(msg.sender).seal(address(this)) {} catch {}
        inside = false;
    }
}

/// @dev Devuelve menos datos de los que tocan.
contract ShortAnswerBot {
    function sealedAttack() external pure returns (uint256) {
        return 1 ether;
    }
}

/// @dev No termina nunca.
contract StuckSealedBot is ISealedBot {
    function sealedAttack() external pure returns (uint256[5] memory amounts) {
        while (true) {}
        return amounts;
    }
}
