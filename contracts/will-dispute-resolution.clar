(define-constant ERR-WILL-NOT-FOUND (err u301))
(define-constant ERR-NOT-AUTHORIZED (err u302))
(define-constant ERR-DISPUTE-EXISTS (err u303))
(define-constant ERR-DISPUTE-NOT-FOUND (err u304))
(define-constant ERR-VOTING-CLOSED (err u305))
(define-constant ERR-ALREADY-VOTED (err u306))
(define-constant ERR-INSUFFICIENT-STAKE (err u307))

(define-data-var next-dispute-id uint u1)

(define-map active-disputes
  { will-id: uint }
  {
    dispute-id: uint,
    challenger: principal,
    dispute-type: (string-ascii 20),
    created-at: uint,
    voting-deadline: uint,
    stake-amount: uint,
    resolved: bool
  }
)

(define-map dispute-votes
  { dispute-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

(define-map dispute-details
  { dispute-id: uint }
  {
    will-id: uint,
    reason: (string-ascii 100),
    votes-for: uint,
    votes-against: uint,
    total-voters: uint,
    outcome: (optional bool)
  }
)

(define-public (challenge-will-execution (will-id uint) (reason (string-ascii 100)))
  (let
    (
      (will-data (unwrap! (contract-call? .Smart-Will-and-Inheritance-System get-will will-id) ERR-WILL-NOT-FOUND))
      (existing-dispute (map-get? active-disputes { will-id: will-id }))
      (dispute-id (var-get next-dispute-id))
      (stake-required u100000)
    )
    (asserts! (is-none existing-dispute) ERR-DISPUTE-EXISTS)
    (asserts! (not (get executed will-data)) ERR-WILL-NOT-FOUND)
    (asserts! (>= (stx-get-balance tx-sender) stake-required) ERR-INSUFFICIENT-STAKE)
    (try! (stx-transfer? stake-required tx-sender (as-contract tx-sender)))
    (map-set active-disputes
      { will-id: will-id }
      {
        dispute-id: dispute-id,
        challenger: tx-sender,
        dispute-type: "execution-challenge",
        created-at: stacks-block-height,
        voting-deadline: (+ stacks-block-height u144),
        stake-amount: stake-required,
        resolved: false
      }
    )
    (map-set dispute-details
      { dispute-id: dispute-id }
      {
        will-id: will-id,
        reason: reason,
        votes-for: u0,
        votes-against: u0,
        total-voters: u0,
        outcome: none
      }
    )
    (var-set next-dispute-id (+ dispute-id u1))
    (ok dispute-id)
  )
)

(define-public (vote-on-dispute (will-id uint) (support bool))
  (let
    (
      (dispute-data (unwrap! (map-get? active-disputes { will-id: will-id }) ERR-DISPUTE-NOT-FOUND))
      (dispute-id (get dispute-id dispute-data))
      (signer-auth (contract-call? .Smart-Will-and-Inheritance-System is-authorized-signer will-id tx-sender))
      (existing-vote (map-get? dispute-votes { dispute-id: dispute-id, voter: tx-sender }))
      (current-details (unwrap! (map-get? dispute-details { dispute-id: dispute-id }) ERR-DISPUTE-NOT-FOUND))
    )
    (asserts! (get authorized signer-auth) ERR-NOT-AUTHORIZED)
    (asserts! (not (get resolved dispute-data)) ERR-VOTING-CLOSED)
    (asserts! (<= stacks-block-height (get voting-deadline dispute-data)) ERR-VOTING-CLOSED)
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
    (map-set dispute-votes
      { dispute-id: dispute-id, voter: tx-sender }
      { vote: support, voted-at: stacks-block-height }
    )
    (map-set dispute-details
      { dispute-id: dispute-id }
      {
        will-id: will-id,
        reason: (get reason current-details),
        votes-for: (if support (+ (get votes-for current-details) u1) (get votes-for current-details)),
        votes-against: (if support (get votes-against current-details) (+ (get votes-against current-details) u1)),
        total-voters: (+ (get total-voters current-details) u1),
        outcome: none
      }
    )
    (ok true)
  )
)

(define-public (resolve-dispute (will-id uint))
  (let
    (
      (dispute-data (unwrap! (map-get? active-disputes { will-id: will-id }) ERR-DISPUTE-NOT-FOUND))
      (dispute-id (get dispute-id dispute-data))
      (current-dispute-details (unwrap! (map-get? dispute-details { dispute-id: dispute-id }) ERR-DISPUTE-NOT-FOUND))
      (dispute-upheld (> (get votes-for current-dispute-details) (get votes-against current-dispute-details)))
    )
    (asserts! (not (get resolved dispute-data)) ERR-VOTING-CLOSED)
    (asserts! (> stacks-block-height (get voting-deadline dispute-data)) ERR-VOTING-CLOSED)
    (map-set active-disputes
      { will-id: will-id }
      (merge dispute-data { resolved: true })
    )
    (map-set dispute-details
      { dispute-id: dispute-id }
      (merge current-dispute-details { outcome: (some dispute-upheld) })
    )
    (begin
      (if dispute-upheld
        (unwrap-panic (as-contract (stx-transfer? (get stake-amount dispute-data) tx-sender (get challenger dispute-data))))
        true
      )
      (ok dispute-upheld)
    )
  )
)

(define-read-only (get-active-dispute (will-id uint))
  (map-get? active-disputes { will-id: will-id })
)

(define-read-only (get-dispute-details (dispute-id uint))
  (map-get? dispute-details { dispute-id: dispute-id })
)

(define-read-only (has-active-dispute (will-id uint))
  (match (map-get? active-disputes { will-id: will-id })
    dispute-data (not (get resolved dispute-data))
    false
  )
)

(define-read-only (get-vote-status (dispute-id uint) (voter principal))
  (map-get? dispute-votes { dispute-id: dispute-id, voter: voter })
)
