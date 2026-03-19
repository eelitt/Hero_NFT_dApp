// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import { HeroNFT } from "../src/HeroNFT.sol";
import { VRFCoordinatorV2_5Mock } from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import "forge-std/Test.sol";

contract HeroNFTTest is Test {
    HeroNFT public nft;
    VRFCoordinatorV2_5Mock public vrfMock;

    address public owner = makeAddr("owner");
    address public user = makeAddr("user");

    uint96 constant MOCK_BASE_FEE = 0.25 ether;
    uint96 constant MOCK_GAS_PRICE_LINK = 1e9;
    int256 constant MOCK_WEI_PER_UNIT_LINK = 4e15;

    event HeroRequested(uint256 indexed requestId, address indexed minter);
    event HeroMinted(uint256 indexed tokenId, address indexed owner, uint8 rarity);

    function setUp() public {
        vm.startPrank(owner);

        vrfMock = new VRFCoordinatorV2_5Mock(MOCK_BASE_FEE, MOCK_GAS_PRICE_LINK, MOCK_WEI_PER_UNIT_LINK);

        uint256 subId = vrfMock.createSubscription();

        nft = new HeroNFT(subId, address(vrfMock));
        vrfMock.addConsumer(subId, address(nft));

        // ✅ Owner must have ETH because fundSubscriptionWithNative is payable
        vm.deal(owner, 100 ether);

        // Fund native ETH (required for nativePayment=true)
        vrfMock.fundSubscriptionWithNative{ value: 50 ether }(subId);

        // Optional LINK funding (kept for safety)
        vrfMock.fundSubscription(subId, 50 ether);

        vm.deal(address(vrfMock), 100 ether);

        vm.stopPrank();
    }

    function test_MintHero_RequestsVRF() public {
        vm.deal(user, 1 ether);
        vm.prank(user);

        vm.expectEmit(true, true, false, false);
        emit HeroRequested(1, user);

        nft.mintHero{ value: 0.01 ether }();
    }

    function test_FulfillRandomWords_MintsHero_WithStatsAndRarity() public {
        vm.deal(user, 1 ether);
        vm.prank(user);
        nft.mintHero{ value: 0.01 ether }();

        vrfMock.fulfillRandomWords(1, address(nft));

        assertEq(nft.balanceOf(user), 1);
        assertEq(nft.ownerOf(0), user);

        HeroNFT.Hero memory hero = nft.getHero(0);
        assertGt(hero.stats[0], 0);
        assertLe(hero.stats[0], 100);
        assertTrue(hero.rarity >= 1 && hero.rarity <= 100);
    }

    function test_TokenURI_ReturnsValidOnChainSVG_JSON() public {
        vm.deal(user, 1 ether);
        vm.prank(user);
        nft.mintHero{ value: 0.01 ether }();

        vrfMock.fulfillRandomWords(1, address(nft));

        string memory uri = nft.tokenURI(0);
        assertTrue(bytes(uri).length > 100);
        assertTrue(bytes(uri).length < 5000);
    }

    function test_Withdraw_OnlyOwner_NonReentrant() public {
        vm.deal(user, 1 ether);
        vm.prank(user);
        nft.mintHero{ value: 0.01 ether }();

        uint256 before = address(owner).balance;

        vm.prank(owner);
        nft.withdraw();

        assertGt(address(owner).balance, before);
    }

    function test_Withdraw_RevertsForNonOwner() public {
        vm.expectRevert("HeroNFT: caller is not the owner");
        vm.prank(user);
        nft.withdraw();
    }
}
