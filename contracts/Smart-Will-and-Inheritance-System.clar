(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-WILL-NOT-FOUND (err u101))
(define-constant ERR-WILL-ALREADY-EXECUTED (err u102))
(define-constant ERR-CONDITIONS-NOT-MET (err u103))
(define-constant ERR-INVALID-BENEFICIARY (err u104))
(define-constant ERR-INSUFFICIENT-BALANCE (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))
(define-constant ERR-WILL-LOCKED (err u107))
(define-constant ERR-INVALID-TIMELOCK (err u108))
(define-constant ERR-SIGNATURE-REQUIRED (err u109))

(define-constant ERR-AMENDMENT-LIMIT (err u110))
(define-constant ERR-TOTAL-PERCENTAGE-EXCEEDED (err u111))
(define-constant ERR-BENEFICIARY-NOT-FOUND (err u112))

(define-data-var next-will-id uint u1)

(define-map wills
  { will-id: uint }
  {
    creator: principal,
    total-amount: uint,
    timelock-block: uint,
    executed: bool,
    created-at: uint,
    multisig-required: uint,
    signatures-count: uint
  }
)

(define-map beneficiaries
  { will-id: uint, beneficiary: principal }
  {
    allocation-percentage: uint,
    claimed: bool
  }
)

(define-map will-balances
  { will-id: uint }
  { balance: uint }
)

(define-map multisig-signatures
  { will-id: uint, signer: principal }
  { signed: bool, signed-at: uint }
)

(define-map authorized-signers
  { will-id: uint, signer: principal }
  { authorized: bool }
)

(define-public (create-will (timelock-blocks uint) (multisig-required uint))
  (let
    (
      (will-id (var-get next-will-id))
      (current-block stacks-block-height)
    )
    (asserts! (> timelock-blocks u0) ERR-INVALID-TIMELOCK)
    (try! (stx-transfer? u1000000 tx-sender (as-contract tx-sender)))
    (map-set wills
      { will-id: will-id }
      {
        creator: tx-sender,
        total-amount: u0,
        timelock-block: (+ current-block timelock-blocks),
        executed: false,
        created-at: current-block,
        multisig-required: multisig-required,
        signatures-count: u0
      }
    )
    (map-set will-balances
      { will-id: will-id }
      { balance: u1000000 }
    )
    (var-set next-will-id (+ will-id u1))
    (ok will-id)
  )
)

(define-public (add-beneficiary (will-id uint) (beneficiary principal) (percentage uint))
  (let
    (
      (will-data (unwrap! (map-get? wills { will-id: will-id }) ERR-WILL-NOT-FOUND))
    )
    (asserts! (is-eq (get creator will-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get executed will-data)) ERR-WILL-ALREADY-EXECUTED)
    (asserts! (and (> percentage u0) (<= percentage u100)) ERR-INVALID-AMOUNT)
    (asserts! (not (is-eq beneficiary tx-sender)) ERR-INVALID-BENEFICIARY)
    (map-set beneficiaries
      { will-id: will-id, beneficiary: beneficiary }
      {
        allocation-percentage: percentage,
        claimed: false
      }
    )
    (ok true)
  )
)

(define-public (deposit-to-will (will-id uint) (amount uint))
  (let
    (
      (will-data (unwrap! (map-get? wills { will-id: will-id }) ERR-WILL-NOT-FOUND))
      (current-balance (default-to { balance: u0 } (map-get? will-balances { will-id: will-id })))
    )
    (asserts! (is-eq (get creator will-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get executed will-data)) ERR-WILL-ALREADY-EXECUTED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set will-balances
      { will-id: will-id }
      { balance: (+ (get balance current-balance) amount) }
    )
    (map-set wills
      { will-id: will-id }
      (merge will-data { total-amount: (+ (get total-amount will-data) amount) })
    )
    (ok true)
  )
)

(define-public (authorize-signer (will-id uint) (signer principal))
  (let
    (
      (will-data (unwrap! (map-get? wills { will-id: will-id }) ERR-WILL-NOT-FOUND))
    )
    (asserts! (is-eq (get creator will-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get executed will-data)) ERR-WILL-ALREADY-EXECUTED)
    (map-set authorized-signers
      { will-id: will-id, signer: signer }
      { authorized: true }
    )
    (ok true)
  )
)

