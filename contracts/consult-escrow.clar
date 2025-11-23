;; consult-escrow.clar
;; Locks payments until consultation is completed
;; Secure escrow system for telehealth consultations

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-ESCROW-NOT-FOUND (err u301))
(define-constant ERR-INVALID-AMOUNT (err u302))
(define-constant ERR-ALREADY-COMPLETED (err u303))
(define-constant ERR-ALREADY-CANCELLED (err u304))
(define-constant ERR-INVALID-STATUS (err u305))
(define-constant ERR-TRANSFER-FAILED (err u306))
(define-constant ERR-INSUFFICIENT-FUNDS (err u307))
(define-constant ERR-DISPUTE-EXISTS (err u308))

;; Data variables
(define-data-var escrow-counter uint u0)
(define-data-var contract-owner principal tx-sender)

;; Escrow structure
(define-map escrows
  { escrow-id: uint }
  {
    patient: principal,
    provider: principal,
    amount: uint,
    consultation-details: (string-ascii 500),
    status: (string-ascii 20),
    created-at: uint,
    completed-at: uint,
    cancelled-at: uint,
    dispute-raised: bool,
    dispute-reason: (string-ascii 500)
  }
)

;; Patient's escrow list
(define-map patient-escrows
  { patient: principal, sequence: uint }
  { escrow-id: uint }
)

;; Provider's escrow list
(define-map provider-escrows
  { provider: principal, sequence: uint }
  { escrow-id: uint }
)

;; Track escrow counts
(define-map patient-escrow-count
  { patient: principal }
  { count: uint }
)

(define-map provider-escrow-count
  { provider: principal }
  { count: uint }
)

;; Escrow fund storage
(define-map escrow-funds
  { escrow-id: uint }
  { amount: uint }
)

;; Refund records
(define-map refund-history
  { escrow-id: uint }
  {
    refunded-to: principal,
    amount: uint,
    reason: (string-ascii 200),
    refunded-at: uint
  }
)

;; Dispute resolution authority
(define-map dispute-resolvers
  { resolver: principal }
  { authorized: bool }
)

;; Read-only functions

(define-read-only (get-escrow (escrow-id uint))
  (map-get? escrows { escrow-id: escrow-id })
)

(define-read-only (get-escrow-funds (escrow-id uint))
  (map-get? escrow-funds { escrow-id: escrow-id })
)

(define-read-only (get-patient-escrow (patient principal) (sequence uint))
  (match (map-get? patient-escrows { patient: patient, sequence: sequence })
    entry (map-get? escrows { escrow-id: (get escrow-id entry) })
    none
  )
)

(define-read-only (get-provider-escrow (provider principal) (sequence uint))
  (match (map-get? provider-escrows { provider: provider, sequence: sequence })
    entry (map-get? escrows { escrow-id: (get escrow-id entry) })
    none
  )
)

(define-read-only (get-escrow-count)
  (var-get escrow-counter)
)

(define-read-only (get-patient-escrow-count (patient principal))
  (default-to u0 (get count (map-get? patient-escrow-count { patient: patient })))
)

(define-read-only (get-provider-escrow-count (provider principal))
  (default-to u0 (get count (map-get? provider-escrow-count { provider: provider })))
)

(define-read-only (get-refund-history (escrow-id uint))
  (map-get? refund-history { escrow-id: escrow-id })
)

(define-read-only (is-dispute-resolver (resolver principal))
  (default-to false (get authorized (map-get? dispute-resolvers { resolver: resolver })))
)

;; Private functions

(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

(define-private (increment-patient-count (patient principal))
  (let
    (
      (current-count (get-patient-escrow-count patient))
    )
    (map-set patient-escrow-count { patient: patient } { count: (+ current-count u1) })
    current-count
  )
)

(define-private (increment-provider-count (provider principal))
  (let
    (
      (current-count (get-provider-escrow-count provider))
    )
    (map-set provider-escrow-count { provider: provider } { count: (+ current-count u1) })
    current-count
  )
)

;; Public functions

(define-public (create-escrow
    (provider principal)
    (amount uint)
    (consultation-details (string-ascii 500))
  )
  (let
    (
      (new-escrow-id (+ (var-get escrow-counter) u1))
      (patient tx-sender)
      (patient-seq (increment-patient-count patient))
      (provider-seq (increment-provider-count provider))
    )
    ;; Validate amount
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Create escrow record
    (map-set escrows
      { escrow-id: new-escrow-id }
      {
        patient: patient,
        provider: provider,
        amount: amount,
        consultation-details: consultation-details,
        status: "pending",
        created-at: stacks-block-height,
        completed-at: u0,
        cancelled-at: u0,
        dispute-raised: false,
        dispute-reason: ""
      }
    )
    
    ;; Store funds (simulated)
    (map-set escrow-funds { escrow-id: new-escrow-id } { amount: amount })
    
    ;; Map to patient and provider
    (map-set patient-escrows
      { patient: patient, sequence: patient-seq }
      { escrow-id: new-escrow-id }
    )
    
    (map-set provider-escrows
      { provider: provider, sequence: provider-seq }
      { escrow-id: new-escrow-id }
    )
    
    ;; Update counter
    (var-set escrow-counter new-escrow-id)
    
    (ok new-escrow-id)
  )
)

(define-public (complete-consultation (escrow-id uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR-ESCROW-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Check authorization (provider or patient can mark as complete)
    (asserts! 
      (or 
        (is-eq caller (get provider escrow-data))
        (is-eq caller (get patient escrow-data))
      ) 
      ERR-NOT-AUTHORIZED
    )
    
    ;; Check status
    (asserts! (is-eq (get status escrow-data) "pending") ERR-INVALID-STATUS)
    (asserts! (not (get dispute-raised escrow-data)) ERR-DISPUTE-EXISTS)
    
    ;; Update escrow status
    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow-data 
        { 
          status: "completed",
          completed-at: stacks-block-height
        }
      )
    )
    
    (ok true)
  )
)

