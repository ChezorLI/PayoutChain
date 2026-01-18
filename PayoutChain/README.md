# PayoutChain ⛓️

**Decentralized Fee Management & Multi-Recipient Disbursement on Stacks**

PayoutChain is a decentralized protocol that enables vendors to automate fee collection, track transaction flows, and manage multi-recipient splits for team projects. Built with Clarity on the Stacks blockchain, it provides transparent, trustless payment processing with comprehensive on-chain analytics.

## Features

### 🎯 Core Capabilities
- **Automated Fee Collection** - Configure fee rates (up to 50%) for your projects
- **Vendor Registry** - Track accumulated fees, payout history, and status on-chain
- **Team Split Management** - Multi-recipient disbursement for collaborative projects
- **Transaction Log** - Complete immutable record of all payments and fee collections
- **Network Fee Control** - Transparent, adjustable network fees (default 2.5%)

### 📊 Analytics & Insights
- Real-time fee tracking per vendor
- Total transaction volume per project
- Historical transaction records with timestamps
- Split payment verification and transparency

### 🔒 Security Features
- Vendor-controlled fee configurations
- Rate validation (prevents invalid splits and over-allocations)
- On-chain verification of all transactions
- Immutable transaction history

## Smart Contract Overview

### Key Functions

#### For Vendors
```clarity
;; Register as a vendor
(register-vendor)

;; Set fee rate for your project
(set-project-fee (project-id principal) (fee-rate uint))

;; Create payout split for team projects
(create-payout-split (project-id principal) (recipients (list 10 principal)) (shares (list 10 uint)))
```

#### For Platforms
```clarity
;; Process transaction and collect fees automatically
(process-payout (project-id principal) (amount uint) (receiver principal))

;; Process transaction with team split
(process-split-payout (project-id principal) (split-id uint) (amount uint) (receiver principal))
```

#### Read-Only Functions
```clarity
;; Get vendor information
(get-vendor-info (vendor principal))

;; Get project fee configuration
(get-project-fee-config (project-id principal))

;; Get split configuration
(get-split-configuration (project-id principal) (split-id uint))

;; Calculate fee amount
(calculate-fee (amount uint) (fee-rate uint))
```

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks Wallet](https://www.hiro.so/wallet) - For testnet/mainnet interactions
- Node.js 16+ (optional, for frontend development)

### Installation

1. **Clone the repository**
```bash
git clone https://github.com/ChezorLI/payoutchain.git
cd payoutchain
```

2. **Install Clarinet**
```bash
# macOS
brew install clarinet

# Linux/WSL
curl -L https://github.com/hirosystems/clarinet/releases/download/v1.7.0/clarinet-linux-x64.tar.gz -o clarinet.tar.gz
tar -xzf clarinet.tar.gz
```

3. **Initialize the project**
```bash
clarinet integrate
```

### Testing

Run the test suite:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

### Deployment

#### Testnet
```bash
clarinet deployment generate --testnet
clarinet deployment apply --testnet
```

#### Mainnet
```bash
clarinet deployment generate --mainnet
clarinet deployment apply --mainnet
```

## Usage Examples

### Example 1: Basic Fee Setup

```clarity
;; Vendor registers on the platform
(contract-call? .payoutchain register-vendor)

;; Configure 8% fee for project
(contract-call? .payoutchain set-project-fee 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.my-project 
    u800) ;; 800 basis points = 8%
```

### Example 2: Team Split Configuration

```clarity
;; Create a 4-way split: 40% / 25% / 20% / 15%
(contract-call? .payoutchain create-payout-split 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.team-project
    (list 'ST1... 'ST2... 'ST3... 'ST4...)
    (list u4000 u2500 u2000 u1500))
```

### Example 3: Processing a Payout

```clarity
;; Platform processes payout and collects fees
(contract-call? .payoutchain process-payout 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.my-project
    u5000000 ;; Amount in microSTX (5 STX)
    'ST2...) ;; Receiver address
```

### Example 4: Processing with Team Split

```clarity
;; Process payout with team split
(contract-call? .payoutchain process-split-payout 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.team-project
    u0 ;; Split ID
    u12000000 ;; Amount (12 STX)
    'ST2...) ;; Receiver address
```

## Data Structures

### Vendor Registry
```clarity
{
    accumulated-fees: uint,    ;; Total fees collected (microSTX)
    total-payouts: uint,       ;; Number of transactions processed
    status-active: bool        ;; Vendor status
}
```

### Project Fee Configuration
```clarity
{
    vendor: principal,          ;; Vendor's address
    fee-rate: uint,            ;; In basis points (10000 = 100%)
    total-volume: uint,        ;; Total transaction volume
    total-fees: uint           ;; Total fees collected
}
```

### Payout Split Configuration
```clarity
{
    recipients: (list 10 principal),  ;; Up to 10 recipients
    shares: (list 10 uint),           ;; Corresponding shares in basis points
    split-active: bool                ;; Split status
}
```

### Transaction Record
```clarity
{
    sender: principal,      ;; Sender's address
    receiver: principal,    ;; Receiver's address
    amount: uint,          ;; Transaction amount
    fee-collected: uint,   ;; Fee collected
    timestamp: uint        ;; Block height of transaction
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action requires contract owner |
| u101 | `err-not-found` | Record not found |
| u102 | `err-unauthorized` | Unauthorized access |
| u103 | `err-invalid-fee` | Invalid fee or amount value |
| u104 | `err-already-registered` | Record already exists |
| u105 | `err-invalid-split` | Invalid split configuration |
| u106 | `err-insufficient-funds` | Insufficient funds for operation |

## Architecture

PayoutChain uses a modular architecture with clear separation of concerns:

- **Vendor Management**: Registration and profile tracking
- **Fee Configuration**: Per-project fee settings
- **Split Management**: Multi-recipient disbursement
- **Transaction Processing**: Automated fee collection
- **Log Tracking**: Immutable transaction records

## Roadmap

- [ ] Support for SIP-009 and SIP-010 token standards
- [ ] Advanced analytics dashboard with transaction charts
- [ ] Multi-currency support (BTC, custom tokens)
- [ ] Automated dispute resolution mechanism
- [ ] Batch transaction processing for gas optimization
- [ ] Tiered fee structures based on volume
- [ ] Integration with major Stacks platforms
- [ ] API for third-party integrations
- [ ] Mobile app for vendors to track fees

## Contributing

We welcome contributions from the community! 