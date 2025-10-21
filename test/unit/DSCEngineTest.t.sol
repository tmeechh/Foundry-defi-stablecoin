// SPDX-License-Identifier: MIT

pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {DeployDSC} from "../../script/DeployDSC.s.sol";
import {DecentralizedStableCoin} from "../../src/DecentralizedStableCoin.sol";
import {DSCEngine} from "../../src/DSCEngine.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {ERC20Mock} from "../mocks/ERC20Mock.sol";
import {MockV3Aggregator} from "../mocks/MockV3Aggregator.sol";

contract DSCEngineTest is Test {
    DeployDSC deployer;
    DecentralizedStableCoin dsc;
    DSCEngine dsce;
    HelperConfig config;
    address ethUsdPriceFeed;
    address btcUsdPriceFeed;
    address weth;

    address public USER = makeAddr("user");
    uint256 public constant AMOUNT_COLLATERAL = 10 ether;
    uint256 public constant STARTING_ERC20_BALANCE = 10 ether;

    function setUp() public {
        deployer = new DeployDSC();
        (dsc, dsce, config) = deployer.run();
        (ethUsdPriceFeed, btcUsdPriceFeed, weth,,) = config.activeNetworkConfig();

        ERC20Mock(weth).mint(USER, STARTING_ERC20_BALANCE);
    }

    //////////////////
    // Constructor  Tests //
    //////////////////
    address[] public tokenAddresses;
    address[] public priceFeedAddresses;

    function testRevertsIfTokenLengthDosentMatchPriceFeeds() public {
        tokenAddresses.push(weth);
        priceFeedAddresses.push(ethUsdPriceFeed);
        priceFeedAddresses.push(btcUsdPriceFeed);

        vm.expectRevert(DSCEngine.DSCEngine__TokenAddressAndPriceFeedAddressesMustBeSameLength.selector);
        new DSCEngine(tokenAddresses, priceFeedAddresses, address(dsc));
    }

    function testConstructorSetsPriceFeedsCorrectly() public view {
        address feed = dsce.getCollateralTokenPriceFeed(weth);
        assertEq(feed, ethUsdPriceFeed);
    }

    //////////////////
    // Price Feed Tests //
    //////////////////

    function testGetUsdValue() public {
        uint256 ethAmount = 15e18;
        // 15e18 * 2000/ETH = 30,000E18
        uint256 expectedUsd = 30000e18;
        uint256 actualUsd = dsce.getUsdValue(weth, ethAmount);
        assertEq(expectedUsd, actualUsd);
    }

    function testGetTokenFromUsd() public {
        uint256 usdAmount = 100 ether;
        // $2,000 / ETH, $100
        uint256 expectedWeth = 0.05 ether;
        uint256 actualWeth = dsce.getTokenAmountFromUsd(weth, usdAmount);
        assertEq(expectedWeth, actualWeth);
    }

    //////////////////
    // Deposit Collateral Tests //
    //////////////////

    function testRevertsIfCollateralZero() public {
        vm.startPrank(USER);
        ERC20Mock(weth).approve(address(dsce), AMOUNT_COLLATERAL);

        vm.expectRevert(DSCEngine.DSCEngine__NeedsMoreThanZero.selector);
        dsce.depositCollateral(weth, 0);
        vm.stopPrank();
    }

    function testRevertUnanpproveCollateral() public {
        ERC20Mock ranToken = new ERC20Mock("RAN", "RAN", USER, AMOUNT_COLLATERAL);
        vm.startPrank(USER);
        vm.expectRevert(DSCEngine.DSCEngine__NotAllowedToken.selector);
        dsce.depositCollateral(address(ranToken), AMOUNT_COLLATERAL);
        vm.stopPrank();
    }

    modifier depositedCollateral() {
        vm.startPrank(USER);
        ERC20Mock(weth).approve(address(dsce), AMOUNT_COLLATERAL);
        dsce.depositCollateral(weth, AMOUNT_COLLATERAL);
        vm.stopPrank();
        _;
    }

    function testCanDepositCollateralAndAccountInfo() public depositedCollateral {
        (uint256 totalDscMinted, uint256 collateralValueInUsd) = dsce.getAccountInformation(USER);

        uint256 expectedTotalDscMinted = 0;
        uint256 expectedDepositAmount = dsce.getTokenAmountFromUsd(weth, collateralValueInUsd);
        assertEq(totalDscMinted, expectedTotalDscMinted);
        assertEq(AMOUNT_COLLATERAL, expectedDepositAmount);
    }

    function testDepositCollateralAndMintDscWorks() public {
        vm.startPrank(USER);
        ERC20Mock(weth).approve(address(dsce), AMOUNT_COLLATERAL);
        dsce.depositCollateralAndMintDsc(weth, AMOUNT_COLLATERAL, 100 ether);
        (uint256 minted, uint256 collateral) = dsce.getAccountInformation(USER);
        assertEq(minted, 100 ether);
        assertGt(collateral, 0);
        vm.stopPrank();
    }

    //////////////////
    // Minting Logic & Burn Tests //
    //////////////////

    function testCanMintDscAfterDeposit() public depositedCollateral {
        vm.startPrank(USER);
        dsce.mintDsc(100 ether); // Mint within healthy range
        (uint256 totalDscMinted,) = dsce.getAccountInformation(USER);
        assertEq(totalDscMinted, 100 ether);
        vm.stopPrank();
    }

    function testCanBurnDsc() public depositedCollateral {
        vm.startPrank(USER);
        dsce.mintDsc(100 ether);
        dsc.approve(address(dsce), 100 ether);
        dsce.burnDsc(100 ether);
        (uint256 totalMinted,) = dsce.getAccountInformation(USER);
        assertEq(totalMinted, 0);
        vm.stopPrank();
    }

    function testRevertBurnZero() public {
        vm.expectRevert(DSCEngine.DSCEngine__NeedsMoreThanZero.selector);
        dsce.burnDsc(0);
    }

    //////////////////
    // Redeeming Collateral//
    //////////////////
    function testCanRedeemCollateral() public depositedCollateral {
        vm.startPrank(USER);
        dsce.redeemCollateral(weth, 5 ether);
        vm.stopPrank();

        (uint256 totalMinted, uint256 valueUsd) = dsce.getAccountInformation(USER);
        assertEq(totalMinted, 0);
        assertLt(valueUsd, 20000 ether);
    }

    // Collateral + DSC Getters Tests

    function testGetAccountCollateralValue() public depositedCollateral {
        uint256 value = dsce.getAccountCollateralValue(USER);
        assertGt(value, 0);
    }

    function testGetUsdValueAndTokenAmountFromUsdInverse() public {
        uint256 usdValue = dsce.getUsdValue(weth, 1 ether);
        uint256 tokenBack = dsce.getTokenAmountFromUsd(weth, usdValue);
        assertApproxEqAbs(tokenBack, 1 ether, 1);
    }

    // depositCollateralAndMintDsc reverts when collateral = 0
    function testDepositCollateralAndMintDscRevertsIfZeroCollateral() public {
        vm.startPrank(USER);
        ERC20Mock(weth).approve(address(dsce), AMOUNT_COLLATERAL);
        vm.expectRevert(DSCEngine.DSCEngine__NeedsMoreThanZero.selector);
        dsce.depositCollateralAndMintDsc(weth, 0, 100 ether);
        vm.stopPrank();
    }

    //////////////////
    // Health Factor Tests & Internal Reverts //
    //////////////////

    function testRevertWhenHealthFactorBreaksOnMint() public depositedCollateral {
        vm.startPrank(USER);
        uint256 tooMuchToMint = 30000 ether;

        // Calculate the expected health factor
        uint256 collateralValue = dsce.getAccountCollateralValue(USER);
        uint256 expectedHealthFactor = (collateralValue * 50 / 100 * 1e18) / tooMuchToMint; // Adjust based on your LIQUIDATION_THRESHOLD

        vm.expectRevert(abi.encodeWithSelector(DSCEngine.DSCEngine__BreakHealthFactor.selector, expectedHealthFactor));
        dsce.mintDsc(tooMuchToMint);
        vm.stopPrank();
    }

    function testRevertRedeemIfHealthFactorBreaks() public depositedCollateral {
        vm.startPrank(USER);
        dsce.mintDsc(10000 ether);
        vm.expectRevert(abi.encodeWithSelector(DSCEngine.DSCEngine__BreakHealthFactor.selector, 0));

        dsce.redeemCollateral(weth, AMOUNT_COLLATERAL);
        vm.stopPrank();
    }

    function testHealthFactorIsMaxIfNoDscMinted() public depositedCollateral {
        uint256 hf = dsce.getHealthFactor(USER);
        assertEq(hf, type(uint256).max);
    }

    //////////////////
    //Liquidation Flow //
    //////////////////
    function testCanLiquidateUnderCollateralizedUser() public depositedCollateral {
        // Step 1: USER deposits and mints safely
        vm.startPrank(USER);
        dsce.mintDsc(5000 ether); //  within healthy limit
        vm.stopPrank();

        // Step 2: ETH price crashes (makes user undercollateralized)
        MockV3Aggregator(ethUsdPriceFeed).updateAnswer(800e8);

        // Step 3: Liquidator setup
        address liquidator = makeAddr("liquidator");
        ERC20Mock(weth).mint(liquidator, 50 ether);
        vm.startPrank(liquidator);
        ERC20Mock(weth).approve(address(dsce), 50 ether);
        dsce.depositCollateral(weth, 50 ether);

        uint256 debtToCover = 1000 ether;
        dsce.mintDsc(debtToCover);
        dsc.approve(address(dsce), debtToCover);

        // Step 4: Perform liquidation
        dsce.liquidate(weth, USER, debtToCover);
        vm.stopPrank();
    }

    function testRevertIfLiquidatingHealthyUser() public depositedCollateral {
        vm.startPrank(USER);
        dsce.mintDsc(100 ether); // healthy mint
        vm.stopPrank();

        address liquidator = makeAddr("liquidator");
        ERC20Mock(weth).mint(liquidator, 10 ether);
        vm.startPrank(liquidator);
        ERC20Mock(weth).approve(address(dsce), 10 ether);
        dsce.depositCollateral(weth, 10 ether);
        dsce.mintDsc(100 ether);
        dsc.approve(address(dsce), 100 ether);
        vm.expectRevert(DSCEngine.DSCEngine__HealthFactorOk.selector);
        dsce.liquidate(weth, USER, 100 ether);
        vm.stopPrank();
    }

    function testRevertIfLiquidationNotImprovesHealthFactor() public depositedCollateral {
        // Mint DSC but keep HF ok
        vm.startPrank(USER);
        dsce.mintDsc(8000 ether);
        vm.stopPrank();

        // Price drop not enough to make user liquidatable
        MockV3Aggregator(ethUsdPriceFeed).updateAnswer(1900e8); // <- less drop!

        address liquidator = makeAddr("liquidator");
        ERC20Mock(weth).mint(liquidator, 5 ether);

        vm.startPrank(liquidator);
        ERC20Mock(weth).approve(address(dsce), 5 ether);
        dsce.depositCollateral(weth, 5 ether);
        dsce.mintDsc(100 ether);
        dsc.approve(address(dsce), 100 ether);

        // Expect revert because user is not liquidatable
        vm.expectRevert(DSCEngine.DSCEngine__HealthFactorOk.selector);
        dsce.liquidate(weth, USER, 1 ether);
        vm.stopPrank();
    }

    ///////////////////////////////////
    // . Internal Reverts and Edge Cases //
    ////////////////////////////////////

    function testRevertDepositWithZero() public {
        vm.startPrank(USER);
        ERC20Mock(weth).approve(address(dsce), 0);
        vm.expectRevert(DSCEngine.DSCEngine__NeedsMoreThanZero.selector);
        dsce.depositCollateral(weth, 0);
        vm.stopPrank();
    }

    function testRedeemMoreThanDepositedReverts() public depositedCollateral {
        vm.startPrank(USER);
        vm.expectRevert(DSCEngine.DSCEngine__TransferFailed.selector);
        dsce.redeemCollateral(weth, AMOUNT_COLLATERAL + 1);
        vm.stopPrank();
    }

    function testRevertBurnWithoutApproval() public depositedCollateral {
        vm.startPrank(USER);
        dsce.mintDsc(100 ether);
        vm.stopPrank();

        address randomUser = makeAddr("randomUser");
        vm.startPrank(randomUser);

        vm.expectRevert();
        dsce.burnDsc(100 ether);

        vm.stopPrank();
    }

    function testGettersWork() public depositedCollateral {
        address[] memory tokens = dsce.getCollateralTokens();
        assertGt(tokens.length, 0);

        uint256 minted = dsce.getDscMinted(USER);
        assertEq(minted, 0);

        uint256 balance = dsce.getCollateralBalanceOfUser(USER, weth);
        assertEq(balance, AMOUNT_COLLATERAL);
    }

    function testRevertWhenPriceIsZero() public {
        MockV3Aggregator(ethUsdPriceFeed).updateAnswer(0);
        vm.startPrank(USER);
        ERC20Mock(weth).approve(address(dsce), AMOUNT_COLLATERAL);
        dsce.depositCollateral(weth, AMOUNT_COLLATERAL);
        vm.expectRevert();
        dsce.mintDsc(100 ether);
        vm.stopPrank();
    }

    ///////////////////////////////////
    // . Event Emission Tests //
    ////////////////////////////////////

    function testEmitCollateralDepositedEvent() public {
        vm.startPrank(USER);
        ERC20Mock(weth).approve(address(dsce), AMOUNT_COLLATERAL);
        vm.expectEmit(true, true, false, true);
        emit DSCEngine.CollateralDeposited(USER, weth, AMOUNT_COLLATERAL);
        dsce.depositCollateral(weth, AMOUNT_COLLATERAL);
        vm.stopPrank();
    }

    ///////////////////////////////////
    // . Getter Consistency Checks //
    ////////////////////////////////////

    function testGetCollateralBalanceMatchesState() public depositedCollateral {
        uint256 stored = dsce.getCollateralBalanceOfUser(USER, weth);
        assertEq(stored, AMOUNT_COLLATERAL);
    }

    // Multiple user scnario
    function testMultipleUsersIndependentBalances() public depositedCollateral {
        address USER2 = makeAddr("user2");
        ERC20Mock(weth).mint(USER2, STARTING_ERC20_BALANCE);

        vm.startPrank(USER2);
        ERC20Mock(weth).approve(address(dsce), 5 ether);
        dsce.depositCollateral(weth, 5 ether);
        vm.stopPrank();

        uint256 user1Balance = dsce.getCollateralBalanceOfUser(USER, weth);
        uint256 user2Balance = dsce.getCollateralBalanceOfUser(USER2, weth);
        assertEq(user1Balance, AMOUNT_COLLATERAL);
        assertEq(user2Balance, 5 ether);
    }

    ///////////////////////////////////
    // Full Flow Integration Test//
    ////////////////////////////////////

    function testFullLifecycle() public {
        vm.startPrank(USER);
        ERC20Mock(weth).approve(address(dsce), AMOUNT_COLLATERAL);
        dsce.depositCollateralAndMintDsc(weth, AMOUNT_COLLATERAL, 500 ether);

        dsc.approve(address(dsce), 500 ether);
        dsce.burnDsc(500 ether);
        dsce.redeemCollateral(weth, AMOUNT_COLLATERAL);

        (uint256 minted, uint256 collateral) = dsce.getAccountInformation(USER);
        assertEq(minted, 0);
        assertEq(collateral, 0);
        vm.stopPrank();
    }

    function testUsdConversionRoundTripPrecision() public {
        uint256 usd = dsce.getUsdValue(weth, 1 ether);
        uint256 backToToken = dsce.getTokenAmountFromUsd(weth, usd);
        assertApproxEqAbs(backToToken, 1 ether, 10); // within 10 wei tolerance
    }

}
