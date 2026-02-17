# CivicChain

Decentralized governance protocol for municipal voting and local referendum execution on the Stacks blockchain.

## Overview

CivicChain is a transparent and secure smart contract platform that enables municipalities to conduct on-chain voting, create referendums, and execute proposals through decentralized governance. Built with Clarity on the Stacks blockchain, it ensures tamper-proof voting records and transparent decision-making processes for local governments.

## Features

- **Proposal Creation**: Authorized voters can create proposals with titles and descriptions
- **Secure Voting System**: One vote per authorized voter per proposal with immutable record-keeping
- **Time-Bounded Voting**: Automatic voting periods (approximately 1 week) with clear start and end blocks
- **Role-Based Access Control**:
  - Contract owner with ultimate authority
  - Municipality admins who can manage voters
  - Authorized voters who can participate in governance
- **Transparent Vote Counting**: Real-time tracking of yes/no votes for each proposal
- **Automated Execution**: Proposals that pass can be executed on-chain
- **Admin Controls**:
  - Add/remove admins
  - Authorize/revoke voters
  - Set minimum vote thresholds
  - Cancel proposals when necessary
- **Comprehensive Read Functions**: Query proposal status, vote details, and eligibility

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Epoch**: Latest
- **Voting Period**: 1,008 blocks (approximately 1 week at 10 minutes per block)
- **Default Minimum Votes**: 10 (configurable by admins)

### Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `voting-period` | 1008 blocks | Duration of voting period |
| `err-owner-only` | u100 | Only contract owner can execute |
| `err-not-found` | u101 | Proposal not found |
| `err-already-voted` | u102 | Voter has already voted |
| `err-voting-closed` | u103 | Voting period has ended |
| `err-voting-active` | u104 | Voting is still active |
| `err-unauthorized` | u105 | Caller not authorized |
| `err-invalid-params` | u106 | Invalid parameters provided |
| `err-not-enough-votes` | u107 | Insufficient votes for execution |

### Data Structures

**Proposal**
```clarity
{
    title: (string-ascii 100),
    description: (string-utf8 500),
    proposer: principal,
    start-block: uint,
    end-block: uint,
    yes-votes: uint,
    no-votes: uint,
    executed: bool,
    cancelled: bool
}
```

**Vote Record**
```clarity
{
    vote: bool,
    block-height: uint
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js (for testing and deployment scripts)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CivicChain
```

2. Navigate to the contract directory:
```bash
cd CivicChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating a Proposal

```clarity
(contract-call? .CivicChain create-proposal
    "Proposal Title"
    u"Detailed description of the proposal")
```

### Casting a Vote

```clarity
;; Vote YES on proposal #0
(contract-call? .CivicChain cast-vote u0 true)

