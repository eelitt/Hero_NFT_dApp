// script/DeployHeroNFTLocal.s.sol
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import { HeroNFT } from "../src/HeroNFT.sol";
import { VRFCoordinatorV2_5Mock } from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import { Script } from "forge-std/Script.sol";
import { console } from "forge-std/console.sol";

contract DeployHeroNFTLocal is Script {
    function run() external {
        uint256 deployerPrivateKey = 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80;

        vm.startBroadcast(deployerPrivateKey);

        console.log("=== Deploying VRF HeroNFT (Dummy Pattern - No Simulation Hell) ===");

        // Deploy coordinator
        VRFCoordinatorV2_5Mock coordinator = new VRFCoordinatorV2_5Mock(0.25 ether, 1e9, 4_289_527_751_874_512);

        vm.roll(100);

        // Deploy HeroNFT with DUMMY subId = 1 (this is the only thing that never reverts)
        HeroNFT nft = new HeroNFT(1, address(coordinator));
        console.log("HeroNFT deployed at:", address(nft));

        vm.stopBroadcast();

        console.log("=====================================");
        console.log("HERO NFT IS LIVE WITH REAL BYTECODE");
        console.log("COPY THIS ADDRESS TO .env:");
        console.log(address(nft));
        console.log("=====================================");
    }
}
