# 🏆 Proof-of-Work NFT Badges

A Clarity smart contract system for issuing work completion proof NFTs to freelancers on the Stacks blockchain.

## 🎯 Overview

This contract enables clients to create work projects and issue NFT badges to freelancers as verifiable proof of completed work. Each badge represents a completed project with metadata including work details, completion date, and verification status.

## ✨ Features

- 👥 **Dual Registration**: Separate profiles for freelancers and clients
- 📋 **Project Creation**: Clients can create work projects with detailed requirements
- 🔧 **Work Submission**: Freelancers submit completed work with proof hashes
- ✅ **Approval System**: Client approval triggers NFT badge minting
- 🏅 **Reputation Tracking**: Automatic reputation scoring based on completed work
- 🔄 **Badge Transfers**: Transfer badges between freelancers with reasons
- ❌ **Rejection/Resubmission**: Handle work rejections and resubmissions
- 🛡️ **Verification**: Contract owner can verify freelancer and client accounts

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/stacks/clarinet)
- Node.js (for testing)

### Installation

```bash
npm install
clarinet check
```

## 📖 Usage

### 1. Registration

**Register as Freelancer:**
```clarity
(contract-call? .Proof-of-Work-NFT-Badges register-freelancer 
  (list "Web Development" "Smart Contracts" "UI/UX"))
```

**Register as Client:**
```clarity
(contract-call? .Proof-of-Work-NFT-Badges register-client)
```

### 2. Create Work Project

```clarity
(contract-call? .Proof-of-Work-NFT-Badges create-work-project
  'ST1FREELANCER123...
  "Build E-commerce Website"
  "Complete responsive e-commerce site with payment integration"
  "Web Development"
  u7
  u5000000
  u30)
```

### 3. Submit Work

```clarity
(contract-call? .Proof-of-Work-NFT-Badges submit-work
  u1
  "QmYourIPFSHashHere1234567890abcdef1234567890abcdef12345678")
```

### 4. Approve and Mint Badge

```clarity
(contract-call? .Proof-of-Work-NFT-Badges approve-work u1)
```

## 📊 Data Structures

### 🏅 Badge Metadata
- `freelancer`: Badge holder
- `client`: Project creator
- `work-title`: Project title (max 100 chars)
- `work-description`: Detailed description (max 500 chars)
- `completion-date`: Block height when completed
- `verification-status`: Current status (pending/submitted/approved/rejected)
- `skill-category`: Type of work (max 50 chars)
- `difficulty-level`: 1-10 scale
- `payment-amount`: Project value in micro-STX
- `work-duration`: Expected duration in days

### 👤 Freelancer Profile
- `total-badges`: Number of earned badges
- `reputation-score`: Cumulative score based on completed work
- `skills`: List of up to 10 skills
- `join-date`: Registration block height
- `verified`: Contract owner verification status

### 🏢 Client Profile
- `total-projects`: Number of created projects
- `total-spent`: Total payment amount across projects
- `join-date`: Registration block height
- `verified`: Contract owner verification status

## 🔍 Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-badge-metadata` | Get badge details by ID |
| `get-freelancer-profile` | Get freelancer profile |
| `get-client-profile` | Get client profile |
| `get-work-submission` | Get submission details |
| `get-badge-transfer` | Get transfer history |
| `get-next-badge-id` | Get next available badge ID |
| `get-badge-owner` | Get current badge owner |
| `get-freelancer-badge-count` | Count of freelancer's badges |
| `get-client-project-count` | Count of client's projects |

## 🔧 Public Functions

| Function | Description |
|----------|-------------|
| `register-freelancer` | Register as freelancer with skills |
| `register-client` | Register as project client |
| `create-work-project` | Create new work project |
| `submit-work` | Submit completed work with proof |
| `approve-work` | Approve work and mint badge |
| `reject-work` | Reject submitted work |
| `resubmit-work` | Resubmit after rejection |
| `transfer-badge` | Transfer badge to another freelancer |
| `verify-freelancer` | Verify freelancer account (owner only) |
| `verify-client` | Verify client account (owner only) |
| `set-contract-owner` | Update contract owner |

## 🎯 Workflow

```mermaid
graph TD
    A[Client Registers] --> B[Freelancer Registers]
    B --> C[Client Creates Project]
    C --> D[Freelancer Submits Work]
    D --> E{Client Reviews}
    E -->|Approve| F[NFT Badge Minted]
    E -->|Reject| G[Work Rejected]
    G --> H[Freelancer Resubmits]
    H --> E
    F --> I[Reputation Updated]
```

## ⚠️ Error Codes

- `u401`: Not authorized
- `u404`: Badge/Profile not found
- `u409`: Already exists
- `u400`: Invalid input
- `u403`: Not verified
- `u410`: Already approved

## 🧪 Testing

```bash
npm test
```

## 📝 License

This project is open source and available under the MIT License.

---

Built with ❤️ on Stacks blockchain