(define-public (sign-will (will-id uint))
  (let
    (
      (will-data (unwrap! (map-get? wills { will-id: will-id }) ERR-WILL-NOT-FOUND))
      (signer-auth (default-to { authorized: false } (map-get? authorized-signers { will-id: will-id, signer: tx-sender })))
      (existing-sig (default-to { signed: false, signed-at: u0 } (map-get? multisig-signatures { will-id: will-id, signer: tx-sender })))
    )
    (asserts! (get authorized signer-auth) ERR-NOT-AUTHORIZED)
    (asserts! (not (get executed will-data)) ERR-WILL-ALREADY-EXECUTED)
    (asserts! (not (get signed existing-sig)) ERR-SIGNATURE-REQUIRED)
    (map-set multisig-signatures
      { will-id: will-id, signer: tx-sender }
      { signed: true, signed-at: stacks-block-height }
    )
    (map-set wills
      { will-id: will-id }
      (merge will-data { signatures-count: (+ (get signatures-count will-data) u1) })
    )
    (ok true)
  )
)

(define-public (execute-will (will-id uint))
  (let
    (
      (will-data (unwrap! (map-get? wills { will-id: will-id }) ERR-WILL-NOT-FOUND))
      (will-balance (default-to { balance: u0 } (map-get? will-balances { will-id: will-id })))
    )
    (asserts! (not (get executed will-data)) ERR-WILL-ALREADY-EXECUTED)
    (asserts! (or 
      (>= stacks-block-height (get timelock-block will-data))
      (>= (get signatures-count will-data) (get multisig-required will-data))
    ) ERR-CONDITIONS-NOT-MET)
    (asserts! (> (get balance will-balance) u0) ERR-INSUFFICIENT-BALANCE)
    (map-set wills
      { will-id: will-id }
      (merge will-data { executed: true })
    )
    (ok true)
  )
)

(define-public (claim-inheritance (will-id uint))
  (let
    (
      (will-data (unwrap! (map-get? wills { will-id: will-id }) ERR-WILL-NOT-FOUND))
      (beneficiary-data (unwrap! (map-get? beneficiaries { will-id: will-id, beneficiary: tx-sender }) ERR-INVALID-BENEFICIARY))
      (will-balance (default-to { balance: u0 } (map-get? will-balances { will-id: will-id })))
      (claim-amount (/ (* (get balance will-balance) (get allocation-percentage beneficiary-data)) u100))
    )
    (asserts! (get executed will-data) ERR-WILL-NOT-FOUND)
    (asserts! (not (get claimed beneficiary-data)) ERR-WILL-ALREADY-EXECUTED)
    (asserts! (> claim-amount u0) ERR-INSUFFICIENT-BALANCE)
    (try! (as-contract (stx-transfer? claim-amount tx-sender tx-sender)))
    (map-set beneficiaries
      { will-id: will-id, beneficiary: tx-sender }
      (merge beneficiary-data { claimed: true })
    )
    (map-set will-balances
      { will-id: will-id }
      { balance: (- (get balance will-balance) claim-amount) }
    )
    (ok claim-amount)
  )
)

(define-public (update-timelock (will-id uint) (new-timelock-blocks uint))
  (let
    (
      (will-data (unwrap! (map-get? wills { will-id: will-id }) ERR-WILL-NOT-FOUND))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get creator will-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get executed will-data)) ERR-WILL-ALREADY-EXECUTED)
    (asserts! (> new-timelock-blocks u0) ERR-INVALID-TIMELOCK)
    (map-set wills
      { will-id: will-id }
      (merge will-data { timelock-block: (+ current-block new-timelock-blocks) })
    )
    (ok true)
  )
)

(define-public (emergency-withdraw (will-id uint))
  (let
    (
      (will-data (unwrap! (map-get? wills { will-id: will-id }) ERR-WILL-NOT-FOUND))
      (will-balance (default-to { balance: u0 } (map-get? will-balances { will-id: will-id })))
    )
    (asserts! (is-eq (get creator will-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get executed will-data)) ERR-WILL-ALREADY-EXECUTED)
    (asserts! (< stacks-block-height (get timelock-block will-data)) ERR-CONDITIONS-NOT-MET)
    (asserts! (< (get signatures-count will-data) (get multisig-required will-data)) ERR-CONDITIONS-NOT-MET)
    (try! (as-contract (stx-transfer? (get balance will-balance) tx-sender tx-sender)))
    (map-set will-balances
      { will-id: will-id }
      { balance: u0 }
    )
    (ok (get balance will-balance))
  )
)

(define-read-only (get-will (will-id uint))
  (map-get? wills { will-id: will-id })
)

(define-read-only (get-beneficiary (will-id uint) (beneficiary principal))
  (map-get? beneficiaries { will-id: will-id, beneficiary: beneficiary })
)

(define-read-only (get-will-balance (will-id uint))
  (map-get? will-balances { will-id: will-id })
)

