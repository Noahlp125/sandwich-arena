// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @title Token de prueba con grifo
/// @notice Solo para testnet. Cualquiera puede pedir tokens una vez al día.
contract TestToken is ERC20 {
    uint256 public constant FAUCET_COOLDOWN = 1 days;

    uint8 private immutable _tokenDecimals;
    uint256 public immutable faucetAmount;

    /// @notice Momento a partir del cual una dirección puede volver a pedir.
    mapping(address user => uint256 timestamp) public nextFaucetAt;

    error FaucetCooldown(uint256 availableAt);

    constructor(
        string memory name_,
        string memory symbol_,
        uint8 decimals_,
        uint256 initialSupply,
        uint256 faucetAmount_
    ) ERC20(name_, symbol_) {
        _tokenDecimals = decimals_;
        faucetAmount = faucetAmount_;
        _mint(msg.sender, initialSupply);
    }

    /// @notice Es lo que hará el botón "Tokens" de la app.
    function faucet() external {
        uint256 availableAt = nextFaucetAt[msg.sender];
        if (block.timestamp < availableAt) revert FaucetCooldown(availableAt);

        nextFaucetAt[msg.sender] = block.timestamp + FAUCET_COOLDOWN;
        _mint(msg.sender, faucetAmount);
    }

    function decimals() public view override returns (uint8) {
        return _tokenDecimals;
    }
}