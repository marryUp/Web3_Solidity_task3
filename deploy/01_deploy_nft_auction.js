//导包
const {deployments, upgrades,ethers, getNamedAccounts} = require("hardhat");

const fs = require("fs");
const path = require("path");
//声明导出异步部署方法
module.exports = async({getNamedAccounts, deployments}) => {
    // 引入账户
    const {save} = deployments
    const {deployer} = getNamedAccounts()

    // 1. 获取要部署的合约工厂
    const nftAuction = await ethers.getContractFactory("NftAuction")
    // 2. 使用 `deployProxy` 进行部署
    const nftAuctionProxy = await upgrades.deployProxy(
        nftAuction,
        [],//初始化参数
        {
        initializer: "initialize",//指定初始化函数
        kind: 'uups'
        }
    )

    // 3. 等待部署完成
    await nftAuctionProxy.waitForDeployment()


    // 4. 获取代理合约的地址
    const nftAuctionProxyAddr = await nftAuctionProxy.getAddress()
    console.log("获取代理合约的地址", nftAuctionProxyAddr)

    // 5. 获取当前实现的逻辑合约地址
    const nftAuctionImpAddr = await upgrades.erc1967.getImplementationAddress(nftAuctionProxyAddr)
    console.log("获取当前实现的逻辑合约地址:", nftAuctionImpAddr)
    // 6. 获取 ProxyAdmin 地址
    const nftAuctionAdminAddr = await upgrades.erc1967.getAdminAddress(nftAuctionProxyAddr)
    console.log("获取 ProxyAdmin 地址:", nftAuctionAdminAddr)

    // 7. 手动部署缓存部署信息
    // 设置存储路径
    const storePath = path.resolve(__dirname, "./.cache/proxyNftAuction.json");
    console.log("保存路径：", storePath)
    fs.writeFileSync(
        storePath,
        JSON.stringify({
           addressProxy: nftAuctionProxyAddr,
           address: nftAuctionImpAddr,
            abi: nftAuction.interface.format("json"),
        })
    )


    

    // 8.使用hardhat部署插件保存部署记录
    await save("NftAuctionProxy",{
        abi: nftAuction.interface.format("json"),
        address: nftAuctionProxyAddr,
        // args: [],
        // log: true
    })


}

module.exports.tags = ["nftAuctionDeploy", "all"]






    