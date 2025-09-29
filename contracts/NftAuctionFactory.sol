//SPDX-License-Identifier:MIT

pragma solidity ^0.8.0;

import "./NftAuction.sol";

contract NftAuctionFactory is NftAuction{
    // 创建过得拍卖合约地址
    address[] public auctionAddrs;

    //NFTtokenId 和拍卖实体的映射，可以知道NFT在哪个拍卖里面
    mapping(uint256 => NftAuction) public tokenAuctionMapping;

    //记录创建事件
    event AuctionCreate(address indexed auctionAddress, uint256 tokenId);

    function createNftAuction(
            address _nftAddress,//参与拍卖的NFT合约地址
            uint256 _tokenId,   //参与拍卖的NFT的tokenId
            uint256 _startPrice, //起拍价和延续时间
            uint256 _openTimes
    )public
    returns(address){
        NftAuction nftAuction = new NftAuction();
        // 初始化参数
        nftAuction.initialize();
        // 创建合约
        nftAuction.createAuction(
            _nftAddress,
            _tokenId,
            _startPrice,
            _openTimes
            );

        // 部署拍卖合约的地址
        auctionAddrs.push(address(nftAuction));
        // 映射记录
        tokenAuctionMapping[_tokenId] = nftAuction;
        //提交创建事件
        emit AuctionCreate(address(nftAuction), _tokenId);

        return address(nftAuction);
    }

    // 获取已创建的拍卖合约地址列表
    function getAuctions()external view returns(address[] memory){
        return auctionAddrs;
    }

    // 通过tokenId获取拍卖合约信息
    function getAuctionAddrByTokenId(uint256 tokenId) public view returns(address){
        return address(tokenAuctionMapping[tokenId]);
    }

}