# 🪙 Foundry DeFi Stablecoin

A decentralized stablecoin system where users can deposit **WETH** and **WBTC** as collateral to mint a token pegged to the **USD**.

### 🔗 Example Contracts
- [DSCEngine Example](https://sepolia.etherscan.io/address/0x091ea0838ebd5b7dda2f2a641b068d6d59639b98#code)
- [Decentralized Stablecoin Example](https://sepolia.etherscan.io/address/0xf30021646269007b0bdc0763fd736c6380602f2f#code)

---

## 📘 Table of Contents

- [About](#about)
- [Getting Started](#getting-started)
  - [Requirements](#requirements)
  - [Quickstart](#quickstart)
- [Usage](#usage)
  - [Start a Local Node](#start-a-local-node)
  - [Deploy](#deploy)
  - [Deploy to Testnet or Mainnet](#deployment-to-a-testnet-or-mainnet)
  - [Testing](#testing)
- [Scripts](#scripts)
- [Estimate Gas](#estimate-gas)
- [Formatting](#formatting)
- [Slither](#slither)
- [Additional Info](#additional-info)
- [Thank You](#thank-you)

---

## 🧩 About

This project is a **collateral-backed stablecoin system** inspired by MakerDAO.  
Users can:
- Deposit **WETH** and **WBTC**.
- Mint **USD-pegged stablecoins**.
- Redeem collateral anytime if their health factor remains above the threshold.

---

## ⚙️ Getting Started

### Requirements

- [Git](https://git-scm.com/book/en/v2/Getting-Started-Installing-Git)
  ```bash
  git --version
  ```
- [Foundry](https://getfoundry.sh/)
  ```bash
  forge --version
  ```

---

### Quickstart

```bash
git clone https://github.com/tmeechh/Foundry-defi-stablecoin
cd Foundry-defi-stablecoin
forge build
```

---

## 🚀 Usage

### Start a Local Node

```bash
make anvil
```

### Deploy (Local Network)

In a new terminal, with your local node running:
```bash
make deploy
```

### Deploy - Other Network
See [Deployment to a testnet or mainnet](#deployment-to-a-testnet-or-mainnet)

---

## 🧪 Testing

This project includes **unit tests** and **fuzz tests**.

Run all tests:
```bash
forge test
```

Check coverage:
```bash
forge coverage
```

Detailed coverage debug:
```bash
forge coverage --report debug
```

---

## 🌐 Deployment to a Testnet or Mainnet

### 1. Setup Environment Variables

Create a `.env` file (check `.env.example` for reference):

- `PRIVATE_KEY`: Wallet private key *(for testing only)*  
- `SEPOLIA_RPC_URL`: Sepolia testnet RPC URL (from [Alchemy](https://alchemy.com/?a=673c802981))  
- `ETHERSCAN_API_KEY`: (optional) For contract verification  

### 2. Get Testnet ETH
Visit [faucets.chain.link](https://faucets.chain.link/) and request Sepolia ETH.

### 3. Deploy to Sepolia
```bash
make deploy ARGS="--network sepolia"
```

---

## 🧰 Scripts (Using cast)

### 1. Get WETH
```bash
cast send 0xdd13E55209Fd76AfE204dBda4007C227904f0a81 "deposit()" \
--value 0.1ether --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY
```

### 2. Approve WETH
```bash
cast send 0xdd13E55209Fd76AfE204dBda4007C227904f0a81 \
"approve(address,uint256)" 0x091EA0838eBD5b7ddA2F2A641B068d6D59639b98 \
1000000000000000000 --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY
```

### 3. Deposit Collateral and Mint DSC
```bash
cast send 0x091EA0838eBD5b7ddA2F2A641B068d6D59639b98 \
"depositCollateralAndMintDsc(address,uint256,uint256)" \
0xdd13E55209Fd76AfE204dBda4007C227904f0a81 \
100000000000000000 10000000000000000 \
--rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY
```

---

## ⛽ Estimate Gas

```bash
forge snapshot
```
Output: `.gas-snapshot`

---

## 🎨 Formatting

```bash
forge fmt
```

---

## 🔍 Slither (Static Analysis)

```bash
slither . --config-file slither.config.json
```

---

## 📚 Additional Info

### Is `chainlink-brownie-contracts` official?

Yes.  
The repository [chainlink-brownie-contracts](https://github.com/smartcontractkit/chainlink-brownie-contracts)  
is maintained by the **official Chainlink team** under `smartcontractkit`.

**Summary:**
1. It’s an official Chainlink-maintained repository.  
2. It packages contracts from the verified release cycle on npm (`@chainlink/contracts`).  
3. Safe to use with Foundry-based projects.

---

## 💬 Thank You!

If you found this helpful, consider following or supporting the project.

**ETH / zkSync / Arbitrum / Optimism:**  
`tmeech.eth` → `0x82820463bEBD0BAdacB84A8AaBe90e42f6dAaDE2`

[![Taiwo Esan Twitter](https://img.shields.io/badge/Twitter-1DA1F2?style=for-the-badge&logo=twitter&logoColor=white)](https://twitter.com/tmeech_)