;; Vote NO on proposal #0
(contract-call? .CivicChain cast-vote u0 false)
```

### Executing a Passed Proposal

```clarity
(contract-call? .CivicChain execute-proposal u0)
```

### Authorizing a Voter (Admin only)

```clarity
(contract-call? .CivicChain authorize-voter 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Checking Proposal Status

```clarity
(contract-call? .CivicChain get-proposal-status u0)
```

## Contract Functions Documentation

### Public Functions

#### Admin Functions

**`add-admin`**
- **Parameters**: `new-admin: principal`
- **Authorization**: Existing admin required
- **Description**: Grants admin privileges to a new address

**`remove-admin`**
- **Parameters**: `admin: principal`
- **Authorization**: Contract owner only
- **Description**: Revokes admin privileges from an address

**`authorize-voter`**
- **Parameters**: `voter: principal`
- **Authorization**: Admin required
- **Description**: Grants voting rights to a citizen

**`revoke-voter`**
- **Parameters**: `voter: principal`
- **Authorization**: Admin required
- **Description**: Removes voting rights from a citizen

**`set-min-votes`**
- **Parameters**: `new-min: uint`
- **Authorization**: Admin required
- **Description**: Sets the minimum number of votes required for proposal execution

**`cancel-proposal`**
- **Parameters**: `proposal-id: uint`
- **Authorization**: Admin required
- **Description**: Cancels an active proposal (cannot be executed or voted on)

#### Voter Functions

**`create-proposal`**
- **Parameters**:
  - `title: (string-ascii 100)` - Proposal title
  - `description: (string-utf8 500)` - Detailed description
- **Authorization**: Authorized voter required
- **Returns**: `proposal-id` on success
- **Description**: Creates a new referendum proposal with automatic voting period

**`cast-vote`**
- **Parameters**:
  - `proposal-id: uint` - ID of the proposal
  - `vote-yes: bool` - true for yes, false for no
- **Authorization**: Authorized voter required
- **Restrictions**: One vote per voter per proposal, must be within voting period
- **Description**: Records a vote on an active proposal

**`execute-proposal`**
- **Parameters**: `proposal-id: uint`
- **Authorization**: Anyone can execute after voting ends
- **Requirements**:
  - Voting period must be ended
  - Must meet minimum vote threshold
  - Yes votes must exceed no votes
  - Not already executed or cancelled
- **Description**: Marks a passed proposal as executed

### Read-Only Functions

**`is-admin`**
- **Parameters**: `address: principal`
- **Returns**: `bool`
- **Description**: Checks if an address has admin privileges

**`is-authorized-voter`**
- **Parameters**: `address: principal`
- **Returns**: `bool`
- **Description**: Checks if an address is authorized to vote

**`get-proposal`**
- **Parameters**: `proposal-id: uint`
- **Returns**: `(optional proposal)`
- **Description**: Retrieves complete proposal details

**`get-vote`**
- **Parameters**:
  - `proposal-id: uint`
  - `voter: principal`
- **Returns**: `(optional vote-record)`
- **Description**: Retrieves vote details for a specific voter on a proposal

**`has-voted`**
- **Parameters**:
  - `proposal-id: uint`
  - `voter: principal`
- **Returns**: `bool`
- **Description**: Checks if a voter has voted on a proposal

**`get-proposal-count`**
- **Returns**: `(response uint)`
- **Description**: Returns total number of proposals created

**`get-min-votes-required`**
- **Returns**: `(response uint)`
- **Description**: Returns current minimum vote threshold

**`has-proposal-passed`**
- **Parameters**: `proposal-id: uint`
- **Returns**: `(response bool)`
- **Description**: Determines if a proposal has passed all requirements for execution

**`get-proposal-status`**
- **Parameters**: `proposal-id: uint`
- **Returns**: Status object with voting state details
- **Description**: Provides comprehensive status information including:
  - `active`: Whether voting is currently open
  - `ended`: Whether voting period has concluded
  - `executed`: Whether proposal has been executed
  - `cancelled`: Whether proposal was cancelled
  - `yes-votes`: Count of yes votes
  - `no-votes`: Count of no votes

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Review the deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify contract deployment on Stacks Explorer

### Post-Deployment Steps

1. **Initialize Admins**: Add municipality administrators
```clarity
(contract-call? .CivicChain add-admin '<municipality-admin-address>)
```

2. **Authorize Voters**: Add eligible voters to the system
```clarity
(contract-call? .CivicChain authorize-voter '<voter-address>)
```

3. **Configure Parameters**: Set minimum vote requirements
```clarity
(contract-call? .CivicChain set-min-votes u<desired-minimum>)
```

## Security Considerations

### Access Control

- **Contract Owner**: Has ultimate authority to remove admins. This role should be secured with a multisig wallet or DAO.
- **Admins**: Can manage voters and cancel proposals. Limit admin privileges to trusted municipality officials.
- **Authorized Voters**: Only authorized principals can create proposals and vote. Implement a robust verification process before authorization.

### Vote Integrity

- **One Vote Per Person**: The contract enforces that each voter can only vote once per proposal.
- **Immutable Records**: Once cast, votes cannot be changed or deleted.
- **Time-Bounded**: Voting periods are strictly enforced through block height verification.

### Potential Risks

1. **Centralization Risk**: Contract owner has significant power. Consider transferring ownership to a multisig or DAO.
2. **Voter Registration**: The authorization process is off-chain. Ensure proper identity verification before authorizing voters.
3. **Proposal Execution**: Currently marks proposals as executed without automatic on-chain actions. Municipalities must implement execution logic separately.
4. **No Vote Weight**: All authorized voters have equal voting power (one person, one vote).

### Best Practices

- Regularly audit the list of authorized voters and admins
- Use multisig wallets for contract owner and admin roles
- Implement off-chain identity verification before voter authorization
- Monitor proposal creation and voting activity for anomalies
- Set appropriate minimum vote thresholds based on registered voter count
- Document all proposal executions for transparency
- Consider implementing time-locks for sensitive admin actions

## Governance Model

### Proposal Lifecycle

1. **Creation**: Authorized voter creates proposal with title and description
2. **Voting Period**: 1,008 blocks (~1 week) for voters to cast their votes
3. **Vote Counting**: Votes are tallied automatically in real-time
4. **Execution Check**: After voting ends, anyone can call execute if:
   - Total votes meet minimum threshold
   - Yes votes exceed no votes
   - Proposal not cancelled
5. **Execution**: Proposal marked as executed on-chain

### Voting Requirements

For a proposal to pass:
- Total votes (yes + no) >= minimum required votes
- Yes votes > no votes (simple majority)
- Voting period must be complete
- Proposal must not be cancelled

## Development

### Project Structure

```
CivicChain_contract/
├── contracts/
│   └── CivicChain.clar       # Main contract
├── settings/
│   ├── Devnet.toml           # Local development config
│   ├── Testnet.toml          # Testnet deployment config
│   └── Mainnet.toml          # Mainnet deployment config
├── Clarinet.toml             # Project configuration
├── package.json              # Node.js dependencies
└── tsconfig.json             # TypeScript configuration
```

### Testing

Create test files in the `tests/` directory:

```bash
mkdir tests
# Add your test files
clarinet test
```

### Local Development

Run a local Clarinet console:
```bash
clarinet console
```

This provides an interactive REPL for testing contract functions.

## License

Review the project license before deployment and usage.

## Contributing

For municipalities interested in implementing CivicChain or contributing improvements:

1. Review the contract code for security considerations
2. Test thoroughly on devnet and testnet before mainnet deployment
3. Document your use case and any modifications
4. Consider contributing enhancements back to the project

## Support

For technical support and questions:
- Review the Clarity documentation: https://docs.stacks.co/clarity
- Stacks Discord community
- Open an issue in the project repository

## Disclaimer

This smart contract is provided as-is. Municipalities and organizations should conduct thorough security audits and legal review before deploying to mainnet. The contract handles governance processes but does not provide legal authority or replace official municipal procedures. Always consult legal counsel regarding the integration of blockchain voting with existing governance frameworks.
