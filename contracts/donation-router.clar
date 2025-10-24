;; donation-router
;; Manages donation lifecycle including payment processing, fund routing, and donor preferences

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-inactive (err u105))
(define-constant err-insufficient-balance (err u106))

;; Data Variables
(define-data-var donation-counter uint u0)
(define-data-var charity-counter uint u0)
(define-data-var recurring-counter uint u0)
(define-data-var matching-program-counter uint u0)

;; Data Maps
(define-map donations
  { donation-id: uint }
  {
    donor: principal,
    charity-id: uint,
    amount: uint,
    payment-method: (string-ascii 20),
    timestamp: uint,
    tax-receipt-id: (string-ascii 50),
    matched: bool,
    recurring-id: (optional uint)
  }
)

(define-map charities
  { charity-id: uint }
  {
    name: (string-utf8 100),
    wallet: principal,
    verified: bool,
    active: bool,
    total-received: uint,
    cause-category: (string-ascii 30),
    geographic-region: (string-ascii 30)
  }
)

(define-map donor-advised-funds
  { donor: principal }
  {
    total-balance: uint,
    grants-issued: uint,
    created-at: uint
  }
)

(define-map recurring-donations
  { recurring-id: uint }
  {
    donor: principal,
    charity-id: uint,
    amount: uint,
    frequency: uint,
    next-payment: uint,
    active: bool,
    payments-made: uint
  }
)

(define-map employer-matching-programs
  { program-id: uint }
  {
    employer: principal,
    match-ratio: uint,
    max-match-per-employee: uint,
    active: bool,
    total-matched: uint
  }
)

(define-map employee-matches
  { employee: principal, program-id: uint }
  { total-matched: uint }
)

(define-map donor-preferences
  { donor: principal }
  {
    preferred-causes: (list 5 (string-ascii 30)),
    preferred-regions: (list 5 (string-ascii 30)),
    auto-allocate: bool
  }
)

;; Read-only functions
(define-read-only (get-donation (donation-id uint))
  (map-get? donations { donation-id: donation-id })
)

(define-read-only (get-charity (charity-id uint))
  (map-get? charities { charity-id: charity-id })
)

(define-read-only (get-donor-fund (donor principal))
  (map-get? donor-advised-funds { donor: donor })
)

(define-read-only (get-recurring-donation (recurring-id uint))
  (map-get? recurring-donations { recurring-id: recurring-id })
)

(define-read-only (get-matching-program (program-id uint))
  (map-get? employer-matching-programs { program-id: program-id })
)

(define-read-only (get-employee-match (employee principal) (program-id uint))
  (map-get? employee-matches { employee: employee, program-id: program-id })
)

(define-read-only (get-donor-preferences (donor principal))
  (map-get? donor-preferences { donor: donor })
)

(define-read-only (get-donation-count)
  (var-get donation-counter)
)

(define-read-only (get-charity-count)
  (var-get charity-counter)
)

