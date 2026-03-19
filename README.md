# VRF Random Stats Hero NFT ** WORK IN PROGRESS**

An on-chain ERC-721 NFT that mints procedurally-generated Hero NFTs using Chainlink VRF v2.5 for provable randomness. Each mint produces 6 random stats (1-100), a rarity tier, and a 100% on-chain SVG + JSON metadata payload — no off-chain hosting required.

Why this project?
- Demonstrates integrating Chainlink VRF v2.5 with Solidity for secure randomness.
- Shows how to generate fully on-chain SVG images and metadata for gas-conscious collectibles.
- Built and tested with Foundry for fast local development.

## Features
- Provable randomness via Chainlink VRF v2.5 (native LINK payment pattern)
- 100% on-chain metadata and SVG image generation
- Rarity tiers derived from random stats (Common / Rare / Epic / Legendary)
- ERC-721 compliant token with secure withdraw pattern and owner controls
- Local testing with a VRFCoordinatorV2_5Mock and Foundry tests

## Repo structure
- `script/` — deployment scripts (Forge Script format)
- `src/` — smart contract source (`HeroNFT.sol`)
- `test/` — Foundry tests (`HeroNFT.t.sol`)
- `lib/` — third-party libraries (Chainlink, OpenZeppelin, forge-std)
- `broadcast/` & `cache/` — forge run output and caches

## Contracts
- `HeroNFT.sol` — Main ERC-721 contract. Mints NFTs, requests randomness, consumes VRF responses, computes stats/rarity, and builds the on-chain SVG + metadata JSON.

## Quick Start (Development)
Prerequisites: `foundry` (forge/anvil) installed. See Foundry docs for install steps.

1. Install dependencies

```bash
forge install
```

2. Copy env file and configure (if needed)

```bash
cp .env.example .env
```

3. Run local Anvil node (example)

```bash
anvil --chain-id 31337
```

4. Run tests

```bash
forge test -vvv
```

5. Run a deployment script (example)

```bash
forge script script/DeployHeroNFTLocal.s.sol:DeployHeroNFTLocal --fork-url http://localhost:8545 -vvvv
```

## Testing
- Unit and integration tests live in `test/`. Tests use a `VRFCoordinatorV2_5Mock` to simulate VRF callbacks and verify stat generation, rarity calculation, and SVG/metadata correctness.

## Configuration
- Environment variables and network-specific values (e.g., VRF subscription ID, coordinator address, keyHash) should be set via `.env` or replaced in the relevant scripts before deploying to testnets/mainnet.

## License
- Check repository root for license file.



