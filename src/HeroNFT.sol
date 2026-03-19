// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import { VRFConsumerBaseV2Plus } from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import { VRFV2PlusClient } from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
import { VRFCoordinatorV2_5Mock } from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import { ERC721 } from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import { Base64 } from "@openzeppelin/contracts/utils/Base64.sol";
import { ReentrancyGuard } from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title VRF Random Stats Hero NFT
 * @notice Fully on-chain SVG NFTs with Chainlink VRF v2.5 (Sepolia)
 * @dev Security: contractOwner pattern + ReentrancyGuard.
 */
contract HeroNFT is ERC721, VRFConsumerBaseV2Plus, ReentrancyGuard {
    /*//////////////////////////////////////////////////////////////
                        CHAINLINK VRF CONFIG (SEPOLIA)
    //////////////////////////////////////////////////////////////*/
    bytes32 public immutable KEY_HASH;
    uint256 public sSubscriptionId;
    uint32 public constant CALLBACK_GAS_LIMIT = 250_000;
    uint16 public constant REQUEST_CONFIRMATIONS = 3;
    uint32 public constant NUM_WORDS = 7;
    uint256 public lastRequestId;
    /*//////////////////////////////////////////////////////////////
                              MINTING LOGIC
    //////////////////////////////////////////////////////////////*/
    uint256 public constant MINT_PRICE = 0.01 ether;
    uint256 public nextTokenId;

    /*//////////////////////////////////////////////////////////////
                              HERO STORAGE
    //////////////////////////////////////////////////////////////*/
    struct Hero {
        uint8[6] stats;
        uint8 rarity;
    }

    mapping(uint256 => Hero) public heroes;
    mapping(uint256 => address) public requestToMinter;

    /*//////////////////////////////////////////////////////////////
                                 CONTRACT OWNER
    //////////////////////////////////////////////////////////////*/
    address public contractOwner;
    event ContractOwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/
    event HeroRequested(uint256 indexed requestId, address indexed minter);
    event HeroMinted(uint256 indexed tokenId, address indexed owner, uint8 rarity);

    /*//////////////////////////////////////////////////////////////
                               CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/
    constructor(uint256 subscriptionId, address vrfCoordinator)
        ERC721("VRF Hero", "HERO")
        VRFConsumerBaseV2Plus(vrfCoordinator)
        ReentrancyGuard()
    {
        require(subscriptionId != 0, "HeroNFT: subscriptionId cannot be zero");
        require(vrfCoordinator != address(0), "HeroNFT: invalid coordinator");

        contractOwner = msg.sender;
        sSubscriptionId = subscriptionId;

        // Set correct KEY_HASH based on network
        if (block.chainid == 31_337) {
            KEY_HASH = 0x474e34a077df58807dbe9c96d3c009b23b3c6d0cce433e59bbf5b34f823bc56c; // Anvil mock
        } else {
            KEY_HASH = 0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae; // Sepolia
        }

        if (block.chainid != 31_337) {
            require(subscriptionId != 0, "HeroNFT: subscriptionId cannot be zero");
            require(vrfCoordinator != address(0), "HeroNFT: invalid coordinator");
        }

        emit ContractOwnershipTransferred(address(0), msg.sender);
    }

    /*//////////////////////////////////////////////////////////////
                                 MINT
    //////////////////////////////////////////////////////////////*/
    function mintHero() external payable nonReentrant {
        require(msg.value == MINT_PRICE, "HeroNFT: Must send exactly 0.01 ETH");

        uint256 requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: KEY_HASH,
                subId: sSubscriptionId,
                requestConfirmations: REQUEST_CONFIRMATIONS,
                callbackGasLimit: CALLBACK_GAS_LIMIT,
                numWords: NUM_WORDS,
                extraArgs: VRFV2PlusClient._argsToBytes(VRFV2PlusClient.ExtraArgsV1({ nativePayment: true }))
            })
        );

        requestToMinter[requestId] = msg.sender;
        emit HeroRequested(requestId, msg.sender);
    }

    /**
     * @notice LOCAL TESTING ONLY 
     */
    function mintHeroLocal() external payable {
        require(msg.value == MINT_PRICE, "HeroNFT: Must send exactly 0.01 ETH");

        uint256 requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: KEY_HASH,
                subId: sSubscriptionId,
                requestConfirmations: REQUEST_CONFIRMATIONS,
                callbackGasLimit: CALLBACK_GAS_LIMIT,
                numWords: NUM_WORDS,
                extraArgs: VRFV2PlusClient._argsToBytes(VRFV2PlusClient.ExtraArgsV1({ nativePayment: true }))
            })
        );

        requestToMinter[requestId] = msg.sender;
        lastRequestId = requestId; // ← NEW
        emit HeroRequested(requestId, msg.sender);
    }

    /*//////////////////////////////////////////////////////////////
                            VRF CALLBACK
    //////////////////////////////////////////////////////////////*/
    function fulfillRandomWords(uint256 requestId, uint256[] calldata randomWords) internal override {
        address minter = requestToMinter[requestId];
        require(minter != address(0), "HeroNFT: Request not found");

        delete requestToMinter[requestId];

        uint8[6] memory stats;
        for (uint256 i = 0; i < 6; i++) {
            stats[i] = uint8((randomWords[i] % 100) + 1);
        }
        uint8 rarityRoll = uint8((randomWords[6] % 100) + 1);

        uint256 tokenId = nextTokenId++;
        heroes[tokenId] = Hero({ stats: stats, rarity: rarityRoll });
        _mint(minter, tokenId);

        emit HeroMinted(tokenId, minter, rarityRoll);
    }

    /*//////////////////////////////////////////////////////////////
                        ON-CHAIN METADATA (SVG + JSON)
    //////////////////////////////////////////////////////////////*/
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        require(_ownerOf(tokenId) != address(0), "HeroNFT: Token does not exist");

        Hero memory hero = heroes[tokenId];
        string memory svg = _generateSvg(hero);
        string memory json = _generateJson(tokenId, svg, hero);

        return string(abi.encodePacked("data:application/json;base64,", Base64.encode(bytes(json))));
    }

    /**
     * @notice Helper to retrieve full Hero data
     * @dev Used by tests + frontend if needed
     */
    function getHero(uint256 tokenId) public view returns (Hero memory) {
        return heroes[tokenId];
    }

    // ──────────────────────────────────────────────────────────────
    // PRIVATE HELPERS
    // ──────────────────────────────────────────────────────────────
    function _generateSvg(Hero memory hero) private pure returns (string memory) {
        string[6] memory statNames = ["STRENGTH", "AGILITY", "INTELLIGENCE", "VITALITY", "LUCK", "CHARISMA"];
        string memory rarityName = _getRarityName(hero.rarity);
        string memory borderColor = _getRarityColor(hero.rarity);

        string memory statsSvg = "";
        for (uint256 i = 0; i < 6; i++) {
            uint256 barWidth = (hero.stats[i] * 280) / 100;
            statsSvg = string(
                abi.encodePacked(
                    statsSvg,
                    '<text x="30" y="',
                    uint2str(220 + i * 35),
                    '" fill="#ddd" font-size="14">',
                    statNames[i],
                    "</text>",
                    '<rect x="140" y="',
                    uint2str(207 + i * 35),
                    '" width="',
                    uint2str(barWidth),
                    '" height="18" rx="4" fill="',
                    borderColor,
                    '" />',
                    '<text x="430" y="',
                    uint2str(222 + i * 35),
                    '" fill="#fff" font-size="14" text-anchor="end">',
                    uint2str(hero.stats[i]),
                    "</text>"
                )
            );
        }

        return string(
            abi.encodePacked(
                '<svg xmlns="http://www.w3.org/2000/svg" width="500" height="600" viewBox="0 0 500 600">',
                '<rect width="500" height="600" fill="#0f172a" rx="20"/>',
                '<rect x="20" y="20" width="460" height="560" rx="15" fill="none" stroke="',
                borderColor,
                '" stroke-width="8"/>',
                '<text x="250" y="80" text-anchor="middle" fill="#fff" font-size="32" font-weight="bold">VRF HERO</text>',
                '<text x="250" y="120" text-anchor="middle" fill="#a5b4fc" font-size="18">',
                rarityName,
                " HERO</text>",
                '<circle cx="250" cy="190" r="50" fill="#1e2937" stroke="',
                borderColor,
                '" stroke-width="6"/>',
                statsSvg,
                "</svg>"
            )
        );
    }

    function _generateJson(uint256 tokenId, string memory svg, Hero memory hero) private pure returns (string memory) {
        string memory rarityName = _getRarityName(hero.rarity);
        return string(
            abi.encodePacked(
                '{"name":"VRF Hero #',
                uint2str(tokenId),
                '","description":"Fully on-chain Chainlink VRF Hero NFT. Minted on Sepolia.","image":"data:image/svg+xml;base64,',
                Base64.encode(bytes(svg)),
                '","attributes":[',
                '{"trait_type":"Rarity","value":"',
                rarityName,
                '"},',
                '{"trait_type":"Strength","value":',
                uint2str(hero.stats[0]),
                "},",
                '{"trait_type":"Agility","value":',
                uint2str(hero.stats[1]),
                "},",
                '{"trait_type":"Intelligence","value":',
                uint2str(hero.stats[2]),
                "},",
                '{"trait_type":"Vitality","value":',
                uint2str(hero.stats[3]),
                "},",
                '{"trait_type":"Luck","value":',
                uint2str(hero.stats[4]),
                "},",
                '{"trait_type":"Charisma","value":',
                uint2str(hero.stats[5]),
                "}]}"
            )
        );
    }

    function _getRarityName(uint8 roll) private pure returns (string memory) {
        if (roll >= 96) return "Legendary";
        if (roll >= 81) return "Epic";
        if (roll >= 61) return "Rare";
        return "Common";
    }

    function _getRarityColor(uint8 roll) private pure returns (string memory) {
        if (roll >= 96) return "#facc15";
        if (roll >= 81) return "#a855f7";
        if (roll >= 61) return "#3b82f6";
        return "#22c55e";
    }

    function uint2str(uint256 value) private pure returns (string memory) {
        if (value == 0) return "0";
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits--;
            buffer[digits] = bytes1(uint8(48 + (value % 10)));
            value /= 10;
        }
        return string(buffer);
    }

    /**
     * @notice LOCAL TESTING ONLY
     */
    function fulfillRandomWordsLocal(uint256 requestId, uint256[] calldata randomWords) external {
        require(block.chainid == 31_337, "HeroNFT: only for Anvil local testing");
        fulfillRandomWords(requestId, randomWords);
    }

    /*//////////////////////////////////////////////////////////////
                               CONTRACT OWNER ONLY
    //////////////////////////////////////////////////////////////*/
    modifier onlyContractOwner() {
        require(msg.sender == contractOwner, "HeroNFT: caller is not the owner");
        _;
    }

    function withdraw() external onlyContractOwner nonReentrant {
        (bool success,) = contractOwner.call{ value: address(this).balance }("");
        require(success, "HeroNFT: Withdraw failed");
    }

    function setSubscriptionId(uint256 newSubscriptionId) external onlyContractOwner {
        require(newSubscriptionId != 0, "HeroNFT: Invalid subscription ID");
        sSubscriptionId = newSubscriptionId;
    }

    function transferContractOwnership(address newOwner) external onlyContractOwner {
        require(newOwner != address(0), "HeroNFT: new owner is zero address");
        emit ContractOwnershipTransferred(contractOwner, newOwner);
        contractOwner = newOwner;
    }
}
