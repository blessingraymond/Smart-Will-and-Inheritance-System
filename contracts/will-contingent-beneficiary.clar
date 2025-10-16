(define-constant ERR-WILL-NOT-FOUND (err u401))
(define-constant ERR-NOT-AUTHORIZED (err u402))
(define-constant ERR-INVALID-BENEFICIARY (err u403))
(define-constant ERR-CLAIM-WINDOW-ACTIVE (err u404))
(define-constant ERR-NO-CONTINGENT (err u405))
(define-constant ERR-PRIMARY-CLAIMED (err u406))

(define-constant DEFAULT-CLAIM-WINDOW u1440)

(define-map contingent-beneficiaries
  { will-id: uint, primary-beneficiary: principal }
  {
    contingent: principal,
    claim-deadline: uint,
    contingent-claimed: bool
  }
)

(define-map contingent-claims
  { will-id: uint, contingent: principal }
  {
    primary-beneficiary: principal,
    claimed-amount: uint,
    claimed-at: uint
  }
)

(define-public (set-contingent-beneficiary 
  (will-id uint) 
  (primary-beneficiary principal) 
  (contingent-beneficiary principal)
  (claim-window uint))
  (let
    (
      (will-data (unwrap! (contract-call? .Smart-Will-and-Inheritance-System get-will will-id) ERR-WILL-NOT-FOUND))
    )
    (asserts! (is-eq (get creator will-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get executed will-data)) ERR-WILL-NOT-FOUND)
    (asserts! (not (is-eq primary-beneficiary contingent-beneficiary)) ERR-INVALID-BENEFICIARY)
    (map-set contingent-beneficiaries
      { will-id: will-id, primary-beneficiary: primary-beneficiary }
      {
        contingent: contingent-beneficiary,
        claim-deadline: claim-window,
        contingent-claimed: false
      }
    )
    (ok true)
  )
)

(define-public (claim-as-contingent (will-id uint) (primary-beneficiary principal))
  (let
    (
      (will-data (unwrap! (contract-call? .Smart-Will-and-Inheritance-System get-will will-id) ERR-WILL-NOT-FOUND))
      (contingent-data (unwrap! (map-get? contingent-beneficiaries { will-id: will-id, primary-beneficiary: primary-beneficiary }) ERR-NO-CONTINGENT))
      (primary-beneficiary-data (unwrap! (contract-call? .Smart-Will-and-Inheritance-System get-beneficiary will-id primary-beneficiary) ERR-INVALID-BENEFICIARY))
      (will-balance-data (unwrap! (contract-call? .Smart-Will-and-Inheritance-System get-will-balance will-id) ERR-WILL-NOT-FOUND))
      (claim-amount (/ (* (get balance will-balance-data) (get allocation-percentage primary-beneficiary-data)) u100))
      (execution-block (get created-at will-data))
    )
    (asserts! (is-eq (get contingent contingent-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get executed will-data) ERR-WILL-NOT-FOUND)
    (asserts! (not (get claimed primary-beneficiary-data)) ERR-PRIMARY-CLAIMED)
    (asserts! (not (get contingent-claimed contingent-data)) ERR-PRIMARY-CLAIMED)
    (asserts! (> stacks-block-height (+ execution-block (get claim-deadline contingent-data))) ERR-CLAIM-WINDOW-ACTIVE)
    (map-set contingent-beneficiaries
      { will-id: will-id, primary-beneficiary: primary-beneficiary }
      (merge contingent-data { contingent-claimed: true })
    )
    (map-set contingent-claims
      { will-id: will-id, contingent: tx-sender }
      {
        primary-beneficiary: primary-beneficiary,
        claimed-amount: claim-amount,
        claimed-at: stacks-block-height
      }
    )
    (ok claim-amount)
  )
)

(define-read-only (get-contingent-beneficiary (will-id uint) (primary-beneficiary principal))
  (map-get? contingent-beneficiaries { will-id: will-id, primary-beneficiary: primary-beneficiary })
)

(define-read-only (get-contingent-claim (will-id uint) (contingent principal))
  (map-get? contingent-claims { will-id: will-id, contingent: contingent })
)

(define-read-only (can-claim-as-contingent (will-id uint) (primary-beneficiary principal))
  (match (contract-call? .Smart-Will-and-Inheritance-System get-will will-id)
    will-data
      (match (map-get? contingent-beneficiaries { will-id: will-id, primary-beneficiary: primary-beneficiary })
        contingent-data
          (match (contract-call? .Smart-Will-and-Inheritance-System get-beneficiary will-id primary-beneficiary)
            beneficiary-data
              (and
                (get executed will-data)
                (not (get claimed beneficiary-data))
                (not (get contingent-claimed contingent-data))
                (> stacks-block-height (+ (get created-at will-data) (get claim-deadline contingent-data)))
              )
            false
          )
        false
      )
    false
  )
)
