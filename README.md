# CryptoVote

CryptoVote is a token-weighted governance platform for DeFi protocols and blockchain networks built on the Stacks blockchain using Clarity smart contracts. The platform enables token holders to create and vote on governance proposals with voting power proportional to their token holdings.

## Features

- **Token-Weighted Voting**: Voting power is proportional to governance token holdings
- **Proposal Creation**: Token holders can create governance proposals with customizable parameters
- **Secure Voting System**: One vote per address with immutable vote recording
- **Proposal Execution**: Automatic execution framework for passed proposals
- **Token Management**: Built-in governance token with transfer and minting capabilities
- **Configurable Parameters**: Adjustable voting periods and proposal thresholds
- **Comprehensive Query Interface**: Read-only functions for proposal and voting data

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.0
- **Token Standard**: SIP-010 compatible fungible token
- **Default Total Supply**: 1,000,000 governance tokens
- **Default Voting Period**: 1,440 blocks (~10 days)
- **Default Proposal Threshold**: 10,000 tokens minimum

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://github.com/blockstack/stacks-blockchain)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CryptoVote
```

2. Install dependencies:
```bash
cd CryptoVote_contract
npm install
```

3. Verify the contract compiles:
```bash
clarinet check
```

## Usage Examples

### Deploying the Contract

```clarity
;; Deploy and initialize with initial token holders
(contract-call? .CryptoVote initialize
  (list
    { holder: 'SP1ABCD..., amount: u100000 }
    { holder: 'SP2EFGH..., amount: u50000 }
  )
)
```

### Creating a Proposal

```clarity
;; Create a new governance proposal
(contract-call? .CryptoVote create-proposal
  "Increase staking rewards"
  "Proposal to increase staking rewards from 5% to 7% annually to incentivize more participation"
  (some "reward-increase-7-percent")
)
```

### Voting on a Proposal

```clarity
;; Vote on proposal ID 1 (true = yes, false = no)
(contract-call? .CryptoVote vote u1 true)
```

### Executing a Proposal

```clarity
;; Execute a passed proposal after voting period ends
(contract-call? .CryptoVote execute-proposal u1)
```

### Transferring Tokens

```clarity
;; Transfer 1000 governance tokens to another address
(contract-call? .CryptoVote transfer u1000 'SP3RECEIVER...)
```

## Contract Functions Documentation

### Public Functions

#### `initialize`
Initializes the contract with initial token distribution (owner only).
- **Parameters**: `initial-holders` - List of up to 50 holder/amount pairs
- **Returns**: `(response bool uint)`

#### `create-proposal`
Creates a new governance proposal.
- **Parameters**:
  - `title` - Proposal title (max 100 characters)
  - `description` - Detailed description (max 500 characters)
  - `proposal-data` - Optional execution data (max 200 characters)
- **Returns**: `(response uint uint)` - Proposal ID on success
- **Requirements**: Minimum token threshold

#### `vote`
Cast a vote on an active proposal.
- **Parameters**:
  - `proposal-id` - ID of the proposal to vote on
  - `vote-choice` - true for yes, false for no
- **Returns**: `(response bool uint)`
- **Requirements**: Token balance > 0, voting period active, no previous vote

#### `execute-proposal`
Execute a passed proposal after voting period ends.
- **Parameters**: `proposal-id` - ID of the proposal to execute
- **Returns**: `(response bool uint)`
- **Requirements**: Voting ended, proposal passed, not already executed

#### `transfer`
Transfer governance tokens between addresses.
- **Parameters**:
  - `amount` - Number of tokens to transfer
  - `recipient` - Recipient address
- **Returns**: `(response bool uint)`

#### `mint-tokens` (Owner Only)
Mint new governance tokens.
- **Parameters**:
  - `amount` - Number of tokens to mint
  - `recipient` - Address to receive tokens
- **Returns**: `(response bool uint)`

#### `update-voting-period` (Owner Only)
Update the voting period for new proposals.
- **Parameters**: `new-period` - New voting period in blocks
- **Returns**: `(response bool uint)`

#### `update-min-proposal-threshold` (Owner Only)
Update minimum tokens required to create proposals.
- **Parameters**: `new-threshold` - New minimum token requirement
- **Returns**: `(response bool uint)`

### Read-Only Functions

#### `get-proposal`
Retrieve complete proposal information.
- **Parameters**: `proposal-id`
- **Returns**: `(optional proposal-data)`

#### `get-user-vote`
Get user's vote details for a specific proposal.
- **Parameters**: `proposal-id`, `voter`
- **Returns**: `(optional vote-data)`

#### `get-balance`
Get token balance for an address.
- **Parameters**: `holder`
- **Returns**: `uint`

#### `get-proposal-count`
Get total number of proposals created.
- **Returns**: `uint`

#### `get-voting-period`
Get current voting period in blocks.
- **Returns**: `uint`

#### `get-min-proposal-threshold`
Get minimum tokens required for proposal creation.
- **Returns**: `uint`

#### `get-total-supply`
Get total governance token supply.
- **Returns**: `uint`

#### `has-proposal-passed`
Check if a proposal has passed.
- **Parameters**: `proposal-id`
- **Returns**: `bool`

#### `get-voting-results`
Get comprehensive voting results for a proposal.
- **Parameters**: `proposal-id`
- **Returns**: `(optional voting-results)`

## Deployment Guide

### Devnet Deployment

1. Start local devnet:
```bash
clarinet integrate
```

2. Deploy contract:
```bash
clarinet deployments apply --devnet
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

## Security Notes

### Access Controls
- Contract owner has privileged access to minting and parameter updates
- Proposal creation requires minimum token threshold to prevent spam
- One vote per address per proposal to prevent double voting

### Voting Security
- Votes are immutable once cast
- Voting power is determined by token balance at vote time
- Proposals can only be executed after voting period ends

### Token Security
- Uses Stacks native fungible token standard (SIP-010)
- Token transfers are atomic and secure
- Balance tracking is maintained in contract state

### Known Considerations
- Voting power is snapshot at vote time, not proposal creation
- No delegation mechanism implemented
- Proposal execution is permissionless after passing
- No proposal cancellation mechanism

## Error Codes

- `u100` - Owner only operation
- `u101` - Proposal not found
- `u102` - Already voted on proposal
- `u103` - Proposal voting period ended
- `u104` - Proposal voting period not ended
- `u105` - Insufficient tokens
- `u106` - Invalid proposal (failed vote)
- `u107` - Proposal already executed

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests: `clarinet test`
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Support

For questions and support, please open an issue in the repository.