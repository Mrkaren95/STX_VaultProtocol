;; Enhanced YieldVault Protocol Contract
;; Advanced DeFi yield optimization with multi-tier rewards, governance, and security features

;; Constants
(define-constant protocol-owner tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-INVALID-PROTOCOL (err u1001))
(define-constant ERR-INVALID-AMOUNT (err u1002))
(define-constant ERR-INSUFFICIENT-STX (err u1003))
(define-constant ERR-COOLDOWN-ACTIVE (err u1004))
(define-constant ERR-NO-VAULT-POSITION (err u1005))
(define-constant ERR-BELOW-MINIMUM (err u1006))
(define-constant ERR-PAUSED (err u1007))
(define-constant ERR-BLOCK-INFO (err u1008))
(define-constant ERR-INVALID-INPUT (err u1009))

;; Input validation constants
(define-constant MAX-LOCK-PERIOD u52560) ;; Maximum 1 year in blocks
(define-constant MAX-VOTING-PERIOD u10080) ;; Maximum ~7 days in blocks
(define-constant MAX-YIELD-RATE u10000) ;; Maximum 100% yield rate
(define-constant MAX-DEPOSIT u1000000000000) ;; Maximum deposit amount
(define-constant MIN-VOTING-PERIOD u720) ;; Minimum 12 hours in blocks

;; Define protocol token
(define-fungible-token YIELD-TOKEN)

;; Protocol Status
(define-data-var protocol-paused bool false)
(define-data-var emergency-mode bool false)

;; Vault Configuration
(define-data-var stx-vault uint u0)
(define-data-var base-yield-rate uint u500) ;; 5% base rate (100 = 1%)
(define-data-var premium-rate uint u100) ;; 1% premium for longer deposits
(define-data-var minimum-deposit uint u1000000) ;; Minimum deposit amount
(define-data-var withdrawal-cooldown uint u1440) ;; 24 hour cooldown in blocks

;; Governance
(define-map GovernanceProposals
    uint  ;; proposal-id
    {
        proposer: principal,
        description: (string-utf8 256),
        start-block: uint,
        end-block: uint,
        executed: bool,
        votes-for: uint,
        votes-against: uint,
        minimum-votes: uint
    }
)

(define-data-var governance-proposal-count uint u0)

;; Enhanced Data Maps
(define-map VaultPositions
    principal
    {
        total-collateral: uint,
        total-debt: uint,
        health-factor: uint,
        last-updated: uint,
        stx-deposited: uint,
        yield-tokens: uint,
        voting-power: uint,
        tier-level: uint,
        rewards-multiplier: uint
    }
)

(define-map DepositPositions
    principal
    {
        amount: uint,
        start-block: uint,
        last-claim: uint,
        lock-period: uint,
        cooldown-start: (optional uint),
        accumulated-yield: uint
    }
)

(define-map VaultTiers
    uint  ;; tier level
    {
        minimum-deposit: uint,
        yield-multiplier: uint,
        features-enabled: (list 10 bool)
    }
)

;; Input validation functions
(define-private (validate-lock-period (lock-period uint))
    (and (>= lock-period u0) (<= lock-period MAX-LOCK-PERIOD))
)

(define-private (validate-amount (amount uint))
    (and (> amount u0) (<= amount MAX-DEPOSIT))
)

(define-private (validate-voting-period (period uint))
    (and (>= period MIN-VOTING-PERIOD) (<= period MAX-VOTING-PERIOD))
)

(define-private (validate-yield-rate (rate uint))
    (and (>= rate u0) (<= rate MAX-YIELD-RATE))
)

(define-private (validate-description (description (string-utf8 256)))
    (and (> (len description) u0) (<= (len description) u256))
)

;; Helper function to get current block height
(define-read-only (get-current-block-height)
    stacks-block-height
)

;; Initialize protocol
(define-public (initialize-protocol)
    (begin
        (asserts! (is-eq tx-sender protocol-owner) ERR-NOT-AUTHORIZED)
        
        ;; Set up vault tiers
        (map-set VaultTiers u1 
            {
                minimum-deposit: u1000000,  ;; 1M uSTX
                yield-multiplier: u100,  ;; 1x
                features-enabled: (list true false false false false false false false false false)
            })
        (map-set VaultTiers u2
            {
                minimum-deposit: u5000000,  ;; 5M uSTX
                yield-multiplier: u150,  ;; 1.5x
                features-enabled: (list true true true false false false false false false false)
            })
        (map-set VaultTiers u3
            {
                minimum-deposit: u10000000, ;; 10M uSTX
                yield-multiplier: u200,  ;; 2x
                features-enabled: (list true true true true true false false false false false)
            })
        (ok true)
    )
)

