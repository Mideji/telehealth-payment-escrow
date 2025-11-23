;; provider-settlement.clar
;; Automatically transfers funds to healthcare providers
;; Manages provider accounts, settlements, and withdrawals

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-PROVIDER-NOT-FOUND (err u401))
(define-constant ERR-INSUFFICIENT-BALANCE (err u402))
(define-constant ERR-INVALID-AMOUNT (err u403))
(define-constant ERR-ALREADY-REGISTERED (err u404))
(define-constant ERR-INVALID-INPUT (err u405))
(define-constant ERR-WITHDRAWAL-FAILED (err u406))
(define-constant ERR-SETTLEMENT-NOT-FOUND (err u407))

;; Data variables
(define-data-var settlement-counter uint u0)
(define-data-var withdrawal-counter uint u0)
(define-data-var contract-owner principal tx-sender)

;; Provider profile structure
(define-map provider-profiles
  { provider: principal }
  {
    name: (string-ascii 100),
    specialty: (string-ascii 100),
    license-number: (string-ascii 50),
    registered-at: uint,
    status: (string-ascii 20),
    total-earnings: uint,
    total-consultations: uint
  }
)

;; Provider balances
(define-map provider-balances
  { provider: principal }
  { available-balance: uint, pending-balance: uint }
)

;; Settlement records
(define-map settlements
  { settlement-id: uint }
  {
    provider: principal,
    amount: uint,
    escrow-id: uint,
    settled-at: uint,
    status: (string-ascii 20)
  }
)

;; Withdrawal records
(define-map withdrawals
  { withdrawal-id: uint }
  {
    provider: principal,
    amount: uint,
    withdrawn-at: uint,
    status: (string-ascii 20)
  }
)

;; Map provider to settlements
(define-map provider-settlements
  { provider: principal, sequence: uint }
  { settlement-id: uint }
)

;; Map provider to withdrawals
(define-map provider-withdrawals
  { provider: principal, sequence: uint }
  { withdrawal-id: uint }
)

;; Track settlement and withdrawal counts
(define-map provider-settlement-count
  { provider: principal }
  { count: uint }
)

(define-map provider-withdrawal-count
  { provider: principal }
  { count: uint }
)

;; Revenue statistics
(define-map monthly-revenue
  { provider: principal, month: uint }
  { amount: uint, consultation-count: uint }
)

;; Authorized settlement processors
(define-map settlement-processors
  { processor: principal }
  { authorized: bool }
)

;; Read-only functions

(define-read-only (get-provider-profile (provider principal))
  (map-get? provider-profiles { provider: provider })
)

(define-read-only (get-provider-balance (provider principal))
  (map-get? provider-balances { provider: provider })
)

(define-read-only (get-settlement (settlement-id uint))
  (map-get? settlements { settlement-id: settlement-id })
)

(define-read-only (get-withdrawal (withdrawal-id uint))
  (map-get? withdrawals { withdrawal-id: withdrawal-id })
)

(define-read-only (get-provider-settlement (provider principal) (sequence uint))
  (match (map-get? provider-settlements { provider: provider, sequence: sequence })
    entry (map-get? settlements { settlement-id: (get settlement-id entry) })
    none
  )
)

(define-read-only (get-provider-withdrawal (provider principal) (sequence uint))
  (match (map-get? provider-withdrawals { provider: provider, sequence: sequence })
    entry (map-get? withdrawals { withdrawal-id: (get withdrawal-id entry) })
    none
  )
)

(define-read-only (get-monthly-revenue (provider principal) (month uint))
  (map-get? monthly-revenue { provider: provider, month: month })
)

(define-read-only (get-settlement-count)
  (var-get settlement-counter)
)

(define-read-only (get-withdrawal-count)
  (var-get withdrawal-counter)
)

(define-read-only (is-settlement-processor (processor principal))
  (default-to false (get authorized (map-get? settlement-processors { processor: processor })))
)

;; Private functions

(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

(define-private (increment-settlement-count (provider principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? provider-settlement-count { provider: provider }))))
    )
    (map-set provider-settlement-count { provider: provider } { count: (+ current-count u1) })
    current-count
  )
)

(define-private (increment-withdrawal-count (provider principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? provider-withdrawal-count { provider: provider }))))
    )
    (map-set provider-withdrawal-count { provider: provider } { count: (+ current-count u1) })
    current-count
  )
)

(define-private (get-current-month)
  ;; Simplified month calculation (block-height / 4320 ~ 1 month at 10min blocks)
  (/ stacks-block-height u4320)
)

;; Public functions

(define-public (register-provider
    (name (string-ascii 100))
    (specialty (string-ascii 100))
    (license-number (string-ascii 50))
  )
  (let
    (
      (provider tx-sender)
    )
    ;; Check if already registered
    (asserts! (is-none (map-get? provider-profiles { provider: provider })) ERR-ALREADY-REGISTERED)
    
    ;; Validate inputs
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len license-number) u0) ERR-INVALID-INPUT)
    
    ;; Create provider profile
    (map-set provider-profiles
      { provider: provider }
      {
        name: name,
        specialty: specialty,
        license-number: license-number,
        registered-at: stacks-block-height,
        status: "active",
        total-earnings: u0,
        total-consultations: u0
      }
    )
    
    ;; Initialize balance
    (map-set provider-balances
      { provider: provider }
      { available-balance: u0, pending-balance: u0 }
    )
    
    (ok true)
  )
)

