const { ethers, deployments, getNamedAccounts } = require("hardhat")
const { expect } = require("chai")
const helpers = require("@nomicfoundation/hardhat-network-helpers")


//1.声明测试拍卖合约，异步方法参数
describe("AuctionContract test !", async function () {
    it("test auction creating", async function () {
        //0. 声明局部变量
        const [signer, buyer, buyer2] = await ethers.getSigners()
        console.log("signer地址为:", signer)

        //1 运行部署拍卖合约的部署脚本
        await deployments.fixture(["nftAuctionDeploy"])

        //2 获取已经部署的信息
        const nftAuctionProxyInfo = await deployments.get("NftAuctionProxy")

        //3 通过代理合约的地址获取拍逻辑卖合约的实例
        const nftAuction = await ethers.getContractAt("NftAuction", nftAuctionProxyInfo.address)

        //4 部署测试代币，通过工厂合约部署测试ERC20的合约
        const testERC20Factory = await ethers.getContractFactory("TestERC20")
        //5 部署ERC20的合约
        const testERC20Deploy = await testERC20Factory.deploy()
        //6 等待区块部署确认
        const testERC20Suc = await testERC20Deploy.waitForDeployment()
        //7      获取ERC20的合约的地址
        const testERC20Address = await testERC20Suc.getAddress()
        console.log("testERC20Address地址为。。。::", testERC20Address)
        //8    以signer账户连接给buyer买家直接账户转账1000个测试币
        let tx = await testERC20Deploy.connect(signer).transfer(buyer, ethers.parseEther("1000"))
        //9     等待转账交易完成
        await tx.wait()
        //10    以signer账户连接给buyer买家直接账户转账1100个测试币
        tx = await testERC20Deploy.connect(signer).transfer(buyer2, ethers.parseEther("1000"))
        //11     等待转账交易完成
        await tx.wait()


        //12 调用 balanceOf 函数查询余额
        const buyer2Address = buyer2.address;
        const balance = await testERC20Deploy.balanceOf(buyer2Address);
        console.log("buyer2 的代币余额 (原始数值):", balance.toString());

        //13 将余额格式化为带小数位的易读格式（例如，18位小数）
        const formattedBalance = ethers.formatUnits(balance, 18);
        console.log("buyer2 的代币余额 (格式化后):", formattedBalance);


        //14 检查账户余额
        const balanceNew = await ethers.provider.getBalance(await signer.getAddress());
        console.log("账户ETH余额:", ethers.formatEther(balanceNew));

        //15部署两个价格预言机
        //15 通过合约工厂获取AggreagatorV3工厂实例，返回实例
        const aggreagatorV3 = await ethers.getContractFactory("AggreagatorV3")
        //15.1.1部署预言机合约，设置初始价格为10000USD=1ETH,返回ETH预言机
        const priceFeedETHDeploy = await aggreagatorV3.deploy(4000)
        //15.1.2 等待部署完成返回已部署的ETH合约实例
        await priceFeedETHDeploy.waitForDeployment();
        //15.1.3获取ETH预言机合约地址
        const priceFeedETHAddress = await priceFeedETHDeploy.getAddress()
        //15.1.4打印ETH预言机地址
        console.log("打印ETH预言机地址::", priceFeedETHAddress)

        //15.2.1 部署预言机合约，设置初始价格为1USD=1ETH,返回ETH预言机
        const priceFeedUSDCDeploy = await aggreagatorV3.deploy(1)
        //15.2.2 等待部署完成返回已部署的USDC合约实例
        await priceFeedUSDCDeploy.waitForDeployment()
        //15.2.3获取USDC预言机合约地址
        const priceFeedUSDCAddress = await priceFeedUSDCDeploy.getAddress()
        //15.2.4打印USDC预言机地址
        console.log("打印USDC预言机地址::", priceFeedUSDCAddress)

        //16 定义对象数组列表{token,预言机地址}
        const tokenUsd = [{//ETH
            tokenAddress: ethers.ZeroAddress,
            priceFeedAddress: priceFeedETHAddress
        }, {
            tokenAddress: testERC20Address,
            priceFeedAddress: priceFeedUSDCAddress
        }]

        //17 遍历对象数组，调用设置价格预言机映射方法，将内容赋值到拍卖合约
        for (let i = 0; i < 2; i++) {
            const { tokenAddress, priceFeedAddress } = tokenUsd[i]
            await nftAuction.setDataFeedMapping(tokenAddress, priceFeedAddress)
        }

        //18 获取测试721合约工厂
        const testERC721Factory = await ethers.getContractFactory("TestERC721")
        //19 部署测试721，返回实例
        const testERC721Deploy = await testERC721Factory.deploy()
        //20 等待部署，
        await testERC721Deploy.waitForDeployment()
        //21 获取地址
        const testERC721Address = await testERC721Deploy.getAddress()
        //22 打印ERC721地址
        console.log("打印ERC721地址::", testERC721Address)

        //23 循环遍历铸造10个NFT,
        for (let i = 0; i < 20; i++) {
            await testERC721Deploy.mint(signer, i + 1)
        }

        //24 指定第一个token参与拍卖
        const tokenId = 11

        //25 给代理合约授权管理所有NFT
        tx = await testERC721Deploy.connect(signer).setApprovalForAll(nftAuctionProxyInfo.address, true)
        await tx.wait()
        //26 USDC参与竞价：先授权给代理合约可以转走buyer任意的USDC币
        tx = await testERC20Deploy.connect(signer).approve(nftAuctionProxyInfo.address, ethers.MaxUint256)
        await tx.wait()
        tx = await testERC20Deploy.connect(buyer).approve(nftAuctionProxyInfo.address, ethers.MaxUint256)
        await tx.wait()
        tx = await testERC20Deploy.connect(buyer2).approve(nftAuctionProxyInfo.address, ethers.MaxUint256)
        await tx.wait()
        //27 以拍卖实例创建拍卖
        await nftAuction.connect(signer).createAuction(
            testERC721Address,
            tokenId,
            ethers.parseEther("0.001"),
            10000
        )
        //28 获取创建的拍卖信息
        const auctionRes = await nftAuction.auctionMapping(0);
        console.log("拍卖创建成功。。。::", auctionRes)


        //29 购买者参与拍卖：buyer使用ETH参与第一个竞拍，在value中出0.01个eth,
        tx = await nftAuction.connect(buyer).placeBid(
            0,
            ethers.parseEther("13"),
            testERC20Address,
            // {value: ethers.parseEther("0.0013")}
        )
        //30 等待交易完成
        await tx.wait()
        console.log("buyer拍卖参与成功。。。")
        //31 第一个参与拍卖后的拍卖信息
        const auctionRese = await nftAuction.auctionMapping(0);
        console.log("buyer参加拍卖成功1。。。::", auctionRese)

        //32 买家buyer使用USDCc参与竞拍，在接口amount出价为101，使用usdctoken地址
        tx = await nftAuction.connect(buyer2).placeBid(
            0,
            ethers.parseEther("15"),
            testERC20Address
        )
        //33 等待交易完成
        await tx.wait()
        //34 获取第二个竞拍者参与后的拍卖信息
        const auctionResd = await nftAuction.auctionMapping(0);
        console.log("buyer2参加拍卖成功2。。。::", auctionResd)

        //33 结束拍卖：让合约内时间流失,等待30s
        // 让时间流失，保证窗口关闭
        await helpers.time.increase(10000)
        // 模拟挖矿
        await helpers.mine()
        //34 获取NFT的原始拥有者
        const nftOwnerOld = await testERC721Deploy.ownerOf(tokenId)
        console.log("获取token原有地址：：", nftOwnerOld)
        //35 获取signer的ERC20余额
        const balanceSin = await testERC20Deploy.balanceOf(signer.address);
        console.log("signer 的代币余额 (拍卖前):", balanceSin.toString());

        //36 以拍卖创建者执行结束拍卖后的逻辑
        console.log("拍卖结束开始操作。。。")
        tx = await nftAuction.connect(signer).endAuction(0)
        await tx.wait()
        console.log("拍卖结束成功。。。")
        //37 验证结果：获取地址一个拍卖信息
        const auctionResult = await nftAuction.auctionMapping(0)

        //38 验证最高出价者账户地址和buyer地址是否一样
        expect(auctionResult.maxPriceAddress).to.equal(buyer2.address)
        //39 验证最高价格是否是15
        expect(auctionResult.maxPrice).to.equal(ethers.parseEther("15"))

        //40 验证NFT所有权是否等于购买者地址
        const nftOwner = await testERC721Deploy.ownerOf(tokenId)
        expect(nftOwner).to.equal(buyer2.address)
        console.log("获取token拍卖结束后有地址：：", nftOwner)
        console.log("获取出价最高中拍者地址：：", buyer2.address)
        //41 验证下拍卖创建者的余额
        const balanceSinNew = await testERC20Deploy.balanceOf(signer.address);
        console.log("signer 的代币余额 (拍卖后):", balanceSinNew.toString());
        expect(balanceSinNew).to.greaterThan(balanceSin)

    })

})