;; Enhanced Vault Functions

;; Deposit STX with optional lock period
(define-public (deposit-stx (amount uint) (lock-period uint))
    (let
        (
            (current-block (get-current-block-height))
            (current-position (default-to 
                {
                    total-collateral: u0,
                    total-debt: u0,
                    health-factor: u0,
                    last-updated: u0,
                    stx-deposited: u0,
                    yield-tokens: u0,
                    voting-power: u0,
                    tier-level: u0,
                    rewards-multiplier: u100
                }
                (map-get? VaultPositions tx-sender)))
        )
        ;; Input validation
        (asserts! (validate-amount amount) ERR-INVALID-INPUT)
        (asserts! (validate-lock-period lock-period) ERR-INVALID-INPUT)
        (asserts! (not (var-get protocol-paused)) ERR-PAUSED)
        (asserts! (>= amount (var-get minimum-deposit)) ERR-BELOW-MINIMUM)
        
        ;; Transfer STX to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Calculate tier level and multiplier
        (let
            (
                (new-total-deposit (+ (get stx-deposited current-position) amount))
                (tier-info (get-vault-tier-info new-total-deposit))
                (validated-lock-period (if (validate-lock-period lock-period) lock-period u0))
                (lock-multiplier (calculate-lock-multiplier validated-lock-period))
            )
            
            ;; Update deposit position
            (map-set DepositPositions
                tx-sender
                {
                    amount: amount,
                    start-block: current-block,
                    last-claim: current-block,
                    lock-period: validated-lock-period,
                    cooldown-start: none,
                    accumulated-yield: u0
                }
            )
            
            ;; Update vault position with new tier info
            (map-set VaultPositions
                tx-sender
                (merge current-position
                    {
                        stx-deposited: new-total-deposit,
                        tier-level: (get tier-level tier-info),
                        rewards-multiplier: (* (get yield-multiplier tier-info) lock-multiplier),
                        last-updated: current-block
                    }
                )
            )
            
            ;; Update STX vault
            (var-set stx-vault (+ (var-get stx-vault) amount))
            (ok true)
        )
    )
)

;; Withdraw STX from vault
(define-public (withdraw-stx (amount uint))
    (let
        (
            (current-block (get-current-block-height))
            (deposit-position (unwrap! (map-get? DepositPositions tx-sender) ERR-NO-VAULT-POSITION))
            (vault-position (unwrap! (map-get? VaultPositions tx-sender) ERR-NO-VAULT-POSITION))
        )
        ;; Input validation
        (asserts! (validate-amount amount) ERR-INVALID-INPUT)
        (asserts! (not (var-get protocol-paused)) ERR-PAUSED)
        (asserts! (>= (get stx-deposited vault-position) amount) ERR-INSUFFICIENT-STX)
        
        ;; Check cooldown period
        (match (get cooldown-start deposit-position)
            cooldown-block 
                (asserts! (>= (- current-block cooldown-block) (var-get withdrawal-cooldown)) ERR-COOLDOWN-ACTIVE)
            true ;; No cooldown active, proceed
        )
        
        ;; Transfer STX back to user
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        
        ;; Update positions
        (let
            (
                (new-deposit-amount (- (get stx-deposited vault-position) amount))
                (new-tier-info (get-vault-tier-info new-deposit-amount))
            )
            
            (map-set VaultPositions
                tx-sender
                (merge vault-position
                    {
                        stx-deposited: new-deposit-amount,
                        tier-level: (get tier-level new-tier-info),
                        rewards-multiplier: (get yield-multiplier new-tier-info),
                        last-updated: current-block
                    }
                )
            )
            
            (map-set DepositPositions
                tx-sender
                (merge deposit-position
                    {
                        amount: (- (get amount deposit-position) amount),
                        cooldown-start: none
                    }
                )
            )
            
            ;; Update STX vault
            (var-set stx-vault (- (var-get stx-vault) amount))
            (ok true)
        )
    )
)

;; Initiate withdrawal cooldown
(define-public (initiate-withdrawal-cooldown)
    (let
        (
            (current-block (get-current-block-height))
            (deposit-position (unwrap! (map-get? DepositPositions tx-sender) ERR-NO-VAULT-POSITION))
        )
        (asserts! (not (var-get protocol-paused)) ERR-PAUSED)
        
        (map-set DepositPositions
            tx-sender
            (merge deposit-position
                {
                    cooldown-start: (some current-block)
                }
            )
        )
        (ok true)
    )
)