;; Public functions
(define-public (register-charity 
    (name (string-utf8 100))
    (wallet principal)
    (cause-category (string-ascii 30))
    (geographic-region (string-ascii 30))
  )
  (let
    ((charity-id (+ (var-get charity-counter) u1)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set charities
      { charity-id: charity-id }
      {
        name: name,
        wallet: wallet,
        verified: true,
        active: true,
        total-received: u0,
        cause-category: cause-category,
        geographic-region: geographic-region
      }
    )
    (var-set charity-counter charity-id)
    (ok charity-id)
  )
)

(define-public (make-donation
    (charity-id uint)
    (amount uint)
    (payment-method (string-ascii 20))
  )
  (let
    (
      (donation-id (+ (var-get donation-counter) u1))
      (charity (unwrap! (map-get? charities { charity-id: charity-id }) err-not-found))
      (tax-receipt "TR-DONATION")
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (get active charity) err-inactive)
    (asserts! (get verified charity) err-unauthorized)
    
    (try! (stx-transfer? amount tx-sender (get wallet charity)))
    
    (map-set donations
      { donation-id: donation-id }
      {
        donor: tx-sender,
        charity-id: charity-id,
        amount: amount,
        payment-method: payment-method,
        timestamp: stacks-block-height,
        tax-receipt-id: tax-receipt,
        matched: false,
        recurring-id: none
      }
    )
    
    (map-set charities
      { charity-id: charity-id }
      (merge charity { total-received: (+ (get total-received charity) amount) })
    )
    
    (var-set donation-counter donation-id)
    (ok donation-id)
  )
)

(define-public (create-donor-fund (initial-amount uint))
  (let
    ((existing-fund (map-get? donor-advised-funds { donor: tx-sender })))
    (asserts! (is-none existing-fund) err-already-exists)
    (asserts! (> initial-amount u0) err-invalid-amount)
    
    (map-set donor-advised-funds
      { donor: tx-sender }
      {
        total-balance: initial-amount,
        grants-issued: u0,
        created-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (issue-grant-from-fund
    (charity-id uint)
    (amount uint)
  )
  (let
    (
      (fund (unwrap! (map-get? donor-advised-funds { donor: tx-sender }) err-not-found))
      (charity (unwrap! (map-get? charities { charity-id: charity-id }) err-not-found))
    )
    (asserts! (>= (get total-balance fund) amount) err-insufficient-balance)
    (asserts! (get active charity) err-inactive)
    
    (try! (stx-transfer? amount tx-sender (get wallet charity)))
    
    (map-set donor-advised-funds
      { donor: tx-sender }
      {
        total-balance: (- (get total-balance fund) amount),
        grants-issued: (+ (get grants-issued fund) u1),
        created-at: (get created-at fund)
      }
    )
    
    (map-set charities
      { charity-id: charity-id }
      (merge charity { total-received: (+ (get total-received charity) amount) })
    )
    (ok true)
  )
)

(define-public (setup-recurring-donation
    (charity-id uint)
    (amount uint)
    (frequency uint)
  )
  (let
    (
      (recurring-id (+ (var-get recurring-counter) u1))
      (charity (unwrap! (map-get? charities { charity-id: charity-id }) err-not-found))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> frequency u0) err-invalid-amount)
    (asserts! (get active charity) err-inactive)
    
    (map-set recurring-donations
      { recurring-id: recurring-id }
      {
        donor: tx-sender,
        charity-id: charity-id,
        amount: amount,
        frequency: frequency,
        next-payment: (+ stacks-block-height frequency),
        active: true,
        payments-made: u0
      }
    )
    
    (var-set recurring-counter recurring-id)
    (ok recurring-id)
  )
)

(define-public (process-recurring-payment (recurring-id uint))
  (let
    (
      (recurring (unwrap! (map-get? recurring-donations { recurring-id: recurring-id }) err-not-found))
      (charity (unwrap! (map-get? charities { charity-id: (get charity-id recurring) }) err-not-found))
      (donation-id (+ (var-get donation-counter) u1))
    )
    (asserts! (get active recurring) err-inactive)
    (asserts! (>= stacks-block-height (get next-payment recurring)) err-unauthorized)
    
    (try! (stx-transfer? (get amount recurring) (get donor recurring) (get wallet charity)))
    
    (map-set donations
      { donation-id: donation-id }
      {
        donor: (get donor recurring),
        charity-id: (get charity-id recurring),
        amount: (get amount recurring),
        payment-method: "recurring",
        timestamp: stacks-block-height,
        tax-receipt-id: "TR-R-RECURRING",
        matched: false,
        recurring-id: (some recurring-id)
      }
    )
    
    (map-set recurring-donations
      { recurring-id: recurring-id }
      (merge recurring {
        next-payment: (+ stacks-block-height (get frequency recurring)),
        payments-made: (+ (get payments-made recurring) u1)
      })
    )
    
    (var-set donation-counter donation-id)
    (ok donation-id)
  )
)

(define-public (cancel-recurring-donation (recurring-id uint))
  (let
    ((recurring (unwrap! (map-get? recurring-donations { recurring-id: recurring-id }) err-not-found)))
    (asserts! (is-eq tx-sender (get donor recurring)) err-unauthorized)
    
    (map-set recurring-donations
      { recurring-id: recurring-id }
      (merge recurring { active: false })
    )
    (ok true)
  )
)

(define-public (create-matching-program
    (match-ratio uint)
    (max-match-per-employee uint)
  )
  (let
    ((program-id (+ (var-get matching-program-counter) u1)))
    (asserts! (> match-ratio u0) err-invalid-amount)
    
    (map-set employer-matching-programs
      { program-id: program-id }
      {
        employer: tx-sender,
        match-ratio: match-ratio,
        max-match-per-employee: max-match-per-employee,
        active: true,
        total-matched: u0
      }
    )
    
    (var-set matching-program-counter program-id)
    (ok program-id)
  )
)

(define-public (match-employee-donation
    (donation-id uint)
    (program-id uint)
  )
  (let
    (
      (donation (unwrap! (map-get? donations { donation-id: donation-id }) err-not-found))
      (program (unwrap! (map-get? employer-matching-programs { program-id: program-id }) err-not-found))
      (charity (unwrap! (map-get? charities { charity-id: (get charity-id donation) }) err-not-found))
      (employee (get donor donation))
      (employee-match-record (default-to { total-matched: u0 } 
        (map-get? employee-matches { employee: employee, program-id: program-id })))
      (match-amount (/ (* (get amount donation) (get match-ratio program)) u100))
    )
    (asserts! (is-eq tx-sender (get employer program)) err-unauthorized)
    (asserts! (get active program) err-inactive)
    (asserts! (not (get matched donation)) err-already-exists)
    (asserts! (<= (+ (get total-matched employee-match-record) match-amount) 
                  (get max-match-per-employee program)) err-invalid-amount)
    
    (try! (stx-transfer? match-amount tx-sender (get wallet charity)))
    
    (map-set donations
      { donation-id: donation-id }
      (merge donation { matched: true })
    )
    
    (map-set employee-matches
      { employee: employee, program-id: program-id }
      { total-matched: (+ (get total-matched employee-match-record) match-amount) }
    )
    
    (map-set employer-matching-programs
      { program-id: program-id }
      (merge program { total-matched: (+ (get total-matched program) match-amount) })
    )
    
    (ok match-amount)
  )
)

(define-public (set-donor-preferences
    (preferred-causes (list 5 (string-ascii 30)))
    (preferred-regions (list 5 (string-ascii 30)))
    (auto-allocate bool)
  )
  (begin
    (map-set donor-preferences
      { donor: tx-sender }
      {
        preferred-causes: preferred-causes,
        preferred-regions: preferred-regions,
        auto-allocate: auto-allocate
      }
    )
    (ok true)
  )
)

(define-public (deactivate-charity (charity-id uint))
  (let
    ((charity (unwrap! (map-get? charities { charity-id: charity-id }) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set charities
      { charity-id: charity-id }
      (merge charity { active: false })
    )
    (ok true)
  )
)


;; title: donation-router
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

