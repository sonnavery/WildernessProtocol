# WildernessProtocol

A decentralized governance platform for sanctuary zone designation voting and natural area preservation decisions through stakeholder participation and expert oracle validation on the Stacks blockchain.

## Overview

WildernessProtocol enables transparent, democratic decision-making for wilderness preservation through a smart contract-based voting system. Stakeholders can propose sanctuary zones, expert oracles validate proposals, and registered stakeholders vote on implementation using stake-weighted voting.

## Features

- **Sanctuary Zone Proposals**: Create detailed proposals for natural area preservation including location, size, and description
- **Stakeholder Registration**: Register as a stakeholder with STX token stake to participate in governance
- **Oracle Validation System**: Expert validators review and validate proposals before voting
- **Stake-Weighted Voting**: Democratic voting with weight proportional to stakeholder commitment
- **Transparent Governance**: On-chain tracking of all proposals, votes, and validations
- **Multi-Stage Workflow**: Proposals progress through pending, voting, approved/rejected, and implemented stages
- **Quorum Requirements**: Built-in thresholds ensure meaningful participation (50% quorum, 66% approval)

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest
- **Minimum Stake**: 1 STX (1,000,000 microSTX)
- **Quorum Requirement**: 50%
- **Approval Threshold**: 66%

### Contract Architecture

The contract implements five core data structures:

1. **Proposals**: Sanctuary zone proposals with voting metadata
2. **Stakeholders**: Registered participants with stake amounts
3. **Votes**: Individual vote records with weights
4. **Oracles**: Expert validators with expertise credentials
5. **Validations**: Oracle validation records with comments

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/command-line-interface) (optional)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd WildernessProtocol
```

2. Navigate to the contract directory:
```bash
cd WildernessProtocol_contract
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

### 1. Register as a Stakeholder

Before participating in governance, register with a minimum stake of 1 STX:

```clarity
(contract-call? .WildernessProtocol register-stakeholder u1000000)
```

### 2. Register as an Oracle

Experts can register as oracles to validate proposals:

```clarity
(contract-call? .WildernessProtocol register-oracle "Wildlife Conservation Expert")
```

### 3. Create a Sanctuary Zone Proposal

Registered stakeholders can propose new sanctuary zones:

```clarity
(contract-call? .WildernessProtocol create-proposal
  "Redwood Forest Sanctuary"
  "Protected old-growth redwood forest ecosystem with endangered species habitat"
  "37.8651,-122.4794"
  u5000  ;; 5000 hectares
  u1440  ;; voting duration in blocks (~10 days)
)
```

### 4. Validate a Proposal (Oracle)

Oracles review and validate proposals:

```clarity
(contract-call? .WildernessProtocol validate-proposal
  u0  ;; proposal-id
  true  ;; approved
  "Proposal meets ecological criteria and conservation standards"
)
```

### 5. Start Voting

After oracle validation, proposer or contract owner starts voting:

```clarity
(contract-call? .WildernessProtocol start-voting
  u0  ;; proposal-id
  u1440  ;; voting duration in blocks
)
```

### 6. Cast a Vote

Registered stakeholders vote on active proposals:

```clarity
(contract-call? .WildernessProtocol cast-vote
  u0  ;; proposal-id
  true  ;; vote-for (true = support, false = oppose)
)
```

### 7. Finalize Proposal

After voting period ends, finalize to determine outcome:

```clarity
(contract-call? .WildernessProtocol finalize-proposal u0)
```

### 8. Mark as Implemented

Contract owner marks approved proposals as implemented:

```clarity
(contract-call? .WildernessProtocol mark-implemented u0)
```

## Contract Functions Documentation

### Read-Only Functions

#### `get-proposal`
```clarity
(get-proposal (proposal-id uint))
```
Returns proposal details for the given ID.

#### `get-stakeholder`
```clarity
(get-stakeholder (stakeholder principal))
```
Returns stakeholder registration information.

#### `get-vote`
```clarity
(get-vote (proposal-id uint) (voter principal))
```
Returns vote record for a specific voter on a proposal.

#### `get-oracle`
```clarity
(get-oracle (oracle principal))
```
Returns oracle registration and statistics.

#### `get-validation`
```clarity
(get-validation (proposal-id uint) (oracle principal))
```
Returns oracle validation details for a proposal.

#### `get-proposal-nonce`
```clarity
(get-proposal-nonce)
```
Returns the current proposal counter.

#### `is-voting-open`
```clarity
(is-voting-open (proposal-id uint) (current-height uint))
```
Checks if voting is currently active for a proposal.

