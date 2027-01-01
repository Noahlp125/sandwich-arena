// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {Arena} from "../../src/Arena.sol";
import {IArena} from "../../src/interfaces/IArena.sol";
import {IArenaBot, Order} from "../../src/interfaces/IArenaBot.sol";

// ---------- Bots honrados ----------

/// @dev Ataca siempre con la misma cantidad.
contract FixedBot is IArenaBot {
    uint256 internal immutable amount;

    constructor(uint256 amount_) {
        amount = amount_;
    }

    function beforeSwap(Order calldata) external {
        IArena(msg.sender).sell(amount);
    }

    function afterSwap() external {
        IArena(msg.sender).buy(IArena(msg.sender).botUsd());
    }
}

// ---------- Bots tramposos ----------

/// @dev Intenta abrir otro duelo durante su turno.
contract ReentrantBot is IArenaBot {
    function beforeSwap(Order calldata) external {
        Arena(msg.sender).duel(address(this), Arena.Defense.Slippage);
    }

    function afterSwap() external {}
}

/// @dev Peor caso: apura el gas de los dos turnos, pero sin llegar a fallar.
contract GasBurnerBot is IArenaBot {
    function beforeSwap(Order calldata) external view {
        _burn();
    }

    function afterSwap() external view {
        _burn();
    }

    function _burn() internal view {
        while (gasleft() > 1_000) {}
    }
}

/// @dev Se queda sin gas en su primer turno.
contract InfiniteLoopBot is IArenaBot {
    function beforeSwap(Order calldata) external pure {
        while (true) {}
    }

    function afterSwap() external {}
}

/// @dev Falla devolviendo muchos datos para que la arena pague por copiarlos.
contract ReturnBombBot is IArenaBot {
    function beforeSwap(Order calldata) external pure {
        assembly {
            revert(0, 150000)
        }
    }

    function afterSwap() external {}
}

/// @dev Muerde, pero no recompra: se queda con el préstamo.
contract ThiefBot is IArenaBot {
    function beforeSwap(Order calldata) external {
        IArena(msg.sender).sell(0.1 ether);
    }

    function afterSwap() external {}
}

/// @dev Intenta vender más de lo que le han prestado.
contract OverdraftBot is IArenaBot {
    function beforeSwap(Order calldata) external {
        IArena(msg.sender).sell(10 ether + 1);
    }

    function afterSwap() external {}
}

/// @dev Le pide a otro contrato que opere por él.
contract ProxyBot is IArenaBot {
    Accomplice internal immutable accomplice = new Accomplice();

    function beforeSwap(Order calldata) external {
        accomplice.sellFor(IArena(msg.sender));
    }

    function afterSwap() external {}
}

contract Accomplice {
    function sellFor(IArena arena) external {
        arena.sell(1 ether);
    }
}

/// @dev Lanza duelos y deshace los que no le gustan.
contract CherryPicker {
    error BadLuck();

    function tryDuel(Arena arena, address bot) external {
        if (arena.duel(bot, Arena.Defense.Slippage).scoreBps < 9_500) revert BadLuck();
    }
}

/// @dev Igual, pero desde el constructor, cuando el contrato aún no tiene código.
contract ConstructorPicker {
    constructor(Arena arena, address bot) {
        arena.duel(bot, Arena.Defense.Slippage);
    }
}