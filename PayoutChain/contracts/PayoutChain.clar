;; PayoutChain - Decentralized Fee Management & Multi-Recipient Disbursement
;; A smart contract protocol for automated fee collection and collaborative payouts

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-fee (err u103))
(define-constant err-already-registered (err u104))
(define-constant err-invalid-split (err u105))
(define-constant err-insufficient-funds (err u106))

;; Data Variables
(define-data-var network-fee uint u250) ;; 2.5% network fee (in basis points)

;; Data Maps
;; Store vendor registrations
(define-map vendor-registry
    principal
    {
        accumulated-fees: uint,
        total-payouts: uint,
        status-active: bool
    }
)

;; Store fee configurations per project
(define-map project-fees
    principal ;; Project contract address
    {
        vendor: principal,
        fee-rate: uint, ;; in basis points (e.g., 1000 = 10%)
        total-volume: uint,
        total-fees: uint
    }
)

;; Store split configurations for team payouts
(define-map payout-splits
    {project-id: principal, split-id: uint}
    {
        recipients: (list 10 principal),
        shares: (list 10 uint), ;; in basis points
        split-active: bool
    }
)

;; Counter for split configurations
(define-map split-counters principal uint)

;; Transaction history tracking
(define-map transaction-log
    {project-id: principal, tx-id: uint}
    {
        sender: principal,
        receiver: principal,
        amount: uint,
        fee-collected: uint,
        timestamp: uint
    }
)

(define-map transaction-counters principal uint)

;; Read-only functions

(define-read-only (get-vendor-info (vendor principal))
    (map-get? vendor-registry vendor)
)

(define-read-only (get-project-fee-config (project-id principal))
    (map-get? project-fees project-id)
)

(define-read-only (get-split-configuration (project-id principal) (split-id uint))
    (map-get? payout-splits {project-id: project-id, split-id: split-id})
)

(define-read-only (get-network-fee)
    (ok (var-get network-fee))
)

(define-read-only (calculate-fee (amount uint) (fee-rate uint))
    (ok (/ (* amount fee-rate) u10000))
)

(define-read-only (get-transaction-details (project-id principal) (tx-id uint))
    (map-get? transaction-log {project-id: project-id, tx-id: tx-id})
)

(define-read-only (get-transaction-total (project-id principal))
    (ok (default-to u0 (map-get? transaction-counters project-id)))
)

;; Public functions

;; Register as a vendor
(define-public (register-vendor)
    (let ((existing-vendor (map-get? vendor-registry tx-sender)))
        (if (is-some existing-vendor)
            err-already-registered
            (begin
                (map-set vendor-registry tx-sender {
                    accumulated-fees: u0,
                    total-payouts: u0,
                    status-active: true
                })
                (ok true)
            )
        )
    )
)

;; Set fee configuration for a project
(define-public (set-project-fee (project-id principal) (fee-rate uint))
    (begin
        (asserts! (> fee-rate u0) err-invalid-fee)
        (asserts! (<= fee-rate u5000) err-invalid-fee) ;; Max 50%
        
        (map-set project-fees project-id {
            vendor: tx-sender,
            fee-rate: fee-rate,
            total-volume: u0,
            total-fees: u0
        })
        (ok true)
    )
)

;; Update fee rate (only by project vendor)
(define-public (update-fee-rate (project-id principal) (new-rate uint))
    (let (
        (config (unwrap! (map-get? project-fees project-id) err-not-found))
    )
        (asserts! (is-eq tx-sender (get vendor config)) err-unauthorized)
        (asserts! (> new-rate u0) err-invalid-fee)
        (asserts! (<= new-rate u5000) err-invalid-fee)
        
        (map-set project-fees project-id
            (merge config { fee-rate: new-rate })
        )
        (ok true)
    )
)

;; Create payout split for team projects
(define-public (create-payout-split (project-id principal) (recipients (list 10 principal)) (shares (list 10 uint)))
    (let (
        (split-id (default-to u0 (map-get? split-counters project-id)))
        (total-shares (fold + shares u0))
    )
        (asserts! (is-eq total-shares u10000) err-invalid-split) ;; Must total 100%
        (asserts! (is-eq (len recipients) (len shares)) err-invalid-split)
        (asserts! (> (len recipients) u0) err-invalid-split)
        
        (map-set payout-splits 
            {project-id: project-id, split-id: split-id}
            {
                recipients: recipients,
                shares: shares,
                split-active: true
            }
        )
        (map-set split-counters project-id (+ split-id u1))
        (ok split-id)
    )
)

