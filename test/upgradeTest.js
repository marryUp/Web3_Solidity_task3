const {ethers, deployments, upgrades} = require("hardhat")
const {expect} = require("chai")

describe("upgrades test!", async function(){
    it("should print out hello", async function(){
        //0 获取测试用户
        const [signer, buyer, buyer2] = await ethers.getSigners()

        //1 执行部署脚本
        await deployments.fixture(["nftAuctionDeploy"])
        //2 获取代理合约保存信息            
        const auctionProxyInfo = await deployments.get("NftAuctionProxy")
        const auctionProxyAddress = auctionProxyInfo.address
        //3 通过代理合约获取名为NftAuction的逻辑合约
        const nftAuction = await ethers.getContractAt("NftAuction", auctionProxyAddress)
        //4 获取ERC721合约工厂
        const testERC721Factory = await ethers.getContractFactory("TestERC721")
        //5 执行部署合约
        const testERC721Deploy = await testERC721Factory.deploy()
        //6 等待合约部署完成
        const testERC721 = await testERC721Deploy.waitForDeployment()
        //7 获取部署合约后的地址
        const testERC721Address = await testERC721.getAddress()
        //8 mint10个NFT
        for(let i=0; i<20; i++){
            await testERC721.mint(signer.address, i+1)
        }
        //9 指定tokenId参加拍卖
        const tokenId = 11
        //10 NFT给拍卖合约授权，可以接收管理NFT
        await testERC721.connect(signer).approve(auctionProxyAddress, tokenId)
        //11 创建拍卖，时间是1000s，起拍价是0.001geETH
        await nftAuction.connect(signer).createAuction(
            testERC721Address,
            tokenId,
            ethers.parseEther("0.0011"),
            1000
        )
        //12 获取刚刚创建的拍卖并打印
        const auction = await nftAuction.auctionMapping(0)
        console.log("第一次创建的拍卖信息：：", auction)
        //13 获取实现合约的地址
        const nftAutionAddress = await nftAuction.getAddress()
        console.log("普通获取的实现合约地址：：", nftAutionAddress)
        const nftAutionAddress1967 = await upgrades.erc1967.getImplementationAddress(auctionProxyAddress)
        console.log("通过代理1967获取的实现合约地址：：", nftAutionAddress1967)
        //14 执行升级的合约脚本
        await deployments.fixture(["upgradeNftAuctionDeploy"])
        //15 升级后，读取升级前创建的拍卖的信息
        const nftAuctionAddressV2 = await upgrades.erc1967.getImplementationAddress(auctionProxyAddress)
        //16 对比升级前后的实现合约的地址是否相同
        console.log("升级后的实现合约地址为：：", nftAuctionAddressV2)
        //17 通过代理合约地址获取升级的实现合约实例
        const nftAuctionV2 = await ethers.getContractAt("NftAuctionV2", auctionProxyAddress)
        //18 调用升级后的实现合约的新方法
        const upgradesRes = await nftAuctionV2.testUpgrade()
        console.log("升级后调用V2的方法返回：：",upgradesRes)
        //19 验证新老合约创建的拍卖开始时间是否相同
        expect(nftAuctionAddressV2).not.equal(nftAutionAddress1967)
        //20 验证新老合约的tokenId是否相同
        const auction2 = await nftAuctionV2.auctionMapping(0)
        console.log("升级后获取的拍卖信息：：", auction2)
        expect(auction2.tokenId).to.equal(tokenId)
    })
})