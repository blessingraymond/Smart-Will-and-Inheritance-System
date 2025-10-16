(define-constant ERR-WILL-NOT-FOUND (err u201))
(define-constant ERR-NOT-AUTHORIZED (err u202))
(define-constant ERR-ALREADY-VERIFIED (err u203))
(define-constant ERR-INVALID-VERIFICATION (err u204))

(define-map will-health-status
  { will-id: uint }
  {
    last-verified: uint,
    verification-count: uint,
    health-score: uint,
    beneficiary-confirmations: uint,
    creator-active: bool
  }
)

(define-map beneficiary-verification
  { will-id: uint, beneficiary: principal }
  {
    confirmed-awareness: bool,
    last-check: uint,
    verification-signature: (buff 65)
  }
)

(define-map verification-events
  { will-id: uint, event-id: uint }
  {
    verifier: principal,
    verification-type: (string-ascii 20),
    block-height: uint,
    health-impact: uint
  }
)

(define-data-var next-event-id uint u1)

(define-public (verify-will-health (will-id uint))
  (let
    (
      (will-data (unwrap! (contract-call? .Smart-Will-and-Inheritance-System get-will will-id) ERR-WILL-NOT-FOUND))
      (current-health (default-to { last-verified: u0, verification-count: u0, health-score: u100, beneficiary-confirmations: u0, creator-active: true } 
                      (map-get? will-health-status { will-id: will-id })))
      (event-id (var-get next-event-id))
    )
    (map-set will-health-status
      { will-id: will-id }
      {
        last-verified: stacks-block-height,
        verification-count: (+ (get verification-count current-health) u1),
        health-score: (calculate-health-score will-id),
        beneficiary-confirmations: (get beneficiary-confirmations current-health),
        creator-active: true
      }
    )
    (map-set verification-events
      { will-id: will-id, event-id: event-id }
      {
        verifier: tx-sender,
        verification-type: "health-check",
        block-height: stacks-block-height,
        health-impact: u10
      }
    )
    (var-set next-event-id (+ event-id u1))
    (ok true)
  )
)

(define-public (confirm-beneficiary-awareness (will-id uint))
  (let
    (
      (beneficiary-data (unwrap! (contract-call? .Smart-Will-and-Inheritance-System get-beneficiary will-id tx-sender) ERR-NOT-AUTHORIZED))
      (current-health (default-to { last-verified: u0, verification-count: u0, health-score: u100, beneficiary-confirmations: u0, creator-active: true } 
                      (map-get? will-health-status { will-id: will-id })))
      (event-id (var-get next-event-id))
    )
    (map-set beneficiary-verification
      { will-id: will-id, beneficiary: tx-sender }
      {
        confirmed-awareness: true,
        last-check: stacks-block-height,
        verification-signature: 0x00
      }
    )
    (map-set will-health-status
      { will-id: will-id }
      (merge current-health { beneficiary-confirmations: (+ (get beneficiary-confirmations current-health) u1) })
    )
    (map-set verification-events
      { will-id: will-id, event-id: event-id }
      {
        verifier: tx-sender,
        verification-type: "beneficiary-confirm",
        block-height: stacks-block-height,
        health-impact: u15
      }
    )
    (var-set next-event-id (+ event-id u1))
    (ok true)
  )
)

(define-private (calculate-health-score (will-id uint))
  (let
    (
      (health-data (default-to { last-verified: u0, verification-count: u0, health-score: u100, beneficiary-confirmations: u0, creator-active: true } 
                   (map-get? will-health-status { will-id: will-id })))
      (blocks-since-verification (- stacks-block-height (get last-verified health-data)))
      (base-score u100)
    )
    (if (> blocks-since-verification u1000)
      (- base-score u20)
      (if (> blocks-since-verification u500)
        (- base-score u10)
        base-score
      )
    )
  )
)

(define-read-only (get-will-health (will-id uint))
  (map-get? will-health-status { will-id: will-id })
)

(define-read-only (get-beneficiary-verification (will-id uint) (beneficiary principal))
  (map-get? beneficiary-verification { will-id: will-id, beneficiary: beneficiary })
)

(define-read-only (get-verification-event (will-id uint) (event-id uint))
  (map-get? verification-events { will-id: will-id, event-id: event-id })
)

(define-read-only (get-comprehensive-will-status (will-id uint))
  (let
    (
      (health-data (map-get? will-health-status { will-id: will-id }))
      (can-execute (contract-call? .Smart-Will-and-Inheritance-System can-execute-will will-id))
    )
    {
      health-status: health-data,
      executable: can-execute,
      current-block: stacks-block-height
    }
  )
)
