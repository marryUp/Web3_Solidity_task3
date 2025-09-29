// SPDX-License-Identifier: MIT
pragma solidity ^0.8.7;

import "@chainlink/contracts-ccip/src/v0.8/ccip/applications/CCIPReceiver.sol";
import "@chainlink/contracts-ccip/src/v0.8/ccip/libraries/Client.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

contract CrossChainTokenTransferReceiver is CCIPReceiver {
    using SafeERC20 for IERC20;
    
    // 事件记录
    event TokensReceived(
        bytes32 indexed messageId,
        uint64 indexed sourceChainSelector,
        address sender,
        address token,
        uint256 tokenAmount
    );

    constructor(address router) CCIPReceiver(router) {}
    
    /**
     * 接收来自源链的Token
     */
    function _ccipReceive(
        Client.Any2EVMMessage memory message
    ) internal override {
        // 解析消息
        address sender = abi.decode(message.sender, (address));
        uint64 sourceChainSelector = message.sourceChainSelector;
        
        // 处理接收到的Token
        for (uint256 i = 0; i < message.tokenAmounts.length; i++) {
            Client.EVMTokenAmount memory tokenAmount = message.tokenAmounts[i];
            
            // 将Token转给消息发送者指定的接收者
            IERC20(tokenAmount.token).safeTransfer(
                abi.decode(message.receiver, (address)),
                tokenAmount.amount
            );
            
            emit TokensReceived(
                message.messageId,
                sourceChainSelector,
                sender,
                tokenAmount.token,
                tokenAmount.amount
            );
        }
    }
}