(define-public (process-settlement
    (provider principal)
    (amount uint)
    (escrow-id uint)
  )
  (let
    (
      (new-settlement-id (+ (var-get settlement-counter) u1))
      (caller tx-sender)
      (provider-profile (unwrap! (map-get? provider-profiles { provider: provider }) ERR-PROVIDER-NOT-FOUND))
      (current-balance (unwrap! (map-get? provider-balances { provider: provider }) ERR-PROVIDER-NOT-FOUND))
      (provider-seq (increment-settlement-count provider))
      (current-month (get-current-month))
    )
    ;; Check authorization
    (asserts! 
      (or 
        (is-settlement-processor caller)
        (is-contract-owner)
      ) 
      ERR-NOT-AUTHORIZED
    )
    
    ;; Validate amount
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Create settlement record
    (map-set settlements
      { settlement-id: new-settlement-id }
      {
        provider: provider,
        amount: amount,
        escrow-id: escrow-id,
        settled-at: stacks-block-height,
        status: "completed"
      }
    )
    
    ;; Update provider balance
    (map-set provider-balances
      { provider: provider }
      {
        available-balance: (+ (get available-balance current-balance) amount),
        pending-balance: (get pending-balance current-balance)
      }
    )
    
    ;; Update provider profile
    (map-set provider-profiles
      { provider: provider }
      (merge provider-profile
        {
          total-earnings: (+ (get total-earnings provider-profile) amount),
          total-consultations: (+ (get total-consultations provider-profile) u1)
        }
      )
    )
    
    ;; Update monthly revenue
    (match (map-get? monthly-revenue { provider: provider, month: current-month })
      existing-revenue
        (map-set monthly-revenue
          { provider: provider, month: current-month }
          {
            amount: (+ (get amount existing-revenue) amount),
            consultation-count: (+ (get consultation-count existing-revenue) u1)
          }
        )
      (map-set monthly-revenue
        { provider: provider, month: current-month }
        { amount: amount, consultation-count: u1 }
      )
    )
    
    ;; Map to provider
    (map-set provider-settlements
      { provider: provider, sequence: provider-seq }
      { settlement-id: new-settlement-id }
    )
    
    ;; Update counter
    (var-set settlement-counter new-settlement-id)
    
    (ok new-settlement-id)
  )
)

(define-public (withdraw-funds (amount uint))
  (let
    (
      (provider tx-sender)
      (new-withdrawal-id (+ (var-get withdrawal-counter) u1))
      (current-balance (unwrap! (map-get? provider-balances { provider: provider }) ERR-PROVIDER-NOT-FOUND))
      (provider-seq (increment-withdrawal-count provider))
    )
    ;; Check provider is registered
    (asserts! (is-some (map-get? provider-profiles { provider: provider })) ERR-PROVIDER-NOT-FOUND)
    
    ;; Validate amount
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= amount (get available-balance current-balance)) ERR-INSUFFICIENT-BALANCE)
    
    ;; Create withdrawal record
    (map-set withdrawals
      { withdrawal-id: new-withdrawal-id }
      {
        provider: provider,
        amount: amount,
        withdrawn-at: stacks-block-height,
        status: "completed"
      }
    )
    
    ;; Update provider balance
    (map-set provider-balances
      { provider: provider }
      {
        available-balance: (- (get available-balance current-balance) amount),
        pending-balance: (get pending-balance current-balance)
      }
    )
    
    ;; Map to provider
    (map-set provider-withdrawals
      { provider: provider, sequence: provider-seq }
      { withdrawal-id: new-withdrawal-id }
    )
    
    ;; Update counter
    (var-set withdrawal-counter new-withdrawal-id)
    
    (ok amount)
  )
)

(define-public (update-provider-status (provider principal) (new-status (string-ascii 20)))
  (let
    (
      (provider-profile (unwrap! (map-get? provider-profiles { provider: provider }) ERR-PROVIDER-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Check authorization
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    ;; Update status
    (map-set provider-profiles
      { provider: provider }
      (merge provider-profile { status: new-status })
    )
    
    (ok true)
  )
)

(define-public (add-pending-balance (provider principal) (amount uint))
  (let
    (
      (current-balance (unwrap! (map-get? provider-balances { provider: provider }) ERR-PROVIDER-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Check authorization
    (asserts! 
      (or 
        (is-settlement-processor caller)
        (is-contract-owner)
      ) 
      ERR-NOT-AUTHORIZED
    )
    
    ;; Validate amount
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Update pending balance
    (map-set provider-balances
      { provider: provider }
      {
        available-balance: (get available-balance current-balance),
        pending-balance: (+ (get pending-balance current-balance) amount)
      }
    )
    
    (ok true)
  )
)

(define-public (clear-pending-balance (provider principal))
  (let
    (
      (current-balance (unwrap! (map-get? provider-balances { provider: provider }) ERR-PROVIDER-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Check authorization
    (asserts! 
      (or 
        (is-settlement-processor caller)
        (is-contract-owner)
      ) 
      ERR-NOT-AUTHORIZED
    )
    
    ;; Move pending to available
    (map-set provider-balances
      { provider: provider }
      {
        available-balance: (+ (get available-balance current-balance) (get pending-balance current-balance)),
        pending-balance: u0
      }
    )
    
    (ok true)
  )
)

(define-public (authorize-settlement-processor (processor principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (map-set settlement-processors { processor: processor } { authorized: true })
    (ok true)
  )
)

(define-public (revoke-settlement-processor (processor principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (map-set settlement-processors { processor: processor } { authorized: false })
    (ok true)
  )
)

;; Initialize contract owner as settlement processor
(map-set settlement-processors { processor: tx-sender } { authorized: true })

;; title: provider-settlement
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

