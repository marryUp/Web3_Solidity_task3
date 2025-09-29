const {deployments, ethers, upgrades, getNamedAccounts} = require("hardhat")

const fs = require("fs")
const path = require("path")
const { pseudoRandomBytes } = require("crypto")

module.exports = async ({getNamedAccounts, deployments}) => {
    const {deployer} = getNamedAccounts()
    const {save} = deployments

    //1. 获取之前部署代理合约地址
    const deployFilePath = path.resolve(__dirname, "./.cache/proxyNftAuction.json")

    //2. 读取文件内容
    const deployFileData = fs.readFileSync(deployFilePath)

    //3. 获取文件中需要的参数
    const {addressProxy,address, abi} = JSON.parse(deployFileData);

     const code = await ethers.provider.getCode(addressProxy);
    if (code === "0x") {
        console.log("地址没有合约代码");
        return;
    }else{
        console.log("已经获取地址，有代码。。。。")
    }

    //4. 获取需要升级的新版本合约工厂
    const nftAuctionV2 = await ethers.getContractFactory("NftAuctionV2")

    //5. 通过执行upgrades.upgradeproxy升级新合约
    const nftAuctionProxy =  await upgrades.upgradeProxy(addressProxy, nftAuctionV2)

    //6. 等待升级部署确认
    await nftAuctionProxy.waitForDeployment()

    //7. 验证是否是新版本的
    const proxyAddressV2 = await nftAuctionProxy.getAddress()
    console.log("打印升级前，部署代理合约地址：", addressProxy)
    console.log("打印升级后，部署代理合约地址：", proxyAddressV2)


    const addressV2 = await upgrades.erc1967.getImplementationAddress(proxyAddressV2)
    console.log("打印升级前，部署合约地址：", address)
    console.log("打印升级后，部署合约地址：", addressV2)

    //8. 保存更新部署信息
    await save("nftAuctionProxyV2", {
        abi: nftAuctionV2.interface.format("json"),
        address: proxyAddressV2
    })


}

module.exports.tags = ["upgradeNftAuctionDeploy", "all"]