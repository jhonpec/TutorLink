# TutorLink Smart Contract

A decentralized education platform built on the Stacks blockchain that connects students with tutors through a trustless, transparent matching system.

## Overview

TutorLink enables students to request tutoring sessions by locking compensation in the smart contract. Tutors can submit proposals for open sessions, and students select their preferred tutor. Upon approval, the smart contract automatically handles payment distribution with a small network fee.

## Features

- **Decentralized Session Requests**: Students create tutoring requests with specified topics, learning goals, and compensation
- **Tutor Proposals**: Tutors submit credentials and teaching approaches for open sessions
- **Automated Payments**: Smart contract escrows funds and distributes payments upon session approval
- **Network Fee**: Configurable platform fee (default 5%, max 20%)
- **Session Cancellation**: Students can withdraw requests and receive full refunds
- **Transparent History**: All sessions and proposals are recorded on-chain

## Architecture

### Data Structures

#### Sessions
Each session contains:
- `student`: Principal address of the student
- `topic`: Subject matter (max 100 characters)
- `learning-goals`: Detailed learning objectives (max 500 characters)
- `compensation`: Amount in microSTX (μSTX)
- `session-status`: Current status (`"open"`, `"completed"`, `"cancelled"`)
- `selected-tutor`: Optional principal of chosen tutor
- `requested-at`: Block height when created

#### Proposals
Each proposal contains:
- `session-id`: Reference to the session
- `tutor`: Principal address of the tutor
- `credentials-hash`: SHA-256 hash of credentials (64 characters)
- `teaching-approach`: Description of teaching methodology (max 300 characters)
- `proposed-at`: Block height when submitted
- `session-status`: Proposal status (`"pending"`, `"accepted"`)

### Constants

```clarity
contract-coordinator: tx-sender (deployer address)
err-coordinator-only: u100
err-not-found: u101
err-already-exists: u102
err-unauthorized: u103
err-invalid-amount: u104
err-already-claimed: u105
err-insufficient-funds: u106
err-invalid-status: u107
```

## Public Functions

### `request-session`

Creates a new tutoring session request.

**Parameters:**
- `topic` (string-ascii 100): Subject to be taught
- `learning-goals` (string-utf8 500): Detailed learning objectives
- `compensation` (uint): Payment amount in microSTX

**Returns:** Session ID (uint)

**Validations:**
- Compensation must be greater than 0
- Funds are transferred from student to contract

**Example:**
```clarity
(contract-call? .tutorlink request-session 
  "Calculus I" 
  "Learn derivatives and integrals for engineering applications" 
  u1000000)
```

### `submit-proposal`

Tutors submit proposals for open sessions.

**Parameters:**
- `session-id` (uint): Target session ID
- `credentials-hash` (string-ascii 64): Hash of tutor credentials
- `teaching-approach` (string-utf8 300): Teaching methodology description

**Returns:** Proposal ID (uint)

**Validations:**
- Session must exist
- Session status must be "open"

**Example:**
```clarity
(contract-call? .tutorlink submit-proposal 
  u0 
  "a1b2c3d4..." 
  "Interactive problem-solving with real-world examples")
```

### `approve-proposal`

Student approves a proposal and completes the session.

**Parameters:**
- `session-id` (uint): Session to complete
- `proposal-id` (uint): Proposal to accept

**Returns:** Boolean success

**Validations:**
- Only the student can approve
- Session must be "open"
- Proposal must match the session

**Payment Distribution:**
- Tutor receives: compensation - network fee
- Network receives: network fee (default 5%)

**Example:**
```clarity
(contract-call? .tutorlink approve-proposal u0 u0)
```

### `withdraw-session`

Student cancels an open session and receives a refund.

**Parameters:**
- `session-id` (uint): Session to cancel

**Returns:** Boolean success

**Validations:**
- Only the student can withdraw
- Session must be "open"
- Full refund issued to student

**Example:**
```clarity
(contract-call? .tutorlink withdraw-session u0)
```

### `set-network-fee`

Updates the platform fee percentage (coordinator only).

**Parameters:**
- `new-fee` (uint): New fee percentage (0-20)

**Returns:** Boolean success

**Validations:**
- Only contract coordinator can call
- Fee cannot exceed 20%

**Example:**
```clarity
(contract-call? .tutorlink set-network-fee u10)
```

## Read-Only Functions

### `get-session`
Returns session details by ID.
```clarity
(contract-call? .tutorlink get-session u0)
```

### `get-proposal`
Returns proposal details by ID.
```clarity
(contract-call? .tutorlink get-proposal u0)
```

### `get-network-fee`
Returns current network fee percentage.
```clarity
(contract-call? .tutorlink get-network-fee)
```

### `get-session-count`
Returns total number of sessions created.
```clarity
(contract-call? .tutorlink get-session-count)
```

### `get-proposal-count`
Returns total number of proposals submitted.
```clarity
(contract-call? .tutorlink get-proposal-count)
```

### `is-proposal-for-session`
Checks if a proposal is associated with a session.
```clarity
(contract-call? .tutorlink is-proposal-for-session u0 u0)
```

## Workflow

### Student Flow
1. Call `request-session` with topic, goals, and compensation
2. STX is locked in the contract
3. Review proposals from tutors
4. Call `approve-proposal` to select a tutor
5. Payment is automatically distributed

### Tutor Flow
1. Browse open sessions
2. Call `submit-proposal` with credentials and approach
3. Wait for student approval
4. Receive payment automatically upon approval

### Cancellation Flow
1. Student calls `withdraw-session` before approving a proposal
2. Full refund is issued
3. Session status changes to "cancelled"

## Security Considerations

- **Funds Escrow**: Student funds are held in the contract until session completion or cancellation
- **Authorization**: Only students can approve proposals or withdraw their sessions
- **Status Validation**: State transitions are strictly enforced
- **Fee Limits**: Network fee is capped at 20%
- **Atomic Operations**: All payment distributions are atomic

## Gas Considerations

- Session creation: ~3000 gas
- Proposal submission: ~2500 gas
- Proposal approval: ~5000 gas (includes transfers)
- Session withdrawal: ~4000 gas (includes refund)

## Future Enhancements

- Multi-session packages
- Reputation system for tutors
- Dispute resolution mechanism
- Partial payment milestones
- Review and rating system
- Tutor specialization tags

## Deployment

1. Deploy the contract to Stacks blockchain
2. The deployer becomes the contract coordinator
3. Set initial network fee if different from 5%
4. Begin accepting session requests

## Testing

Recommended test cases:
- Create session with valid parameters
- Submit multiple proposals for one session
- Approve proposal and verify payment distribution
- Attempt unauthorized operations
- Withdraw session and verify refund
- Update network fee with valid/invalid values
- Edge cases with zero amounts and maximum values