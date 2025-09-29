// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "./NFTAuctionMarketplace.sol"; // 导入拍卖合约

/**
 * @title NFTAuctionFactory
 * @dev NFT拍卖工厂合约，采用Uniswap V2风格的工厂模式
 * 负责创建和管理多个独立的NFT拍卖合约实例
 * 每个拍卖合约可以包含多个NFT拍卖
 */
contract NFTAuctionFactory is ReentrancyGuard {
    // 拍卖合约信息结构体
    struct AuctionInfo {
        address auctionAddress;     // 拍卖合约地址
        address creator;           // 创建者地址
        uint256 createdAt;         // 创建时间戳
        string name;               // 拍卖合约名称（用于标识）
        bool active;               // 是否活跃（可关闭）
    }
    
    // 存储所有创建的拍卖合约信息
    AuctionInfo[] public allAuctions;
    
    // 映射：用户地址 => 该用户创建的所有拍卖合约ID数组
    mapping(address => uint256[]) public userAuctions;

    // ========== 主要功能函数 ==========

    /**
     * @dev 创建新的拍卖合约实例
     * @param name 拍卖合约名称（用于前端显示）
     * @return auctionId 新创建的拍卖合约在工厂中的ID
     * @return auctionAddress 新创建的拍卖合约地址
     */
    function createAuction(string calldata name) external returns (uint256 auctionId, address auctionAddress) {
        // 生成新的拍卖ID（从0开始递增）
        auctionId = allAuctions.length;
        
        // 部署新的拍卖合约，传入创建者地址、工厂ID和名称
        auctionAddress = address(new NFTAuctionMarketplace(msg.sender, auctionId, name));
        
        // 存储拍卖合约信息
        allAuctions.push(AuctionInfo({
            auctionAddress: auctionAddress,
            creator: msg.sender,
            createdAt: block.timestamp,
            name: name,
            active: true
        }));
        
        // 记录用户创建的拍卖合约
        userAuctions[msg.sender].push(auctionId);
        
        return (auctionId, auctionAddress);
    }
    
    /**
     * @dev 关闭拍卖合约（仅创建者可调用）
     * @param auctionId 要关闭的拍卖合约ID
     */
    function closeAuction(uint256 auctionId) external {
        require(auctionId < allAuctions.length, "Invalid auction ID");
        AuctionInfo storage info = allAuctions[auctionId];
        require(info.creator == msg.sender, "Only creator can close");
        require(info.active, "Already closed");
        
        info.active = false;
    }

    /**
     * @dev 在指定拍卖合约中创建NFT拍卖
     * @param factoryAuctionId 工厂拍卖合约ID
     * @param nftContract NFT合约地址
     * @param tokenId NFT token ID
     * @param startingPrice 起拍价（wei）
     * @param duration 拍卖持续时间（秒）
     * @return internalAuctionId 在拍卖合约中的内部拍卖ID
     */
    function createNFTAuction(
        uint256 factoryAuctionId,
        address nftContract,
        uint256 tokenId,
        uint256 startingPrice,
        uint256 duration
    ) external nonReentrant returns (uint256 internalAuctionId) {
        require(factoryAuctionId < allAuctions.length, "Invalid factory auction ID");
        AuctionInfo storage info = allAuctions[factoryAuctionId];
        require(info.active, "Auction contract closed");
        
        // 获取拍卖合约实例
        NFTAuctionMarketplace auction = NFTAuctionMarketplace(info.auctionAddress);
        
        // 调用拍卖合约的创建方法
        internalAuctionId = auction.createAuction(nftContract, tokenId, startingPrice, duration);
        
        return internalAuctionId;
    }

    /**
     * @dev 对指定拍卖合约中的拍卖出价
     * @param factoryAuctionId 工厂拍卖合约ID
     * @param internalAuctionId 内部拍卖ID
     */
    function placeBid(uint256 factoryAuctionId, uint256 internalAuctionId) external payable nonReentrant {
        require(factoryAuctionId < allAuctions.length, "Invalid factory auction ID");
        AuctionInfo storage info = allAuctions[factoryAuctionId];
        require(info.active, "Auction contract closed");
        
        NFTAuctionMarketplace auction = NFTAuctionMarketplace(info.auctionAddress);
        
        // 调用拍卖合约的出价方法，转发ETH
        auction.placeBid{value: msg.value}(internalAuctionId);

    }

    /**
     * @dev 结束指定拍卖合约中的拍卖
     * @param factoryAuctionId 工厂拍卖合约ID
     * @param internalAuctionId 内部拍卖ID
     */
    function endAuction(uint256 factoryAuctionId, uint256 internalAuctionId) external nonReentrant {
        require(factoryAuctionId < allAuctions.length, "Invalid factory auction ID");
        AuctionInfo storage info = allAuctions[factoryAuctionId];
        require(info.active, "Auction contract closed");
        
        NFTAuctionMarketplace auction = NFTAuctionMarketplace(info.auctionAddress);
        auction.endAuction(internalAuctionId);
        
    }

    /**
     * @dev 取消指定拍卖合约中的拍卖
     * @param factoryAuctionId 工厂拍卖合约ID
     * @param internalAuctionId 内部拍卖ID
     */
    function cancelAuction(uint256 factoryAuctionId, uint256 internalAuctionId) external nonReentrant {
        require(factoryAuctionId < allAuctions.length, "Invalid factory auction ID");
        AuctionInfo storage info = allAuctions[factoryAuctionId];
        require(info.active, "Auction contract closed");
        
        NFTAuctionMarketplace auction = NFTAuctionMarketplace(info.auctionAddress);
        auction.cancelAuction(internalAuctionId);
        
    }

    /**
     * @dev 从指定拍卖合约中提取退款
     * @param factoryAuctionId 工厂拍卖合约ID
     * @param internalAuctionId 内部拍卖ID
     */
    function withdrawRefund(uint256 factoryAuctionId, uint256 internalAuctionId) external nonReentrant {
        require(factoryAuctionId < allAuctions.length, "Invalid factory auction ID");
        AuctionInfo storage info = allAuctions[factoryAuctionId];
        require(info.active, "Auction contract closed");
        
        NFTAuctionMarketplace auction = NFTAuctionMarketplace(info.auctionAddress);
        auction.withdrawRefund(internalAuctionId);
        
    }

    
    /**
     * @dev 获取指定拍卖合约中的活跃拍卖列表
     */
    function getActiveAuctionsInContract(uint256 factoryAuctionId) external view returns (uint256[] memory) {
        require(factoryAuctionId < allAuctions.length, "Invalid factory auction ID");
        AuctionInfo storage info = allAuctions[factoryAuctionId];
        
        NFTAuctionMarketplace auction = NFTAuctionMarketplace(info.auctionAddress);
        return auction.getActiveAuctions();
    }

    /**
     * @dev 获取用户在指定拍卖合约中参与的拍卖
     */
    function getUserAuctionsInContract(uint256 factoryAuctionId, address user) external view returns (uint256[] memory) {
        require(factoryAuctionId < allAuctions.length, "Invalid factory auction ID");
        AuctionInfo storage info = allAuctions[factoryAuctionId];
        
        NFTAuctionMarketplace auction = NFTAuctionMarketplace(info.auctionAddress);
        return auction.getUserAuctions(user);
    }

    /**
     * @dev 获取所有工厂拍卖合约信息
     */
    function getAllFactoryAuctions() external view returns (AuctionInfo[] memory) {
        return allAuctions;
    }

    /**
     * @dev 获取所有拍卖合约数量
     */
    function allAuctionsLength() external view returns (uint256) {
        return allAuctions.length;
    }

    /**
     * @dev 根据ID获取拍卖合约信息
     */
    function getAuctionContractInfo(uint256 auctionId) external view returns (AuctionInfo memory) {
        require(auctionId < allAuctions.length, "Invalid auction ID");
        return allAuctions[auctionId];
    }

    /**
     * @dev 获取用户创建的所有拍卖合约ID
     */
    function getUserAuctionContracts(address user) external view returns (uint256[] memory) {
        return userAuctions[user];
    }
    
}
