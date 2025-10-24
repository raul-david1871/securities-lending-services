;; title: lending-platform
;; version: 1.0.0
;; summary: Securities lending borrowing platform
;; description: Manages securities inventory, collateral tracking, recall processing, and settlement operations

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-collateral (err u102))
(define-constant err-already-recalled (err u103))
(define-constant err-invalid-state (err u104))

(define-data-var loan-id-nonce uint u0)

(define-map securities-inventory
  { security-id: (string-ascii 50) }
  {
    available-quantity: uint,
    lent-quantity: uint,
    lending-rate: uint
  }
)

(define-map active-loans
  { loan-id: uint }
  {
    borrower: principal,
    security-id: (string-ascii 50),
    quantity: uint,
    collateral-amount: uint,
    loan-start: uint,
    recall-requested: bool,
    settled: bool
  }
)

(define-map collateral-balances
  { borrower: principal }
  { total-collateral: uint }
)

(define-public (add-security (security-id (string-ascii 50)) (quantity uint) (rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? securities-inventory { security-id: security-id })
      existing-inventory
        (map-set securities-inventory
          { security-id: security-id }
          {
            available-quantity: (+ (get available-quantity existing-inventory) quantity),
            lent-quantity: (get lent-quantity existing-inventory),
            lending-rate: rate
          }
        )
      (map-set securities-inventory
        { security-id: security-id }
        {
          available-quantity: quantity,
          lent-quantity: u0,
          lending-rate: rate
        }
      )
    )
    (ok true)
  )
)

(define-public (borrow-security (security-id (string-ascii 50)) (quantity uint) (collateral uint))
  (let
    (
      (inventory (unwrap! (map-get? securities-inventory { security-id: security-id }) err-not-found))
      (new-loan-id (+ (var-get loan-id-nonce) u1))
      (required-collateral (* quantity u150))
    )
    (asserts! (>= collateral required-collateral) err-insufficient-collateral)
    (asserts! (>= (get available-quantity inventory) quantity) err-not-found)
    (map-set securities-inventory
      { security-id: security-id }
      {
        available-quantity: (- (get available-quantity inventory) quantity),
        lent-quantity: (+ (get lent-quantity inventory) quantity),
        lending-rate: (get lending-rate inventory)
      }
    )
    (map-set active-loans
      { loan-id: new-loan-id }
      {
        borrower: tx-sender,
        security-id: security-id,
        quantity: quantity,
        collateral-amount: collateral,
        loan-start: stacks-block-height,
        recall-requested: false,
        settled: false
      }
    )
    (match (map-get? collateral-balances { borrower: tx-sender })
      balance
        (map-set collateral-balances
          { borrower: tx-sender }
          { total-collateral: (+ (get total-collateral balance) collateral) }
        )
      (map-set collateral-balances
        { borrower: tx-sender }
        { total-collateral: collateral }
      )
    )
    (var-set loan-id-nonce new-loan-id)
    (ok new-loan-id)
  )
)

(define-public (request-recall (loan-id uint))
  (let
    (
      (loan (unwrap! (map-get? active-loans { loan-id: loan-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get recall-requested loan)) err-already-recalled)
    (asserts! (not (get settled loan)) err-invalid-state)
    (map-set active-loans
      { loan-id: loan-id }
      (merge loan { recall-requested: true })
    )
    (ok true)
  )
)

(define-public (settle-loan (loan-id uint))
  (let
    (
      (loan (unwrap! (map-get? active-loans { loan-id: loan-id }) err-not-found))
      (inventory (unwrap! (map-get? securities-inventory { security-id: (get security-id loan) }) err-not-found))
      (borrower-balance (unwrap! (map-get? collateral-balances { borrower: (get borrower loan) }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get borrower loan)) err-owner-only)
    (asserts! (not (get settled loan)) err-invalid-state)
    (map-set securities-inventory
      { security-id: (get security-id loan) }
      {
        available-quantity: (+ (get available-quantity inventory) (get quantity loan)),
        lent-quantity: (- (get lent-quantity inventory) (get quantity loan)),
        lending-rate: (get lending-rate inventory)
      }
    )
    (map-set active-loans
      { loan-id: loan-id }
      (merge loan { settled: true })
    )
    (map-set collateral-balances
      { borrower: (get borrower loan) }
      { total-collateral: (- (get total-collateral borrower-balance) (get collateral-amount loan)) }
    )
    (ok true)
  )
)

(define-read-only (get-inventory (security-id (string-ascii 50)))
  (ok (map-get? securities-inventory { security-id: security-id }))
)

(define-read-only (get-loan (loan-id uint))
  (ok (map-get? active-loans { loan-id: loan-id }))
)

(define-read-only (get-collateral-balance (borrower principal))
  (ok (map-get? collateral-balances { borrower: borrower }))
)
