// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.21;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "./interfaces/IMEMEToken.sol";

/**
 * @title MEMEToken
 * @notice A customizable MEME token with bonding phase restrictions
 * @dev Extends standard ERC20 with transfer restrictions during bonding phase
 */
contract MEMEToken is ERC20, Ownable, IMEMEToken {
    using SafeERC20 for IERC20;

    uint256 public constant TOTAL_SUPPLY = 1_000_000_000 ether;

    TransferMode public mode;

    event BalanceLog(address owner, uint256 amount);

    /**
     * @notice Constructor for creating a new MEME token
     * @param _name Token name
     * @param _symbol Token symbol
     */
    constructor(string memory _name, string memory _symbol) ERC20(_name, _symbol) {
        if (bytes(_name).length == 0) {
            revert InvalidTokenName();
        }
        if (bytes(_symbol).length == 0) {
            revert InvalidTokenSymbol();
        }

        mode = TransferMode.Controlled;
        _mint(msg.sender, TOTAL_SUPPLY);
    }

    /**
     * @notice Set the mode of the token
     * @param v The new mode of the token
     */
    function setMode(TransferMode v) public onlyOwner {
        if (mode != TransferMode.Normal) {
            mode = v;
        }
    }

    /**
     * @notice Hook to restrict token transfers based on the current mode
     * @param from The address of the sender
     * @param to The address of the recipient
     * @param amount The amount of tokens to transfer
     */
    function _beforeTokenTransfer(address from, address to, uint256 amount) internal virtual override {
        super._beforeTokenTransfer(from, to, amount);
        if (mode == TransferMode.Restricted) {
            revert TransfersRestrictedDuringPreLaunchPhase();
        }

        if (mode == TransferMode.Controlled) {
            if (from != owner() && to != owner()) {
                revert TransfersRestrictedDuringBondingPhase();
            }
        }
    }

    /**
     * @notice Hook to restrict token transfers based on the current mode
     * @param from The address of the sender
     * @param to The address of the recipient
     * @param amount The amount of tokens to transfer
     */
    function _afterTokenTransfer(address from, address to, uint256 amount) internal virtual override {
        super._afterTokenTransfer(from, to, amount);
        emit BalanceLog(from, balanceOf(from));
        emit BalanceLog(to, balanceOf(to));
    }
}