#### `get-vote-results`
```clarity
(get-vote-results (proposal-id uint))
```
Returns vote tallies and participation rate for a proposal.

### Public Functions

#### `register-stakeholder`
```clarity
(register-stakeholder (stake-amount uint))
```
Registers caller as stakeholder with specified stake amount (minimum 1 STX).

#### `register-oracle`
```clarity
(register-oracle (expertise (string-ascii 100)))
```
Registers caller as oracle with expertise description.

#### `create-proposal`
```clarity
(create-proposal
  (zone-name (string-ascii 100))
  (zone-description (string-utf8 500))
  (location-coordinates (string-ascii 100))
  (area-size uint)
  (voting-duration uint))
```
Creates new sanctuary zone proposal. Requires stakeholder registration.

#### `validate-proposal`
```clarity
(validate-proposal
  (proposal-id uint)
  (approved bool)
  (comments (string-utf8 500)))
```
Oracle validates a pending proposal. Required before voting can begin.

#### `start-voting`
```clarity
(start-voting (proposal-id uint) (voting-duration uint))
```
Starts voting period for validated proposal. Only proposer or contract owner.

#### `cast-vote`
```clarity
(cast-vote (proposal-id uint) (vote-for bool))
```
Casts stake-weighted vote on active proposal. One vote per stakeholder.

#### `finalize-proposal`
```clarity
(finalize-proposal (proposal-id uint))
```
Finalizes voting and determines outcome based on approval threshold.

#### `mark-implemented`
```clarity
(mark-implemented (proposal-id uint))
```
Marks approved proposal as implemented. Contract owner only.

#### `deactivate-stakeholder`
```clarity
(deactivate-stakeholder (stakeholder principal))
```
Deactivates stakeholder registration. Contract owner only.

#### `deactivate-oracle`
```clarity
(deactivate-oracle (oracle principal))
```
Deactivates oracle registration. Contract owner only.

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract in console:
```clarity
::deploy_contract WildernessProtocol
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and configure mainnet settings in `settings/Mainnet.toml`

2. Thoroughly test on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify deployment:
```bash
clarinet deployments check --mainnet
```

## Proposal Lifecycle

1. **Creation**: Stakeholder creates proposal with zone details
2. **Validation**: Oracle reviews and validates proposal
3. **Voting**: Proposer/owner starts voting period
4. **Participation**: Stakeholders cast weighted votes
5. **Finalization**: Voting closes, outcome determined by threshold
6. **Implementation**: Approved proposals marked as implemented

## Security Notes

### Access Control

- **Contract Owner**: Can start voting, finalize proposals, mark implementations, deactivate participants
- **Stakeholders**: Must be registered and active to propose and vote
- **Oracles**: Must be registered and active to validate proposals
- **Proposers**: Can start voting on their own proposals

### Validation Requirements

- Minimum stake of 1 STX required for stakeholder registration
- Proposals must be oracle-validated before voting begins
- Only one vote per stakeholder per proposal
- Voting only allowed during active voting period
- 66% approval threshold ensures strong consensus
- Stakeholders cannot vote after deactivation

### Error Codes

- `u100`: Owner-only operation
- `u101`: Resource not found
- `u102`: Unauthorized action
- `u103`: Resource already exists
- `u104`: Invalid status for operation
- `u105`: Voting period closed
- `u106`: Voting still open
- `u107`: Already voted
- `u108`: Not registered as oracle
- `u109`: Insufficient stake amount

### Best Practices

1. **Proposal Creation**: Provide detailed, accurate location and size information
2. **Oracle Validation**: Ensure thorough review before approval
3. **Voting Period**: Set appropriate duration for stakeholder participation
4. **Stake Management**: Maintain minimum stake to preserve voting rights
5. **Testing**: Thoroughly test on devnet/testnet before mainnet deployment

### Known Limitations

- Stake locking mechanism not implemented (noted in contract comments)
- Single oracle validation per proposal (no multi-oracle consensus)
- No stake delegation or proxy voting
- Voting weight calculation is linear (no quadratic or other mechanisms)
- No proposal amendment process after creation

## Development Roadmap

Potential future enhancements:

- Implement actual STX token locking for stakes
- Multi-oracle consensus validation
- Proposal amendment capabilities
- Delegated voting mechanism
- Off-chain data integration (maps, environmental data)
- Emergency pause functionality
- Proposal categorization and filtering

## License

This project's license is not specified. Please contact the project maintainers for licensing information.

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Test changes thoroughly on devnet
4. Submit pull request with detailed description

## Support

For issues, questions, or contributions, please open an issue on the project repository.

---

Built with Clarity on Stacks blockchain for transparent wilderness governance.
