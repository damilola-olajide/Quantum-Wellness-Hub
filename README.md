# Quantum Wellness Hub Smart Contract

A comprehensive Clarity smart contract for managing wellness hub subscriptions, access control, and wellness guide assignments on the Stacks blockchain.

## Overview

The Quantum Wellness Hub contract enables decentralized management of a wellness facility, including subscriber registrations, tiered access passes, portal entry tracking, and wellness guide services.

## Features

### Core Functionality
- **Tiered Access System**: Three pre-configured subscription tiers (Foundational, Elevated, Transcendent)
- **Subscription Management**: Register, renew, and terminate access passes
- **Portal Entry Tracking**: Daily check-in system with duplicate prevention
- **Wellness Guide System**: Assign personal guides to subscribers with session tracking
- **Revenue Tracking**: Automated tracking of total subscribers and contribution influx

### Access Tiers

| Tier | Name | Contribution | Duration | Privileges |
|------|------|-------------|----------|------------|
| 1 | Foundational | 1 STX | 30 days | Portal access |
| 2 | Elevated | 2.5 STX | 30 days | Portal + Experiences |
| 3 | Transcendent | 5 STX | 30 days | All + Personal Guide |

## Key Functions

### Subscriber Functions

#### `register-access-pass`
```clarity
(register-access-pass (tier-id uint))
```
Register a new access pass with the specified tier. Requires STX payment.

#### `renew-access-pass`
```clarity
(renew-access-pass (tier-id uint))
```
Renew an existing access pass. Extends from current expiration or current block height.

#### `enter-portal`
```clarity
(enter-portal)
```
Check in to the wellness hub. Limited to once per cycle (144 blocks ≈ 1 day).

#### `terminate-pass`
```clarity
(terminate-pass)
```
Cancel your active access pass. Sets status to inactive.

#### `complete-guidance-session`
```clarity
(complete-guidance-session)
```
Mark a wellness guidance session as complete. Decrements remaining sessions.

### Admin Functions (Hub Architect Only)

#### `register-wellness-guide`
```clarity
(register-wellness-guide (designation (string-ascii 50)))
```
Register a new wellness guide with a designation name.

#### `assign-wellness-guide`
```clarity
(assign-wellness-guide (subscriber principal) (guide principal) (sessions uint))
```
Assign a wellness guide to a subscriber with specified session count.

#### `add-access-tier`
```clarity
(add-access-tier (tier-id uint) (designation (string-ascii 30)) 
                 (contribution uint) (duration uint) (privileges (string-ascii 100)))
```
Create or update an access tier with custom parameters.

#### `update-hub-designation`
```clarity
(update-hub-designation (new-designation (string-ascii 50)))
```
Update the hub's name/designation.

#### `deactivate-wellness-guide`
```clarity
(deactivate-wellness-guide (guide principal))
```
Deactivate a wellness guide's status.

#### `withdraw-influx`
```clarity
(withdraw-influx (amount uint) (recipient principal))
```
Withdraw accumulated STX contributions to a specified recipient.

### Read-Only Functions

- `get-hub-designation`: Get the hub's current name
- `get-access-tier`: Retrieve tier details by ID
- `get-subscriber-info`: Get subscriber's complete information
- `is-pass-active`: Check if a subscriber's pass is currently active
- `get-total-subscribers`: Get total number of registered subscribers
- `get-total-influx`: Get total revenue collected
- `get-guide-info`: Get wellness guide information
- `get-subscriber-guide`: Get assigned guide for a subscriber
- `has-entered-this-cycle`: Check if subscriber has checked in today

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-architect-only | Unauthorized: admin function |
| u101 | err-not-found | Resource not found |
| u102 | err-already-exists | Resource already exists |
| u103 | err-expired | Access pass has expired |
| u104 | err-insufficient-payment | Payment amount too low |
| u105 | err-invalid-duration | Invalid duration parameter |
| u106 | err-not-active | Access pass not active |
| u107 | err-already-checked-in | Already checked in today |

## Time Calculations

The contract uses Stacks block height for time calculations:
- **1 cycle** = 144 blocks ≈ 1 day (assuming ~10 minute block times)
- **30-day duration** = 4,320 blocks

## Security Features

- **Owner-only functions**: Critical admin functions restricted to contract deployer
- **Input validation**: All parameters validated before processing
- **Duplicate prevention**: Prevents double check-ins within same cycle
- **Expiration checking**: Validates pass validity before granting access
- **Existence checks**: Ensures resources exist before operations

## Usage Example

```clarity
;; Register a new Elevated tier pass
(contract-call? .quantum-wellness-hub register-access-pass u2)

;; Check in to the hub
(contract-call? .quantum-wellness-hub enter-portal)

;; Check if pass is active
(contract-call? .quantum-wellness-hub is-pass-active tx-sender)

;; Renew with same tier
(contract-call? .quantum-wellness-hub renew-access-pass u2)
```

## Deployment

Deploy the contract to Stacks blockchain. The deploying address becomes the hub-architect with full admin privileges.