;; Claim accumulated yield
(define-public (claim-yield)
    (let
        (
            (current-block (get-current-block-height))
            (deposit-position (unwrap! (map-get? DepositPositions tx-sender) ERR-NO-VAULT-POSITION))
            (vault-position (unwrap! (map-get? VaultPositions tx-sender) ERR-NO-VAULT-POSITION))
            (yield-amount (calculate-yield tx-sender))
        )
        (asserts! (not (var-get protocol-paused)) ERR-PAUSED)
        (asserts! (> yield-amount u0) ERR-INVALID-AMOUNT)
        
        ;; Mint yield tokens
        (try! (ft-mint? YIELD-TOKEN yield-amount tx-sender))
        
        ;; Update positions
        (map-set DepositPositions
            tx-sender
            (merge deposit-position
                {
                    last-claim: current-block,
                    accumulated-yield: u0
                }
            )
        )
        
        (map-set VaultPositions
            tx-sender
            (merge vault-position
                {
                    yield-tokens: (+ (get yield-tokens vault-position) yield-amount),
                    last-updated: current-block
                }
            )
        )
        
        (ok yield-amount)
    )
)

;; Calculate yield for a user
(define-private (calculate-yield (user principal))
    (match (map-get? DepositPositions user)
        deposit-position
            (let
                (
                    (current-block (get-current-block-height))
                    (blocks-elapsed (- current-block (get last-claim deposit-position)))
                    (deposit-amount (get amount deposit-position))
                    (vault-position (default-to 
                        {
                            total-collateral: u0,
                            total-debt: u0,
                            health-factor: u0,
                            last-updated: u0,
                            stx-deposited: u0,
                            yield-tokens: u0,
                            voting-power: u0,
                            tier-level: u1,
                            rewards-multiplier: u100
                        }
                        (map-get? VaultPositions user)))
                    (multiplier (get rewards-multiplier vault-position))
                    (base-rate (var-get base-yield-rate))
                )
                ;; Calculate: (deposit * rate * multiplier * blocks) / (100 * 100 * blocks_per_year)
                (/ (* (* (* deposit-amount base-rate) multiplier) blocks-elapsed) u5256000000) ;; Assuming ~52,560 blocks per year
            )
        u0
    )
)

;; Get vault tier info based on deposit amount
(define-private (get-vault-tier-info (deposit-amount uint))
    (if (>= deposit-amount u10000000)
        {tier-level: u3, yield-multiplier: u200}
        (if (>= deposit-amount u5000000)
            {tier-level: u2, yield-multiplier: u150}
            {tier-level: u1, yield-multiplier: u100}
        )
    )
)

;; Calculate lock period multiplier
(define-private (calculate-lock-multiplier (lock-period uint))
    (if (>= lock-period u8640)     ;; 2 months
        u150                       ;; 1.5x multiplier
        (if (>= lock-period u4320) ;; 1 month
            u125                   ;; 1.25x multiplier
            u100                   ;; 1x multiplier (no lock)
        )
    )
)

;; Governance Functions

;; Create governance proposal
(define-public (create-proposal (description (string-utf8 256)) (voting-period uint))
    (let
        (
            (current-block (get-current-block-height))
            (proposal-id (+ (var-get governance-proposal-count) u1))
            (vault-position (unwrap! (map-get? VaultPositions tx-sender) ERR-NO-VAULT-POSITION))
        )
        ;; Input validation
        (asserts! (validate-description description) ERR-INVALID-INPUT)
        (asserts! (validate-voting-period voting-period) ERR-INVALID-INPUT)
        (asserts! (not (var-get protocol-paused)) ERR-PAUSED)
        (asserts! (>= (get stx-deposited vault-position) (var-get minimum-deposit)) ERR-BELOW-MINIMUM)
        
        (let
            (
                (validated-description (if (validate-description description) description u""))
                (validated-period (if (validate-voting-period voting-period) voting-period MIN-VOTING-PERIOD))
                (end-block-height (+ current-block validated-period))
            )
            
            (map-set GovernanceProposals
                proposal-id
                {
                    proposer: tx-sender,
                    description: validated-description,
                    start-block: current-block,
                    end-block: end-block-height,
                    executed: false,
                    votes-for: u0,
                    votes-against: u0,
                    minimum-votes: (/ (var-get stx-vault) u10) ;; 10% of total vault
                }
            )
            
            (var-set governance-proposal-count proposal-id)
            (ok proposal-id)
        )
    )
)

