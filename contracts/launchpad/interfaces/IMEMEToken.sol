// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.21;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title IMEMEToken
 * @notice Interface for MEME tokens with bonding phase functionality
 */
interface IMEMEToken is IERC20 {
    /**
     * @notice Enum for token mode
     */
    enum TransferMode {
        Normal, // The pool is created and there is no restriction on this token transfer.
        Restricted, // No transfer is possible (During the phase when bonding curve graduated but the pool isn't
            // created)
        Controlled // Only transfer from/to owner is allowed. (During bonding phase)

    }

    error InvalidTokenName();
    error InvalidTokenSymbol();
    error TransfersRestrictedDuringBondingPhase();
    error TransfersRestrictedDuringPreLaunchPhase();

    function setMode(TransferMode v) external;
}
