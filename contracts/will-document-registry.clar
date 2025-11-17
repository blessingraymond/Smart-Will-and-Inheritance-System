(define-constant ERR-WILL-NOT-FOUND (err u501))
(define-constant ERR-NOT-AUTHORIZED (err u502))
(define-constant ERR-ALREADY-EXECUTED (err u503))
(define-constant ERR-FINALIZED (err u504))

(define-map doc-meta
  { will-id: uint }
  { latest: uint, finalized: bool }
)

(define-map doc-versions
  { will-id: uint, version: uint }
  { 
    hash: (buff 32), 
    uri: (optional (string-utf8 128)), 
    added-by: principal, 
    added-at: uint 
  }
)

(define-public (set-document 
  (will-id uint) 
  (doc-hash (buff 32)) 
  (uri (optional (string-utf8 128))))
  (let
    (
      (will-data (unwrap! (contract-call? .Smart-Will-and-Inheritance-System get-will will-id) ERR-WILL-NOT-FOUND))
      (meta (default-to { latest: u0, finalized: false } (map-get? doc-meta { will-id: will-id })))
      (ver (+ (get latest meta) u1))
    )
    (asserts! (is-eq (get creator will-data) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (not (get executed will-data)) ERR-ALREADY-EXECUTED)
    (asserts! (not (get finalized meta)) ERR-FINALIZED)
    (map-set doc-versions 
      { will-id: will-id, version: ver } 
      { 
        hash: doc-hash, 
        uri: uri, 
        added-by: tx-sender, 
        added-at: stacks-block-height 
      }
    )
    (map-set doc-meta 
      { will-id: will-id } 
      { latest: ver, finalized: false }
    )
    (ok ver)
  )
)

(define-public (finalize-docs (will-id uint))
  (let
    (
      (will-data (unwrap! (contract-call? .Smart-Will-and-Inheritance-System get-will will-id) ERR-WILL-NOT-FOUND))
      (meta (default-to { latest: u0, finalized: false } (map-get? doc-meta { will-id: will-id })))
    )
    (asserts! (is-eq (get creator will-data) tx-sender) ERR-NOT-AUTHORIZED)
    (map-set doc-meta 
      { will-id: will-id } 
      (merge meta { finalized: true })
    )
    (ok true)
  )
)

(define-read-only (get-doc-meta (will-id uint))
  (map-get? doc-meta { will-id: will-id })
)

(define-read-only (get-doc (will-id uint) (version uint))
  (map-get? doc-versions { will-id: will-id, version: version })
)

(define-read-only (get-latest-doc (will-id uint))
  (match (map-get? doc-meta { will-id: will-id })
    meta (map-get? doc-versions { will-id: will-id, version: (get latest meta) })
    none
  )
)
