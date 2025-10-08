// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.21;

import { ILetshypeLaunchpad } from "./ILetshypeLaunchpad.sol";

/**
 * @title ILetshypeLaunchpad
 * @notice Interface for the MEME token launchpad
 */
interface ICurveCalculator {
    error AmountTooHigh();

    /**
     * @notice Calculate the amount of deposit token to receive upon selling a given amount of meme token
     * @param launchInfo The launch info
     * @param _memeTokenAmount The amount of meme token to sell
     * @return depositTokenAmountRecBeforeFee The amount of deposit token to receive upon selling the meme token before
     * fee
     */
    function calculateSellQuote(
        ILetshypeLaunchpad.LaunchInfo memory launchInfo,
        uint256 _memeTokenAmount
    )
        external
        view
        returns (uint256 depositTokenAmountRecBeforeFee);

    /**
     * @notice Calculate the amount of meme token that can be bought for a given amount of deposit token
     * @param launchInfo The launch info
     * @param _depositTokenAmountBeforeFee The amount of deposit token to buy
     * @param _totalTradingFee The total trading fee
     * @return memeTokenAmountRec The amount of meme token that can be bought
     */
    function calculateBuyMEMETokenQuote(
        ILetshypeLaunchpad.LaunchInfo memory launchInfo,
        uint256 _depositTokenAmountBeforeFee,
        uint256 _totalTradingFee
    )
        external
        view
        returns (uint256 memeTokenAmountRec);

    /**
     * @notice Calculate the amount of deposit token required to buy a given amount of meme token
     * @param launchInfo The launch info
     * @param _memeTokenAmount The amount of meme token to buy
     * @param _totalTradingFee The total trading fee
     * @return depositTokenAmountRec The amount of deposit token required to buy the meme token
     */
    function calculateBuyDepositTokenQuote(
        ILetshypeLaunchpad.LaunchInfo memory launchInfo,
        uint256 _memeTokenAmount,
        uint256 _totalTradingFee
    )
        external
        view
        returns (uint256 depositTokenAmountRec);
}
