# Enhanced YieldVault Protocol

A sophisticated DeFi yield optimization protocol built on the Stacks blockchain using Clarity smart contracts. This protocol enables users to deposit STX tokens, earn yield through a multi-tier reward system, participate in governance, and benefit from advanced security features.

##  Overview

The Enhanced YieldVault Protocol is a comprehensive DeFi solution that combines:
- **STX Staking**: Secure deposit and withdrawal of STX tokens
- **Multi-Tier Rewards**: Progressive yield rates based on deposit amounts
- **Lock Period Bonuses**: Additional rewards for longer commitment periods
- **Governance System**: Democratic proposal creation and voting
- **Security Features**: Rate limiting, cooldown periods, and emergency controls

##  Architecture

### Core Components

1. **Vault System**: Manages STX deposits and withdrawals with security controls
2. **Yield Distribution**: Multi-tier reward system with time-based bonuses
3. **Governance Module**: Proposal creation, voting, and execution mechanisms
4. **Security Layer**: Input validation, rate limiting, and emergency controls

##  Features

###  Vault Management
- **Flexible Deposits**: Minimum deposit of 1M µSTX (1 STX)
- **Lock Periods**: Optional lock periods up to 1 year for bonus rewards
- **Secure Withdrawals**: 24-hour cooldown period for enhanced security
- **Real-time Yield**: Continuous yield calculation and claiming

###  Multi-Tier Reward System

| Tier | Minimum Deposit | Yield Multiplier | Features |
|------|----------------|------------------|----------|
| **Tier 1** | 1M µSTX (1 STX) | 1.0x | Basic staking |
| **Tier 2** | 5M µSTX (5 STX) | 1.5x | Enhanced rewards + governance |
| **Tier 3** | 10M µSTX (10 STX) | 2.0x | Premium rewards + all features |

###  Lock Period Bonuses
- **No Lock**: 1.0x multiplier (immediate liquidity)
- **1 Month Lock**: 1.25x multiplier
- **2+ Month Lock**: 1.5x multiplier

###  Governance System
- **Proposal Creation**: Create proposals with detailed descriptions
- **Democratic Voting**: Vote with STX-weighted voting power
- **Minimum Thresholds**: 10% of total vault participation required
- **Time-Limited Voting**: Flexible voting periods (12 hours - 7 days)

###  Security Features
- **Input Validation**: Comprehensive parameter checking
- **Rate Limiting**: Protection against spam attacks
- **Cooldown Periods**: Withdrawal security measures
- **Emergency Controls**: Protocol pause and emergency mode
- **Access Controls**: Owner-only administrative functions

##  Smart Contract Specification

### Constants
```clarity
;; Deposit Limits
MAX-DEPOSIT: 1,000,000,000,000 µSTX
MIN-DEPOSIT: 1,000,000 µSTX

;; Time Limits
MAX-LOCK-PERIOD: 52,560 blocks (~1 year)
WITHDRAWAL-COOLDOWN: 1,440 blocks (~24 hours)
MAX-VOTING-PERIOD: 10,080 blocks (~7 days)

;; Yield Configuration
BASE-YIELD-RATE: 500 (5%)
MAX-YIELD-RATE: 10,000 (100%)
```

### Core Data Structures

#### Vault Positions
```clarity
{
    total-collateral: uint,
    stx-deposited: uint,
    yield-tokens: uint,
    tier-level: uint,
    rewards-multiplier: uint,
    last-updated: uint
}
```

#### Deposit Positions
```clarity
{
    amount: uint,
    start-block: uint,
    lock-period: uint,
    cooldown-start: (optional uint),
    accumulated-yield: uint
}
```

#### Governance Proposals
```clarity
{
    proposer: principal,
    description: (string-utf8 256),
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    minimum-votes: uint
}
```

##  Getting Started

### Prerequisites
- Stacks wallet with STX tokens
- Access to Stacks blockchain (mainnet/testnet)
- Clarity CLI for development

### Deployment

1. **Deploy the Contract**:
```bash
clarinet deploy --network mainnet
```

2. **Initialize Protocol**:
```clarity
(contract-call? .yieldvault-protocol initialize-protocol)
```

### Usage Examples

####  Basic Staking
```clarity
;; Deposit 10 STX without lock period
(contract-call? .yieldvault-protocol deposit-stx u10000000 u0)

;; Deposit 10 STX with 1-month lock period
(contract-call? .yieldvault-protocol deposit-stx u10000000 u4320)
```

####  Withdrawal Process
```clarity
;; Step 1: Initiate cooldown period
(contract-call? .yieldvault-protocol initiate-withdrawal-cooldown)

;; Step 2: Wait 24 hours, then withdraw
(contract-call? .yieldvault-protocol withdraw-stx u5000000)
```

####  Claim Rewards
```clarity
;; Claim accumulated yield tokens
(contract-call? .yieldvault-protocol claim-yield)
```

####  Governance Participation
```clarity
;; Create a proposal
(contract-call? .yieldvault-protocol create-proposal 
    u"Increase base yield rate to 7%" 
    u4320) ;; 3-day voting period

;; Vote on proposal #1
(contract-call? .yieldvault-protocol vote-on-proposal u1 true)
```

##  Read-Only Functions

