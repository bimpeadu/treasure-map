;; Decentralized Treasure Map Contract
;; Hides clues across Bitcoin blocks leading to rewards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-claimed (err u102))
(define-constant err-invalid-solution (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-map-not-active (err u105))

;; Data Variables
(define-data-var map-counter uint u0)

;; Data Maps
;; Stores treasure map metadata
(define-map treasure-maps
  uint
  {
    creator: principal,
    reward-amount: uint,
    target-block-height: uint,
    clue-hash: (buff 32),
    is-active: bool,
    is-claimed: bool,
    winner: (optional principal)
  }
)

;; Stores clues hidden at specific block heights
(define-map block-clues
  { map-id: uint, block-height: uint }
  { clue-text: (string-ascii 256) }
)

;; Tracks which clues a user has discovered
(define-map discovered-clues
  { map-id: uint, user: principal }
  { clues-found: (list 10 uint) }
)

;; Public Functions

;; Create a new treasure map
(define-public (create-treasure-map
    (reward-amount uint)
    (target-block uint)
    (solution-hash (buff 32))
    (clue-blocks (list 10 uint))
    (clue-texts (list 10 (string-ascii 256))))
  (let
    (
      (map-id (+ (var-get map-counter) u1))
    )
    ;; Transfer reward to contract
    (try! (stx-transfer? reward-amount tx-sender (as-contract tx-sender)))

    ;; Store treasure map
    (map-set treasure-maps map-id
      {
        creator: tx-sender,
        reward-amount: reward-amount,
        target-block-height: target-block,
        clue-hash: solution-hash,
        is-active: true,
        is-claimed: false,
        winner: none
      }
    )

    ;; Store clues at specific blocks
    (store-clues map-id clue-blocks clue-texts)

    ;; Increment counter
    (var-set map-counter map-id)

    (ok map-id)
  )
)

;; Discover a clue at current block height
(define-public (discover-clue (map-id uint))
  (let
    (
      (current-block block-height)
      (map-data (unwrap! (map-get? treasure-maps map-id) err-not-found))
      (clue-data (map-get? block-clues { map-id: map-id, block-height: current-block }))
      (user-clues (default-to { clues-found: (list) }
        (map-get? discovered-clues { map-id: map-id, user: tx-sender })))
    )

    ;; Check if map is active
    (asserts! (get is-active map-data) err-map-not-active)

    ;; Check if clue exists at this block
    (asserts! (is-some clue-data) err-not-found)

    ;; Add current block to user's discovered clues
    (map-set discovered-clues
      { map-id: map-id, user: tx-sender }
      { clues-found: (unwrap-panic (as-max-len?
          (append (get clues-found user-clues) current-block) u10)) }
    )

    (ok (unwrap-panic clue-data))
  )
)

;; Submit solution to claim treasure
(define-public (claim-treasure (map-id uint) (solution (string-ascii 256)))
  (let
    (
      (map-data (unwrap! (map-get? treasure-maps map-id) err-not-found))
      (solution-hash (sha256 (unwrap-panic (to-consensus-buff? solution))))
    )

    ;; Verify map is active and not claimed
    (asserts! (get is-active map-data) err-map-not-active)
    (asserts! (not (get is-claimed map-data)) err-already-claimed)

    ;; Verify solution
    (asserts! (is-eq solution-hash (get clue-hash map-data)) err-invalid-solution)

    ;; Mark as claimed
    (map-set treasure-maps map-id
      (merge map-data {
        is-claimed: true,
        is-active: false,
        winner: (some tx-sender)
      })
    )

    ;; Transfer reward to winner
    (try! (as-contract (stx-transfer?
      (get reward-amount map-data)
      tx-sender
      tx-sender)))

    (ok { message: "Treasure claimed!", reward: (get reward-amount map-data) })
  )
)

;; Cancel a treasure map (creator only, if not claimed)
(define-public (cancel-treasure-map (map-id uint))
  (let
    (
      (map-data (unwrap! (map-get? treasure-maps map-id) err-not-found))
    )

    ;; Only creator can cancel
    (asserts! (is-eq tx-sender (get creator map-data)) err-owner-only)

    ;; Can't cancel if already claimed
    (asserts! (not (get is-claimed map-data)) err-already-claimed)

    ;; Mark as inactive
    (map-set treasure-maps map-id
      (merge map-data { is-active: false })
    )

    ;; Refund creator
    (try! (as-contract (stx-transfer?
      (get reward-amount map-data)
      tx-sender
      (get creator map-data))))

    (ok true)
  )
)

;; Read-only Functions

;; Get treasure map details
(define-read-only (get-treasure-map (map-id uint))
  (map-get? treasure-maps map-id)
)

;; Get clue at specific block
(define-read-only (get-clue-at-block (map-id uint) (block-num uint))
  (map-get? block-clues { map-id: map-id, block-height: block-num })
)

;; Get user's discovered clues
(define-read-only (get-discovered-clues (map-id uint) (user principal))
  (default-to { clues-found: (list) }
    (map-get? discovered-clues { map-id: map-id, user: user }))
)

;; Get total number of treasure maps
(define-read-only (get-map-count)
  (var-get map-counter)
)

;; Private Functions

;; Helper to store multiple clues
(define-private (store-clues
    (map-id uint)
    (blocks (list 10 uint))
    (clues (list 10 (string-ascii 256))))
  (begin
    (store-clue-at-index map-id blocks clues u0)
    (store-clue-at-index map-id blocks clues u1)
    (store-clue-at-index map-id blocks clues u2)
    (store-clue-at-index map-id blocks clues u3)
    (store-clue-at-index map-id blocks clues u4)
    (store-clue-at-index map-id blocks clues u5)
    (store-clue-at-index map-id blocks clues u6)
    (store-clue-at-index map-id blocks clues u7)
    (store-clue-at-index map-id blocks clues u8)
    (store-clue-at-index map-id blocks clues u9)
    true
  )
)

;; Store individual clue
(define-private (store-clue-at-index
    (map-id uint)
    (blocks (list 10 uint))
    (clues (list 10 (string-ascii 256)))
    (index uint))
  (match (element-at blocks index)
    block-num
      (match (element-at clues index)
        clue-text
          (map-set block-clues
            { map-id: map-id, block-height: block-num }
            { clue-text: clue-text })
        true)
    true
  )
)
