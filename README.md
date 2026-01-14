# MayorVote

On-chain voting contract facilitating mayoral campaign coordination and referendum participation through transparent ballot mechanics and weighted stakeholder voting.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [Error Codes](#error-codes)
- [License](#license)

## Overview

MayorVote is a Clarity smart contract designed for the Stacks blockchain that enables transparent and verifiable voting for mayoral campaigns and referendums. The contract implements a weighted stakeholder voting system where registered participants can vote according to their assigned voting power.

The contract supports two primary voting mechanisms:
1. **Mayoral Campaigns** - Multi-candidate elections where stakeholders vote for their preferred candidate
2. **Referendums** - Binary yes/no votes on specific proposals or issues

## Features

- **Weighted Voting System**: Stakeholders are assigned voting weights that determine their influence in elections
- **Campaign Management**: Create, activate, and close mayoral campaigns with multiple candidates
- **Referendum Support**: Create and manage yes/no referendums with detailed descriptions
- **Block-based Timing**: Voting periods are defined by Stacks block heights for precise timing
- **Vote Tracking**: All votes are recorded on-chain with timestamp and weight information
- **Dual Result Metrics**: Referendums report results by both vote count and weighted totals
- **Status Management**: Campaigns and referendums progress through pending, active, and closed states
- **Stakeholder Administration**: Register, deactivate, and reactivate stakeholders with customizable weights
- **Transparent Results**: All voting data is publicly queryable through read-only functions

## Technical Specifications

| Attribute | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Clarity Version | 3 |
| Contract Version | 1.0.0 |
| Epoch | Latest |

### Data Structures

**Stakeholders**
- `weight`: Voting power (uint)
- `registered-at`: Block height of registration
- `is-active`: Active status flag

**Campaigns**
- `title`: Campaign name (max 100 ASCII characters)
- `creator`: Contract owner principal
- `start-block`: Voting start block height
- `end-block`: Voting end block height
- `status`: Current status (0=pending, 1=active, 2=closed)
- `total-votes`: Sum of all weighted votes
- `candidate-count`: Number of registered candidates

**Referendums**
- `title`: Referendum name (max 100 ASCII characters)
- `description`: Detailed description (max 500 ASCII characters)
- `creator`: Contract owner principal
- `start-block`: Voting start block height
- `end-block`: Voting end block height
- `status`: Current status
- `yes-votes`/`no-votes`: Vote counts
- `total-weight-yes`/`total-weight-no`: Weighted vote totals

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MayorVote
```

2. Navigate to the contract directory:
```bash
cd MayorVote_contract
```

3. Install dependencies and verify the setup:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Stakeholder Registration

Register a stakeholder with a voting weight:

```clarity
(contract-call? .MayorVote register-stakeholder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u10)
```

### Creating a Campaign

Create a new mayoral campaign:

```clarity
(contract-call? .MayorVote create-campaign "2024 Mayor Election" u100000 u150000)
```

### Adding Candidates

Add candidates to a campaign:

```clarity
(contract-call? .MayorVote add-candidate u0 "Alice Johnson" 'ST1J4G6RR643BCG8G8SR6M2D9Z9KXT2NJDRK3FBTK)
(contract-call? .MayorVote add-candidate u0 "Bob Smith" 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Activating a Campaign

Activate the campaign for voting:

```clarity
(contract-call? .MayorVote activate-campaign u0)
```

### Voting in a Campaign

Cast a vote for a candidate (as a registered stakeholder):

```clarity
(contract-call? .MayorVote vote-campaign u0 u0)  ;; Vote for candidate 0 in campaign 0
```

### Creating a Referendum

Create a new referendum:

```clarity
(contract-call? .MayorVote create-referendum
    "Infrastructure Bond Measure"
    "Proposal to issue $50M in bonds for road and bridge improvements across the district"
    u100000
    u200000)
```

### Voting in a Referendum

Cast a yes or no vote:

```clarity
(contract-call? .MayorVote vote-referendum u0 true)   ;; Vote yes
(contract-call? .MayorVote vote-referendum u0 false)  ;; Vote no
```

### Querying Results

Get referendum results:

```clarity
(contract-call? .MayorVote get-referendum-result u0)
```

Get campaign voting status:

```clarity
(contract-call? .MayorVote get-campaign-voting-status u0)
```

## Contract Functions

### Administrative Functions (Owner Only)

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-stakeholder` | `account: principal, weight: uint` | Register a new stakeholder with voting weight |
| `update-stakeholder-weight` | `account: principal, new-weight: uint` | Update an existing stakeholder's voting weight |
| `deactivate-stakeholder` | `account: principal` | Deactivate a stakeholder (prevents voting) |
| `reactivate-stakeholder` | `account: principal` | Reactivate a previously deactivated stakeholder |
| `create-campaign` | `title: string-ascii, start-block: uint, end-block: uint` | Create a new mayoral campaign |
| `add-candidate` | `campaign-id: uint, name: string-ascii, candidate-address: principal` | Add a candidate to a pending campaign |
| `activate-campaign` | `campaign-id: uint` | Activate a campaign for voting |
| `close-campaign` | `campaign-id: uint` | Close a campaign |
| `create-referendum` | `title: string-ascii, description: string-ascii, start-block: uint, end-block: uint` | Create a new referendum |
| `close-referendum` | `referendum-id: uint` | Close a referendum |

### Voting Functions (Registered Stakeholders)

| Function | Parameters | Description |
|----------|------------|-------------|
| `vote-campaign` | `campaign-id: uint, candidate-id: uint` | Cast a weighted vote for a candidate |
| `vote-referendum` | `referendum-id: uint, vote-yes: bool` | Cast a weighted yes/no vote |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-stakeholder` | `account: principal` | Stakeholder details or none |
| `get-campaign` | `campaign-id: uint` | Campaign details or none |
| `get-candidate` | `campaign-id: uint, candidate-id: uint` | Candidate details or none |
| `get-campaign-vote` | `campaign-id: uint, voter: principal` | Vote record or none |
| `get-referendum` | `referendum-id: uint` | Referendum details or none |
| `get-referendum-vote` | `referendum-id: uint, voter: principal` | Vote record or none |
| `get-campaign-count` | - | Total number of campaigns |
| `get-referendum-count` | - | Total number of referendums |
| `is-contract-owner` | `account: principal` | Boolean ownership check |
| `get-contract-owner` | - | Owner principal address |
| `get-campaign-voting-status` | `campaign-id: uint` | Status string: "pending", "active", or "closed" |
| `get-referendum-voting-status` | `referendum-id: uint` | Status string: "pending", "active", or "closed" |
| `get-campaign-leader` | `campaign-id: uint, candidate-id: uint` | Weighted vote count for candidate |
| `get-referendum-result` | `referendum-id: uint` | Detailed result with counts and weights |

## Deployment Guide

### Local Development (Devnet)

1. Start the local Devnet:
```bash
cd MayorVote_contract
clarinet devnet start
```

2. Deploy the contract:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Generate a deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Generate a mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully before proceeding

4. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Verification

After deployment, verify the contract:

```bash
# Check contract is deployed
stx get_account <contract-address>

# Verify owner
stx call_read_only_contract <contract-address> MayorVote get-contract-owner
```

## Security Notes

### Access Control
- Only the contract owner (deployer) can perform administrative functions
- The owner is immutably set at deployment time (`CONTRACT-OWNER tx-sender`)
- Stakeholders must be explicitly registered before they can vote

### Voting Integrity
- Each stakeholder can only vote once per campaign or referendum
- Votes cannot be changed or withdrawn after casting
- Voting is only permitted during the active voting period (between start and end blocks)
- Campaigns must be activated before voting can begin

### Timing Constraints
- Start block must be greater than or equal to the current block height
- End block must be greater than start block
- Block-based timing ensures deterministic voting periods

### Weight Validation
- Stakeholder weights must be greater than zero
- Weights can only be modified by the contract owner

### Recommendations
1. **Test Thoroughly**: Deploy to testnet and conduct comprehensive testing before mainnet deployment
2. **Audit**: Consider a professional security audit for production use
3. **Monitor**: Actively monitor contract events and voting activity
4. **Backup**: Maintain secure backups of deployment keys and configurations
5. **Documentation**: Keep records of all registered stakeholders and their assigned weights

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR-NOT-AUTHORIZED` | Caller is not authorized for this operation |
| u101 | `ERR-ALREADY-REGISTERED` | Stakeholder is already registered |
| u102 | `ERR-NOT-REGISTERED` | Stakeholder is not registered or inactive |
| u103 | `ERR-CAMPAIGN-NOT-FOUND` | Campaign does not exist |
| u104 | `ERR-REFERENDUM-NOT-FOUND` | Referendum does not exist |
| u105 | `ERR-ALREADY-VOTED` | Voter has already voted in this election |
| u106 | `ERR-VOTING-CLOSED` | Voting period has ended or not yet active |
| u107 | `ERR-VOTING-NOT-STARTED` | Voting period has not yet begun |
| u108 | `ERR-INVALID-CANDIDATE` | Candidate ID is invalid |
| u109 | `ERR-CAMPAIGN-EXISTS` | Campaign already exists |
| u110 | `ERR-REFERENDUM-EXISTS` | Referendum already exists |
| u111 | `ERR-INVALID-WEIGHT` | Invalid voting weight (must be > 0) |
| u112 | `ERR-INVALID-TIMEFRAME` | Invalid start/end block configuration |

## License

This project is provided as-is. Please review and comply with applicable licensing requirements for your jurisdiction.