### User Information
```clarity
;; Get vault position
(contract-call? .yieldvault-protocol get-vault-position 'SP1ABC...)

;; Get pending yield
(contract-call? .yieldvault-protocol get-pending-yield 'SP1ABC...)

;; Get deposit details
(contract-call? .yieldvault-protocol get-deposit-position 'SP1ABC...)
```

### Protocol Statistics
```clarity
;; Get vault statistics
(contract-call? .yieldvault-protocol get-vault-stats)

;; Get tier information
(contract-call? .yieldvault-protocol get-tier-info u2)

;; Get proposal details
(contract-call? .yieldvault-protocol get-proposal u1)
```

##  Administrative Functions

### Protocol Management
```clarity
;; Pause/unpause protocol (owner only)
(contract-call? .yieldvault-protocol toggle-protocol-pause)

;; Update yield rates (owner only)
(contract-call? .yieldvault-protocol update-yield-rates u700 u150)

;; Update minimum deposit (owner only)
(contract-call? .yieldvault-protocol update-minimum-deposit u2000000)

;; Toggle emergency mode (owner only)
(contract-call? .yieldvault-protocol toggle-emergency-mode)
```

##  Yield Calculation

The protocol calculates yield using the following formula:

```
Yield = (Deposit × Base Rate × Tier Multiplier × Lock Multiplier × Blocks Elapsed) / (100 × 100 × Blocks Per Year)
```

### Example Calculation
- **Deposit**: 10 STX (10,000,000 µSTX)
- **Base Rate**: 5% (500)
- **Tier 2 Multiplier**: 1.5x (150)
- **2-Month Lock Multiplier**: 1.5x (150)
- **Time**: 1 month (~4,320 blocks)

```
Yield = (10,000,000 × 500 × 150 × 150 × 4,320) / (100 × 100 × 52,560)
      = 24,300,000,000,000 / 525,600,000
      ≈ 46,233 µSTX (~0.046 STX)
```

##  Security Considerations

### Input Validation
- All user inputs are validated against defined limits
- String inputs are checked for length and content
- Numeric inputs are bounded by reasonable limits

### Access Controls
- Owner-only administrative functions
- Role-based function restrictions
- Emergency pause mechanisms

### Rate Limiting
- Prevents spam attacks on protocol functions
- Cooldown periods for sensitive operations
- Maximum limits on deposits and lock periods

### Emergency Features
- Protocol pause functionality
- Emergency mode for critical situations
- Owner controls for parameter updates

##  Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 1000 | ERR-NOT-AUTHORIZED | Insufficient permissions |
| 1001 | ERR-INVALID-PROTOCOL | Invalid protocol state |
| 1002 | ERR-INVALID-AMOUNT | Invalid amount specified |
| 1003 | ERR-INSUFFICIENT-STX | Insufficient STX balance |
| 1004 | ERR-COOLDOWN-ACTIVE | Withdrawal cooldown in progress |
| 1005 | ERR-NO-VAULT-POSITION | No vault position found |
| 1006 | ERR-BELOW-MINIMUM | Amount below minimum threshold |
| 1007 | ERR-PAUSED | Protocol is paused |
| 1008 | ERR-BLOCK-INFO | Block information error |
| 1009 | ERR-INVALID-INPUT | Invalid input parameters |

##  Testing

### Unit Tests
```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/vault_test.ts
```

### Integration Tests
```bash
# Test governance functionality
clarinet test tests/governance_test.ts

# Test yield calculations
clarinet test tests/yield_test.ts
```

### Test Coverage
The test suite covers:
-  Deposit and withdrawal flows
-  Yield calculation accuracy
-  Multi-tier reward system
-  Governance proposal lifecycle
-  Security validations
-  Emergency scenarios
-  Edge cases and error conditions

##  Upgrade Path

The protocol is designed with upgradeability in mind:
1. **Parameter Updates**: Owner can modify rates and limits
2. **Emergency Controls**: Pause mechanism for critical updates
3. **Governance Integration**: Future decentralized parameter control

##  Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Write comprehensive tests
4. Ensure all tests pass (`clarinet test`)
5. Submit a pull request

### Development Guidelines
- Follow Clarity best practices
- Write comprehensive tests
- Document all public functions
- Validate all user inputs
- Handle errors gracefully

##  License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

##  Support

- **Documentation**: Check this README and inline code comments
- **Issues**: Open GitHub issues for bugs or feature requests
- **Community**: Join the Stacks community Discord
- **Audits**: Security audit reports available in `/audits` directory

##  Roadmap

### Phase 1 (Current)
-  Core vault functionality
-  Multi-tier reward system
-  Basic governance
-  Security features

### Phase 2 (Planned)
-  Advanced governance features
-  Yield farming integrations
-  Cross-chain compatibility
-  Mobile app interface

### Phase 3 (Future)
-  Automated yield optimization
-  Insurance mechanisms
-  Advanced analytics dashboard
-  Institutional features

---

** Risk Disclaimer**: This is experimental DeFi software. Users should understand the risks involved in smart contract interactions and yield farming. Never deposit more than you can afford to lose. Always conduct thorough due diligence before participating.

** Security Notice**: While this contract has been designed with security best practices, it has not undergone a formal audit. Users should be aware of smart contract risks including but not limited to: bugs, economic attacks, and protocol changes.