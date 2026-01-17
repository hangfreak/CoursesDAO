# CoursesDAO

Educational voting platform for course content selection and academic standards governance enabling student-faculty collaboration and curriculum evolution voting on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

CoursesDAO is a decentralized autonomous organization (DAO) smart contract built in Clarity for the Stacks blockchain. It provides a transparent and democratic governance system for educational institutions, enabling students and faculty to collaboratively decide on course content, academic standards, and curriculum changes through on-chain voting.

The platform implements a stake-based membership model with role-based permissions, weighted voting mechanisms, and automated proposal execution to ensure fair and secure academic governance.

## Features

### Membership Management
- **Stake-based registration**: Members must stake a minimum of 1 STX to participate
- **Role-based system**: Three roles with increasing privileges (Student, Faculty, Admin)
- **Automatic stake refund**: Members can leave and withdraw their stake at any time
- **Activity tracking**: Track proposals created and votes cast per member

### Proposal System
- **Three proposal types**:
  - Course Content Proposals (type 1)
  - Academic Standard Proposals (type 2)
  - Curriculum Change Proposals (type 3)
- **Time-bound voting**: 7-day voting period (~1008 blocks)
- **Automatic course creation**: Approved curriculum changes automatically add courses to the catalog

### Weighted Voting
- **Role-based vote weights**:
  - Students: 1x voting weight
  - Faculty: 2x voting weight (4x on academic standards)
- **Double-vote prevention**: Each member can only vote once per proposal
- **Transparent tallying**: All votes and weights are recorded on-chain

### Access Control
- **Hierarchical permissions**: Only faculty/admin can create academic standard proposals
- **Admin-only promotions**: Role upgrades require admin or contract owner authorization
- **Owner-protected admin creation**: Only the contract owner can create new admins

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Minimum Stake | 1,000,000 microSTX (1 STX) |
| Voting Duration | 1008 blocks (~7 days) |
| Student Vote Weight | 1 |
| Faculty Vote Weight | 2 (4 for academic standards) |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_NOT_AUTHORIZED | Caller lacks required permissions |
| u101 | ERR_ALREADY_MEMBER | Address is already registered |
| u102 | ERR_NOT_MEMBER | Address is not a registered member |
| u103 | ERR_PROPOSAL_NOT_FOUND | Proposal ID does not exist |
| u104 | ERR_VOTING_CLOSED | Voting period has ended |
| u105 | ERR_ALREADY_VOTED | Member has already voted on this proposal |
| u106 | ERR_INVALID_PROPOSAL | Invalid proposal type or already executed |
| u107 | ERR_VOTING_ACTIVE | Voting is still in progress |
| u108 | ERR_INVALID_ROLE | Invalid role specified |
| u109 | ERR_INSUFFICIENT_STAKE | Stake amount below minimum requirement |

### Role Constants