;; Process transaction and collect fees
(define-public (process-payout (project-id principal) (amount uint) (receiver principal))
    (let (
        (fee-config (unwrap! (map-get? project-fees project-id) err-not-found))
        (vendor-fee (/ (* amount (get fee-rate fee-config)) u10000))
        (network-cut (/ (* amount (var-get network-fee)) u10000))
        (tx-id (default-to u0 (map-get? transaction-counters project-id)))
        (block-time stacks-block-height)
    )
        ;; Validate amount is greater than zero
        (asserts! (> amount u0) err-invalid-fee)
        
        ;; Transfer fee to vendor
        (try! (stx-transfer? vendor-fee tx-sender (get vendor fee-config)))
        
        ;; Transfer network fee
        (try! (stx-transfer? network-cut tx-sender contract-owner))
        
        ;; Update project fee statistics
        (map-set project-fees project-id
            (merge fee-config {
                total-volume: (+ (get total-volume fee-config) amount),
                total-fees: (+ (get total-fees fee-config) vendor-fee)
            })
        )
        
        ;; Update vendor registry
        (match (map-get? vendor-registry (get vendor fee-config))
            vendor-data (map-set vendor-registry (get vendor fee-config)
                (merge vendor-data {
                    accumulated-fees: (+ (get accumulated-fees vendor-data) vendor-fee),
                    total-payouts: (+ (get total-payouts vendor-data) u1)
                })
            )
            false
        )
        
        ;; Record transaction
        (map-set transaction-log
            {project-id: project-id, tx-id: tx-id}
            {
                sender: tx-sender,
                receiver: receiver,
                amount: amount,
                fee-collected: vendor-fee,
                timestamp: block-time
            }
        )
        (map-set transaction-counters project-id (+ tx-id u1))
        
        (ok vendor-fee)
    )
)

;; Process transaction with team split
(define-public (process-split-payout (project-id principal) (split-id uint) (amount uint) (receiver principal))
    (let (
        (split-config (unwrap! (map-get? payout-splits {project-id: project-id, split-id: split-id}) err-not-found))
        (network-cut (/ (* amount (var-get network-fee)) u10000))
        (tx-id (default-to u0 (map-get? transaction-counters project-id)))
        (block-time stacks-block-height)
        (recipients (get recipients split-config))
        (shares (get shares split-config))
    )
        ;; Validate split is active
        (asserts! (get split-active split-config) err-unauthorized)
        (asserts! (> amount u0) err-invalid-fee)
        
        ;; Transfer network fee
        (try! (stx-transfer? network-cut tx-sender contract-owner))
        
        ;; Distribute to team recipients
        (try! (distribute-split tx-sender recipients shares amount))
        
        ;; Record transaction
        (map-set transaction-log
            {project-id: project-id, tx-id: tx-id}
            {
                sender: tx-sender,
                receiver: receiver,
                amount: amount,
                fee-collected: (- amount network-cut),
                timestamp: block-time
            }
        )
        (map-set transaction-counters project-id (+ tx-id u1))
        
        (ok true)
    )
)

;; Helper function to distribute team splits
(define-private (distribute-split (sender principal) (recipients (list 10 principal)) (shares (list 10 uint)) (total-amount uint))
    (let (
        (split-data (map build-split-entry recipients shares))
    )
        (fold process-split-payment split-data (ok sender))
    )
)

;; Helper to build split entry tuple
(define-private (build-split-entry (recipient principal) (share uint))
    { recipient: recipient, share: share }
)

;; Helper to process individual split payment
(define-private (process-split-payment (entry { recipient: principal, share: uint }) (sender-response (response principal uint)))
    (match sender-response
        sender (let (
            (payment (/ (* u1000000 (get share entry)) u10000))
        )
            (match (stx-transfer? payment sender (get recipient entry))
                success (ok sender)
                error (err error)
            )
        )
        error (err error)
    )
)

;; Admin function to update network fee
(define-public (update-network-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-invalid-fee) ;; Max 10%
        (var-set network-fee new-fee)
        (ok true)
    )
)

;; Deactivate payout split
(define-public (deactivate-split (project-id principal) (split-id uint))
    (let (
        (split-config (unwrap! (map-get? payout-splits {project-id: project-id, split-id: split-id}) err-not-found))
    )
        (map-set payout-splits
            {project-id: project-id, split-id: split-id}
            (merge split-config { split-active: false })
        )
        (ok true)
    )
)

;; Initialize contract
(begin
    (map-set vendor-registry contract-owner {
        accumulated-fees: u0,
        total-payouts: u0,
        status-active: true
    })
)