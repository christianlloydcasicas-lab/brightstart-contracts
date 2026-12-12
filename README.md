# BrightStart — Zero-Gas Early Childhood Milestone & Automated Grant Protocol on Base

**BrightStart** is an on-chain public goods and early childhood development (ECD) grant protocol built on **Base**. It enables accredited daycare educators and barangay health workers (starting with a pilot model for **Barangay Basak, Lapu-Lapu City**) to log verifiable child development milestones with **zero gas fees** and trigger **automated, tamper-proof grant disbursements** directly from smart contract escrow.

---

## Why BrightStart?
Traditional early childhood nutrition, literacy, and attendance grants suffer from two major bottlenecks:
1. **Reporting Friction & Gas Barriers:** Frontline daycare educators do not hold ETH, manage seed phrases, or pay gas fees to submit attendance and learning progress.
2. **Delayed & Opaque Disbursements:** Donors and local government units (LGUs) wait months for manual paper audits before releasing funds, with limited real-time visibility into whether milestones were genuinely achieved.

**BrightStart solves both end-to-end:**
- **Zero-Gas Educator UX (ERC-4337 + Coinbase Smart Wallet):** Educators sign in via Coinbase Smart Wallet (Passkey / local smart account) and submit milestones with **0 ETH**—all UserOperations are sponsored via Coinbase Developer Platform (CDP) Paymaster.
- **Verifiable On-Chain Credentials (EAS):** Every milestone creates a structured, revocable **Ethereum Attestation Service (EAS)** record bound to the child's pseudonymized ID, barangay code, milestone category, score, and hashed daycare identifier.
- **Trustless Escrow Release (`BrightStartVault`):** Upon attestation confirmation, `BrightStartVault` verifies that (a) the attester holds `ACCREDITED_TEACHER_ROLE` in `BrightStartRoleRegistry`, (b) the attestation matches the required EAS Schema UID, and (c) the attestation UID has never been redeemed before—releasing escrowed ETH immediately to the designated recipient.
- **Public Donor & Barangay Audit Ledger:** Anyone can inspect real-time `TrancheReleased` events on-chain with one-click verification links to BaseScan and EAS Scan.

---

## System Architecture

```text
+-----------------------+       1. Sign Milestone (0 ETH)      +---------------------------+

|  Accredited Educator  | -----------------------------------> |  Coinbase Smart Account   |
|  (Daycare / Barangay) |                                      |  (ERC-4337 / Passkey)     |
+-----------------------+                                      +---------------------------+
                                                                             |
                                                            2. Gasless UserOp (CDP Paymaster)
                                                                             v
+-----------------------+       4. releaseTranche(id, uid)     +---------------------------+

|   BrightStartVault    | <----------------------------------- |   EAS (Base Sepolia)      |
|  (Automated Escrow)   |                                      |  0x4200...0021            |
+-----------------------+                                      +---------------------------+

            |                                                                |
            |--- Checks ACCREDITED_TEACHER_ROLE via BrightStartRoleRegistry  |
            |--- Verifies Schema UID & Replay Protection                     |
            v                                                                v
+-----------------------+                                      +---------------------------+

|   Grant Recipient     |                                      |  Public Audit Ledger      |
| (Instant ETH Payout)  |                                      |  (BaseScan + EAS Scan)    |
+-----------------------+                                      +---------------------------+
```

---

## Live Base Sepolia Deployments (Chain ID: `84532`)

| Component | Contract / Identifier |
| :--- | :--- |
| **BrightStartRoleRegistry** | `0xE690a9ACC635B95AD72AfE14566b6cb888B6C5F8` |
| **BrightStartVault** | `0xCEd8348b7180E415196292d4AAFfC9974046FEe4` |
| **EAS Contract (Base Sepolia)** | `0x4200000000000000000000000000000000000021` |
| **Milestone Schema UID** | `0x90e0470b15b865f213b60e0e00f15172d4c23648041c4a98baef1bf874434873` |
| **Verified Milestone #4 Payout Tx** | `0x14044f7e746364c4514e05a287914484d9f167f684c17a9f2d0f7e342f40eabc` |
| **Verified Milestone #5 Payout Tx** | `0x8a65d3ab65e4d0fc2977fdb12678be0517ca957e06fa6435244700ab5295910d` |

### EAS Milestone Schema
```solidity
uint256 childID, address educator, uint16 barangayID, uint8 milestoneType, uint8 scoreOrLevel, bytes32 daycareCodeHash, uint64 timestamp, bytes extraData
```

---

## Tech Stack
- **Smart Contracts:** Solidity, Foundry (`forge`, `cast`), OpenZeppelin `AccessControl` & `ReentrancyGuard`, Ethereum Attestation Service (`IEAS`)
- **Frontend & Account Abstraction:** Next.js (App Router), TypeScript, Tailwind CSS, `viem`, `wagmi`, `permissionless`, Coinbase Smart Wallet (`toCoinbaseSmartAccount`), Coinbase Developer Platform (CDP) Paymaster

---

## Quickstart

### 1. Contracts (`brightstart-contracts`)
```bash
cd brightstart-contracts
forge build
forge test
```

### 2. Frontend Portal (`brightstart-web`)
```bash
cd brightstart-web
npm install
```

Create `.env.local` inside `brightstart-web`:
```env
NEXT_PUBLIC_CDP_PAYMASTER_URL=https://coinbase.com
```

Start the development server:
```bash
npm run dev
```

Open `http://localhost:3000` (or deploy to Vercel over HTTPS to enable native WebAuthn Coinbase Passkey login).

---

## Security & Privacy Highlights
- **Child Data Privacy:** No child names, birthdates, or personally identifiable information (PII) are stored on-chain—only pseudonymous `childID` numbers and `keccak256` hashes of daycare codes.
- **Anti-Fraud & Replay Protection:** `BrightStartVault` enforces role-gated attestation verification (`ACCREDITED_TEACHER_ROLE`), strict schema matching, and single-use `usedAttestations[uid]` tracking so no milestone attestation can ever be claimed twice.