| Role | Value | Description |
|------|-------|-------------|
| ROLE_STUDENT | u1 | Basic member with voting rights |
| ROLE_FACULTY | u2 | Enhanced voting weight, can create academic proposals |
| ROLE_ADMIN | u3 | Can promote members to faculty |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)
- [Stacks Wallet](https://www.hiro.so/wallet) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/CoursesDAO.git
cd CoursesDAO
```

2. Install dependencies:
```bash
cd CoursesDAO_contract
npm install
```

3. Run tests:
```bash
clarinet test
```

4. Start local development console:
```bash
clarinet console
```

## Usage Examples

### Registering as a Member

```clarity
;; Register with 1 STX stake (minimum)
(contract-call? .CoursesDAO register-member u1000000)

;; Register with 5 STX stake
(contract-call? .CoursesDAO register-member u5000000)
```

### Creating Proposals

```clarity
;; Create a course content proposal
(contract-call? .CoursesDAO create-proposal
    "Introduction to Blockchain"
    "A comprehensive course covering blockchain fundamentals, consensus mechanisms, and smart contract development."
    u1)

;; Create a curriculum change proposal (adds to course catalog if passed)
(contract-call? .CoursesDAO create-proposal
    "Advanced Smart Contract Security"
    "Deep dive into smart contract vulnerabilities, auditing techniques, and security best practices."
    u3)

;; Create an academic standard proposal (faculty/admin only)
(contract-call? .CoursesDAO create-proposal
    "New Grading Rubric for Technical Courses"
    "Implement standardized grading criteria focusing on practical implementation skills."
    u2)
```

### Voting on Proposals

```clarity
;; Vote in favor of proposal #1
(contract-call? .CoursesDAO vote u1 true)

;; Vote against proposal #2
(contract-call? .CoursesDAO vote u2 false)
```

### Executing Proposals

```clarity
;; Execute proposal after voting period ends
(contract-call? .CoursesDAO execute-proposal u1)
```

### Querying Data

```clarity
;; Get member information
(contract-call? .CoursesDAO get-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get proposal details
(contract-call? .CoursesDAO get-proposal u1)

;; Check voting status
(contract-call? .CoursesDAO check-voting-active u1)

;; Get total counts
(contract-call? .CoursesDAO get-proposal-count)
(contract-call? .CoursesDAO get-member-count)
(contract-call? .CoursesDAO get-course-count)
```

### Administrative Functions

```clarity
;; Promote member to faculty (admin only)
(contract-call? .CoursesDAO promote-to-faculty 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Promote member to admin (contract owner only)
(contract-call? .CoursesDAO promote-to-admin 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions

### Public Functions

#### Membership Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-member` | `stake: uint` | Register as a student member with STX stake |
| `promote-to-faculty` | `member-principal: principal` | Promote a student to faculty (admin only) |
| `promote-to-admin` | `member-principal: principal` | Promote a member to admin (owner only) |
| `leave-membership` | none | Deactivate membership and withdraw stake |

#### Proposal Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | `title: string-ascii(100)`, `description: string-ascii(500)`, `proposal-type: uint` | Create a new proposal for voting |
| `vote` | `proposal-id: uint`, `vote-for: bool` | Cast a vote on an active proposal |
| `execute-proposal` | `proposal-id: uint` | Execute a proposal after voting ends |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-member` | `account: principal` | Member details or none |
| `get-proposal` | `proposal-id: uint` | Proposal details or none |
| `get-vote` | `proposal-id: uint`, `voter: principal` | Vote details or none |
| `get-course` | `course-id: uint` | Course details or none |
| `get-proposal-count` | none | Total number of proposals |
| `get-member-count` | none | Total active members |
| `get-course-count` | none | Total approved courses |
| `check-is-member` | `account: principal` | Boolean membership status |
| `check-voting-active` | `proposal-id: uint` | Boolean voting status |
| `get-contract-owner` | none | Contract owner principal |
| `get-min-stake` | none | Minimum stake amount |
| `get-voting-duration` | none | Voting duration in blocks |

## Deployment Guide

### Testnet Deployment

1. Configure your wallet in Clarinet.toml:
```toml
[project]
name = "CoursesDAO"

[contracts.CoursesDAO]
path = "contracts/CoursesDAO.clar"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

2. Review the deployment plan in `deployments/default.mainnet-plan.yaml`

3. Apply the deployment (requires funded wallet):
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

1. The deploying wallet becomes the `CONTRACT_OWNER`
2. Register initial admin members using `register-member` then `promote-to-admin`
3. Set up faculty members as needed using `promote-to-faculty`

## Security Notes

### Implemented Security Measures

1. **Stake Requirements**: Members must lock STX tokens to participate, preventing sybil attacks and ensuring commitment to the governance process.

2. **Role-Based Access Control**: Sensitive operations (admin promotion, academic standard proposals) are restricted to appropriate roles.

3. **Double-Vote Prevention**: The contract maintains a vote map that prevents members from voting multiple times on the same proposal.

4. **Time-Locked Execution**: Proposals cannot be executed until the voting period has concluded, ensuring all members have opportunity to vote.

5. **Immutable Execution**: Once a proposal is executed, it cannot be executed again, preventing replay attacks.

### Considerations

1. **Contract Owner Privileges**: The contract owner has permanent admin creation privileges. Ensure the deploying wallet is properly secured.

2. **Stake Lock**: Member stakes are held by the contract. While members can withdraw by leaving, stake is not accessible during active membership.

3. **Block-Based Timing**: Voting duration is measured in blocks (~10 minutes each). Actual calendar time may vary based on network conditions.

4. **No Proposal Cancellation**: Once created, proposals cannot be cancelled and will proceed to execution regardless of outcome.

5. **String Length Limits**: Proposal titles are limited to 100 ASCII characters, descriptions to 500 characters. Plan content accordingly.

### Audit Recommendations

Before mainnet deployment, consider:
- Professional smart contract audit
- Extensive testnet testing with diverse scenarios
- Community review of governance parameters
- Documentation of upgrade/migration procedures

## License

This project is open source. Please refer to the LICENSE file for details.

---

For questions, issues, or contributions, please open an issue in the repository.
