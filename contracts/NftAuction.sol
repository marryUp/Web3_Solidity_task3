// SPDX-License-Identifier: MIT
pragma  solidity ^0.8.0;


import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
// 导入OpenZeppelin的可升级合约库
import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

import "@openzeppelin/contracts/utils/Strings.sol";

// /**
//  * 概述：拍卖创建合约，负责创建拍卖，参与拍卖，结束拍卖，使用了uups升级，chailnk喂价功能，
//  * 作者：ml本地和测试网络部署完成、本地测试完成
//  * @todo 未做的是：1、Factory部署，和Factory测试：（整体流程：通过工厂获取实例，用创建拍卖，在工厂里获取创建拍卖合约的地址，下面测试拍卖的流程和上面一样）
//  * @todo 跨链，看看文档，无需集成到该项目，只需要知道是怎么实现的就可以
//  * 
//  */

contract NftAuction is Initializable, UUPSUpgradeable  {
    using Strings for uint256;

    struct Auction{
          // 下一个拍卖id
        uint256 auctionId;
        // 拍卖发起者
        address auctionOwner;
        // 开始时间
        uint256 startTime;
        // 持续时间
        uint256 openTimes;
        // 是否关闭了
        bool ended ;

        // 起拍价这里单位是eth
        uint256 startPrice;
        // 最高价
        uint256 maxPrice;//不同的合约地址，表示不同的币
        // 最高出价者账户地址
        address maxPriceAddress;

        // NFT地址
        address nftAddr;
        // NFTtokenId
        uint256 tokenId;

        // token合约地址
        address payTokenAddress;

    }
    // token地址和喂价实例mapping
    mapping(address => AggregatorV3Interface) public dataFeedMapping;


    // 管理员
    address public admin;
    // 下一个拍卖id
    uint256 public nextAuctionId;

    // 拍卖列表
    mapping(uint256 => Auction) public auctionMapping;


    // 升级专用函数
   function initialize() public initializer {
         admin = msg.sender;
    }

    //设置映射赋值，给喂价合约备用
    function setDataFeedMapping(address _payTokenAddress, address _dataFeedAddr) public {
        dataFeedMapping[_payTokenAddress] = AggregatorV3Interface(_dataFeedAddr);
    }

    // USDC||USDT/USD:99965679,ETH/USD:400688000000
    // 获取币对应的单价，可以理解成汇率，结果是正常值乘以了10的8次方
    function getDataFeedPrice(address  _payTokenAddress) public view returns(uint256){
        AggregatorV3Interface priceFeed = dataFeedMapping[_payTokenAddress];
        // prettier-ignore
        (
            /* uint80 roundId */,
            int256 answer,
            /*uint256 startedAt*/,
            /*uint256 updatedAt*/,
            /*uint80 answeredInRound*/
        ) = priceFeed.latestRoundData();

        return uint256(answer);
    }


    //1. 卖家发起拍卖，上传NTF、设置起拍价格、时间，返回一个拍卖id。
    function createAuction(
            address _nftAddress,//参与拍卖的NFT合约地址
            uint256 _tokenId,   //参与拍卖的NFT的tokenId
            uint256 _startPrice, //起拍价和延续时间
            uint256 _openTimes)public {
        // 判断时间是否大于60秒
        require(_openTimes > 10, "open time too short!");

        // 判断起拍价格是否大于0
        require(_startPrice > 0 , "start price must greate than zero!");
        // 判断该NFT是否是当前消息发送者的
        require(IERC721(_nftAddress).ownerOf(_tokenId) == msg.sender, "Not token owner"); 

        // 将NFT交给合约
        IERC721(_nftAddress).safeTransferFrom(msg.sender, address(this), _tokenId);

        // 开始创建拍卖
        auctionMapping[nextAuctionId] = Auction({
            auctionId: nextAuctionId,
            auctionOwner: msg.sender,
            startTime: block.timestamp,
            openTimes: _openTimes,
            ended: false,
            startPrice: _startPrice,
            nftAddr: _nftAddress,
            tokenId: _tokenId,
            maxPrice: 0,
            maxPriceAddress: address(0),
            payTokenAddress: address(0)
        });

        //下一个拍卖id自增+1
        nextAuctionId++;

    }


    //2. 买家参与竞拍，输入金额、参与拍卖的id、
    function placeBid(uint256 _auctionId, uint256 _payAmount, address _tokenAddress)external payable{
        Auction storage auction = auctionMapping[_auctionId];

        // 判断当前拍卖是否结束,是否在拍卖期间
        require(!auction.ended && block.timestamp < auction.startTime + auction.openTimes , "the auction has ended!");

        // 判断出价合约是以太原生币还是ERC20代币，原生币的话，在value输入框中获取值
        _payAmount = (_tokenAddress == address(0))? msg.value: _payAmount;

        uint256 payAmount;//参与拍卖者出价，计算后的美元价格
        uint256 maxAount ;// 上一个人出的最高价，计算后的美元
        uint256 startPrice;//拍卖设置的起拍价格eth,这里要获取计算出的美元
        payAmount = (_payAmount*getDataFeedPrice(_tokenAddress));//获取到函数中输入的值乘以汇率除以10的8次方
        // 计算上一个人出的最高价换算成USD
        maxAount = (auction.maxPrice * getDataFeedPrice(auction.payTokenAddress));
         // 计算上一个人出的最高价换算成USD
        startPrice = (auction.startPrice * getDataFeedPrice(address(0)));

        // 判断出价是否大于最高价，是否大于起始价格，美元标准
        require(payAmount > maxAount && payAmount > startPrice, "plase make a big price!");


        // 高于最高价的情况下，将出价转给合约
        if(msg.sender == address(0)){//原生币，直接转账
            payable(address(this)).transfer(_payAmount);
        }else{//ERC20代币，将代币以ERC20协议转给当前拍卖合约
            bool success = IERC20(_tokenAddress).transferFrom(msg.sender, address(this), _payAmount);
            require(success, "Transfer failed");
        }

        // 将之前最高价退费
        if(auction.maxPrice > 0){
            //判断上次最高价token是原生币还是ERC20代币
            if(auction.payTokenAddress == address(0)){//原生币，直接转账
                payable(auction.maxPriceAddress).transfer(auction.maxPrice);
            }else{//ERC20代币,退回原来账户原来金额
                IERC20(auction.payTokenAddress).transfer(auction.maxPriceAddress,auction.maxPrice);
            }
        }

        // 最后将最新出的高价信息更新
        // 跟新最高出价账户地址
        auction.maxPriceAddress = msg.sender;
        // 跟新最高出价
        auction.maxPrice = _payAmount;
        // 跟新最高出价token地址
        auction.payTokenAddress = _tokenAddress;

    }

    //3. 时间到了以后拍卖结算。结束拍卖
    function endAuction(uint256 _auctionId)public  returns(bool){
        Auction storage auction = auctionMapping[_auctionId];
        //判断合约时间达到了，但是还没有结算结束
        require(!auction.ended && block.timestamp> auction.startTime + auction.openTimes ,"Auction has not ended!");
        //判断只有拍卖创建人才能操作
        require(auction.auctionOwner == msg.sender , "is not the owner!");



         // 先验证tokenId存在
        try IERC721(auction.nftAddr).ownerOf(auction.tokenId) returns (address owner) {
            require(owner == address(this), "Not NFT owner");
        } catch {
            revert("NFT does not exist");
        }

        // 转移NFT给最高价者
        IERC721(auction.nftAddr).safeTransferFrom(address(this), auction.maxPriceAddress, auction.tokenId);


        // 转移最高资金给到卖家
        if(auction.payTokenAddress == address(0)){//原生币转账
            payable(auction.auctionOwner).transfer(auction.maxPrice);
        }else{// ERC20代币转账
            bool success = IERC20(auction.payTokenAddress).transfer( auction.auctionOwner, auction.maxPrice);
            require(success, "endAuction Transfer failed");
        }

        // 结束该拍卖
        auction.ended = true;
        return true;
    }

    //获取当前合约的余额
    function getThisBalance()public returns(uint256){
        return address(this).balance;
    }

    // 定义升级权限， 只有拍卖管理员可以用
    function _authorizeUpgrade(address) internal view override {
        // 只有管理员可以升级合约
        require(msg.sender == admin, "Only admin can upgrade");
    }

    // ERC721 安全转账的握手协议，确保合约能够正确的接收和处理NFT,防止NFT被永久锁定
    function onERC721Received(
        address operator,
        address from,
        uint256 tokenId,
        bytes calldata data
    ) external pure returns (bytes4) {
        return this.onERC721Received.selector;
    }

    // 或者更简单的方式
    function addressToString(address addr) public pure returns (string memory) {
        return Strings.toHexString(addr);
    }

    // 工具类
    function uintToString(uint256 value) public pure returns (string memory) {
        return value.toString();
    }

}