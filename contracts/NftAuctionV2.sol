// SPDX-License-Identifier: MIT
pragma  solidity ^0.8.0;

// import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

// import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
// // 导入OpenZeppelin的可升级合约库
// import "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
// import "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";

import "./NftAuction.sol";


contract NftAuctionV2 is NftAuction  {

    // 测试新版本升级是否成功
   function testUpgrade()public view returns(string memory){
          string memory helloWorld = "solidity upgrade test Hello!";
        return helloWorld;
   }
}