(define-read-only (get-signature-status (will-id uint) (signer principal))
  (map-get? multisig-signatures { will-id: will-id, signer: signer })
)

(define-read-only (is-authorized-signer (will-id uint) (signer principal))
  (default-to { authorized: false } (map-get? authorized-signers { will-id: will-id, signer: signer }))
)

(define-read-only (can-execute-will (will-id uint))
  (match (map-get? wills { will-id: will-id })
    will-data 
    (and
      (not (get executed will-data))
      (or 
        (>= stacks-block-height (get timelock-block will-data))
        (>= (get signatures-count will-data) (get multisig-required will-data))
      )
    )
    false
  )
)

(define-read-only (get-next-will-id)
  (var-get next-will-id)
)

(define-map will-amendments
  { will-id: uint }
  { amendment-count: uint, last-amended: uint }
)

(define-map amendment-history
  { will-id: uint, amendment-id: uint }
  { 
    amended-by: principal, 
    amendment-type: (string-ascii 20),
    beneficiary: principal,
    old-percentage: uint,
    new-percentage: uint,
    block-height: uint
  }
)

(define-public (amend-beneficiary (will-id uint) (beneficiary principal) (new-percentage uint))
  (let
    (
      (will-data (unwrap! (map-get? wills { will-id: will-id }) ERR-WILL-NOT-FOUND))
      (existing-beneficiary (unwrap! (map-get? beneficiaries { will-id: will-id, beneficiary: beneficiary }) ERR-BENEFICIARY-NOT-FOUND))
      (amendments (default-to { amendment-count: u0, last-amended: u0 } (map-get? will-amendments { will-id: will-id })))
      (amendment-id (+ (get amendment-count amendments) u1))
    )
    (asserts! (is-eq (get creator will-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get executed will-data)) ERR-WILL-ALREADY-EXECUTED)
    (asserts! (not (get claimed existing-beneficiary)) ERR-WILL-ALREADY-EXECUTED)
    (asserts! (and (> new-percentage u0) (<= new-percentage u100)) ERR-INVALID-AMOUNT)
    (asserts! (< (get amendment-count amendments) u10) ERR-AMENDMENT-LIMIT)
    (map-set beneficiaries
      { will-id: will-id, beneficiary: beneficiary }
      (merge existing-beneficiary { allocation-percentage: new-percentage })
    )
    (map-set amendment-history
      { will-id: will-id, amendment-id: amendment-id }
      {
        amended-by: tx-sender,
        amendment-type: "modify",
        beneficiary: beneficiary,
        old-percentage: (get allocation-percentage existing-beneficiary),
        new-percentage: new-percentage,
        block-height: stacks-block-height
      }
    )
    (map-set will-amendments
      { will-id: will-id }
      { amendment-count: amendment-id, last-amended: stacks-block-height }
    )
    (ok true)
  )
)

(define-public (remove-beneficiary (will-id uint) (beneficiary principal))
  (let
    (
      (will-data (unwrap! (map-get? wills { will-id: will-id }) ERR-WILL-NOT-FOUND))
      (existing-beneficiary (unwrap! (map-get? beneficiaries { will-id: will-id, beneficiary: beneficiary }) ERR-BENEFICIARY-NOT-FOUND))
      (amendments (default-to { amendment-count: u0, last-amended: u0 } (map-get? will-amendments { will-id: will-id })))
      (amendment-id (+ (get amendment-count amendments) u1))
    )
    (asserts! (is-eq (get creator will-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get executed will-data)) ERR-WILL-ALREADY-EXECUTED)
    (asserts! (not (get claimed existing-beneficiary)) ERR-WILL-ALREADY-EXECUTED)
    (asserts! (< (get amendment-count amendments) u10) ERR-AMENDMENT-LIMIT)
    (map-delete beneficiaries { will-id: will-id, beneficiary: beneficiary })
    (map-set amendment-history
      { will-id: will-id, amendment-id: amendment-id }
      {
        amended-by: tx-sender,
        amendment-type: "remove",
        beneficiary: beneficiary,
        old-percentage: (get allocation-percentage existing-beneficiary),
        new-percentage: u0,
        block-height: stacks-block-height
      }
    )
    (map-set will-amendments
      { will-id: will-id }
      { amendment-count: amendment-id, last-amended: stacks-block-height }
    )
    (ok true)
  )
)

(define-read-only (get-amendment-count (will-id uint))
  (default-to { amendment-count: u0, last-amended: u0 } (map-get? will-amendments { will-id: will-id }))
)

(define-read-only (get-amendment-history (will-id uint) (amendment-id uint))
  (map-get? amendment-history { will-id: will-id, amendment-id: amendment-id })
)
