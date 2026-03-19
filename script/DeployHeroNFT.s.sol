// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import { HeroNFT } from "../src/HeroNFT.sol";
import { HelperConfig } from "./HelperConfig.s.sol";
import { Script } from "forge-std/Script.sol";
import { console } from "forge-std/console.sol";

contract DeployHeroNFT is Script {
    function run() external returns (HeroNFT) {
        HelperConfig helper = new HelperConfig();

        vm.startBroadcast();

        address vrfCoordinator;
        uint256 subId;

        // Sepolia
        HelperConfig.NetworkConfig memory config = helper.getSepoliaConfig();
        vrfCoordinator = config.vrfCoordinator;
        subId = config.subscriptionId;
        console.log("Using real Sepolia VRF");

        HeroNFT nft = new HeroNFT(subId, vrfCoordinator);

        vm.stopBroadcast();

        console.log("=====================================");
        console.log("VRF HERO NFT DEPLOYED SUCCESSFULLY!");
        console.log("Network          :", block.chainid == 31_337 ? "Anvil Local" : "Sepolia");
        console.log("Contract Address :", address(nft));
        console.log("VRF Coordinator  :", vrfCoordinator);
        console.log("Subscription ID  :", subId);
        console.log("=====================================");

        return nft;
    }
}