;; Vote on proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? GovernanceProposals proposal-id) ERR-INVALID-PROTOCOL))
            (vault-position (unwrap! (map-get? VaultPositions tx-sender) ERR-NO-VAULT-POSITION))
            (voting-power (get stx-deposited vault-position))
            (current-block (get-current-block-height))
        )
        (asserts! (not (var-get protocol-paused)) ERR-PAUSED)
        (asserts! (> voting-power u0) ERR-NO-VAULT-POSITION)
        (asserts! (>= current-block (get start-block proposal)) ERR-INVALID-PROTOCOL)
        (asserts! (<= current-block (get end-block proposal)) ERR-INVALID-PROTOCOL)
        (asserts! (not (get executed proposal)) ERR-INVALID-PROTOCOL)
        
        (if vote-for
            (map-set GovernanceProposals
                proposal-id
                (merge proposal
                    {
                        votes-for: (+ (get votes-for proposal) voting-power)
                    }
                )
            )
            (map-set GovernanceProposals
                proposal-id
                (merge proposal
                    {
                        votes-against: (+ (get votes-against proposal) voting-power)
                    }
                )
            )
        )
        
        (ok true)
    )
)

;; Read-only functions

;; Get user vault position
(define-read-only (get-vault-position (user principal))
    (map-get? VaultPositions user)
)

;; Get user deposit position
(define-read-only (get-deposit-position (user principal))
    (map-get? DepositPositions user)
)

;; Get vault statistics
(define-read-only (get-vault-stats)
    {
        total-stx-vault: (var-get stx-vault),
        base-yield-rate: (var-get base-yield-rate),
        minimum-deposit: (var-get minimum-deposit),
        protocol-paused: (var-get protocol-paused),
        emergency-mode: (var-get emergency-mode),
        current-block: (get-current-block-height)
    }
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? GovernanceProposals proposal-id)
)

;; Get current yield for user
(define-read-only (get-pending-yield (user principal))
    (calculate-yield user)
)

;; Get vault tier information
(define-read-only (get-tier-info (tier-level uint))
    (map-get? VaultTiers tier-level)
)

;; Administrative Functions

;; Pause/unpause protocol
(define-public (toggle-protocol-pause)
    (begin
        (asserts! (is-eq tx-sender protocol-owner) ERR-NOT-AUTHORIZED)
        (var-set protocol-paused (not (var-get protocol-paused)))
        (ok (var-get protocol-paused))
    )
)

;; Update yield rates
(define-public (update-yield-rates (new-base-rate uint) (new-premium-rate uint))
    (begin
        (asserts! (is-eq tx-sender protocol-owner) ERR-NOT-AUTHORIZED)
        ;; Input validation
        (asserts! (validate-yield-rate new-base-rate) ERR-INVALID-INPUT)
        (asserts! (validate-yield-rate new-premium-rate) ERR-INVALID-INPUT)
        
        (let
            (
                (validated-base-rate (if (validate-yield-rate new-base-rate) new-base-rate u0))
                (validated-premium-rate (if (validate-yield-rate new-premium-rate) new-premium-rate u0))
            )
            (var-set base-yield-rate validated-base-rate)
            (var-set premium-rate validated-premium-rate)
            (ok true)
        )
    )
)

;; Update minimum deposit
(define-public (update-minimum-deposit (new-minimum uint))
    (begin
        (asserts! (is-eq tx-sender protocol-owner) ERR-NOT-AUTHORIZED)
        ;; Input validation
        (asserts! (validate-amount new-minimum) ERR-INVALID-INPUT)
        (asserts! (>= new-minimum u1000) ERR-INVALID-INPUT) ;; Minimum threshold
        
        (let
            (
                (validated-minimum (if (and (validate-amount new-minimum) (>= new-minimum u1000)) 
                                     new-minimum 
                                     u1000000)) ;; Default fallback
            )
            (var-set minimum-deposit validated-minimum)
            (ok true)
        )
    )
)

;; Emergency functions
(define-public (toggle-emergency-mode)
    (begin
        (asserts! (is-eq tx-sender protocol-owner) ERR-NOT-AUTHORIZED)
        (var-set emergency-mode (not (var-get emergency-mode)))
        (ok (var-get emergency-mode))
    )
)