(define-public (release-payment (escrow-id uint))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR-ESCROW-NOT-FOUND))
      (funds (unwrap! (map-get? escrow-funds { escrow-id: escrow-id }) ERR-ESCROW-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Check authorization (patient or contract owner)
    (asserts! 
      (or 
        (is-eq caller (get patient escrow-data))
        (is-contract-owner)
      ) 
      ERR-NOT-AUTHORIZED
    )
    
    ;; Check status
    (asserts! (is-eq (get status escrow-data) "completed") ERR-INVALID-STATUS)
    
    ;; Update escrow status
    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow-data { status: "released" })
    )
    
    ;; Clear funds (payment released to provider settlement)
    (map-delete escrow-funds { escrow-id: escrow-id })
    
    (ok (get amount funds))
  )
)

(define-public (cancel-escrow (escrow-id uint) (reason (string-ascii 200)))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR-ESCROW-NOT-FOUND))
      (funds (unwrap! (map-get? escrow-funds { escrow-id: escrow-id }) ERR-ESCROW-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Check authorization (patient or provider can cancel)
    (asserts! 
      (or 
        (is-eq caller (get patient escrow-data))
        (is-eq caller (get provider escrow-data))
      ) 
      ERR-NOT-AUTHORIZED
    )
    
    ;; Check status
    (asserts! (is-eq (get status escrow-data) "pending") ERR-INVALID-STATUS)
    
    ;; Update escrow status
    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow-data 
        { 
          status: "cancelled",
          cancelled-at: stacks-block-height
        }
      )
    )
    
    ;; Record refund
    (map-set refund-history
      { escrow-id: escrow-id }
      {
        refunded-to: (get patient escrow-data),
        amount: (get amount funds),
        reason: reason,
        refunded-at: stacks-block-height
      }
    )
    
    ;; Clear funds (refunded to patient)
    (map-delete escrow-funds { escrow-id: escrow-id })
    
    (ok true)
  )
)

(define-public (raise-dispute (escrow-id uint) (dispute-reason (string-ascii 500)))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR-ESCROW-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Check authorization (patient or provider)
    (asserts! 
      (or 
        (is-eq caller (get patient escrow-data))
        (is-eq caller (get provider escrow-data))
      ) 
      ERR-NOT-AUTHORIZED
    )
    
    ;; Check status
    (asserts! (is-eq (get status escrow-data) "pending") ERR-INVALID-STATUS)
    (asserts! (not (get dispute-raised escrow-data)) ERR-DISPUTE-EXISTS)
    
    ;; Raise dispute
    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow-data 
        { 
          dispute-raised: true,
          dispute-reason: dispute-reason,
          status: "disputed"
        }
      )
    )
    
    (ok true)
  )
)

(define-public (resolve-dispute (escrow-id uint) (resolution (string-ascii 20)))
  (let
    (
      (escrow-data (unwrap! (map-get? escrows { escrow-id: escrow-id }) ERR-ESCROW-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Check authorization (dispute resolver or contract owner)
    (asserts! 
      (or 
        (is-dispute-resolver caller)
        (is-contract-owner)
      ) 
      ERR-NOT-AUTHORIZED
    )
    
    ;; Check dispute exists
    (asserts! (get dispute-raised escrow-data) ERR-INVALID-STATUS)
    
    ;; Update status based on resolution
    (map-set escrows
      { escrow-id: escrow-id }
      (merge escrow-data { status: resolution })
    )
    
    (ok true)
  )
)

(define-public (authorize-dispute-resolver (resolver principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (map-set dispute-resolvers { resolver: resolver } { authorized: true })
    (ok true)
  )
)

(define-public (revoke-dispute-resolver (resolver principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (map-set dispute-resolvers { resolver: resolver } { authorized: false })
    (ok true)
  )
)

;; Initialize contract owner as dispute resolver
(map-set dispute-resolvers { resolver: tx-sender } { authorized: true })

;; title: consult-escrow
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

