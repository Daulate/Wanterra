;; Wanterra Smart Contract
;; A contract for posting, managing, and claiming bounties on Stacks

;; Constants
(define-constant sheriff tx-sender)
(define-constant err-sheriff-only (err u200))
(define-constant err-bounty-missing (err u201))
(define-constant err-access-denied (err u202))
(define-constant err-bounty-exists (err u203))
(define-constant err-bounty-claimed (err u204))
(define-constant err-invalid-deadline (err u205))
(define-constant err-bounty-locked (err u206))

;; Data Variables
(define-data-var bounty-ledger uint u0)
(define-data-var saloon-closed bool false)

;; Data Maps
(define-map wanted-posters 
  uint 
  {
    poster: principal,
    target-name: (string-ascii 100),
    crime-details: (string-ascii 500),
    deadline-block: uint,
    bounty-amount: uint,
    claimed: bool,
    hunter: (optional principal),
    posted-at: uint
  }
)

(define-map sheriff-records principal uint)

;; Private Functions
(define-private (is-sheriff)
  (is-eq tx-sender sheriff)
)

(define-private (is-bounty-poster (bounty-id uint))
  (match (map-get? wanted-posters bounty-id)
    bounty-info (is-eq tx-sender (get poster bounty-info))
    false
  )
)

(define-private (advance-bounty-ledger)
  (let ((current-ledger (var-get bounty-ledger)))
    (var-set bounty-ledger (+ current-ledger u1))
    (+ current-ledger u1)
  )
)

(define-private (record-sheriff-activity (lawman principal))
  (let ((current-record (default-to u0 (map-get? sheriff-records lawman))))
    (map-set sheriff-records lawman (+ current-record u1))
  )
)

;; Public Functions

;; Post a new bounty
(define-public (post-bounty (target-name (string-ascii 100)) (crime-details (string-ascii 500)) (deadline-block uint) (bounty-amount uint))
  (let (
    (bounty-id (advance-bounty-ledger))
    (current-block stacks-block-height)
  )
    (asserts! (not (var-get saloon-closed)) (err u888))
    (asserts! (> deadline-block current-block) err-invalid-deadline)
    (asserts! (> bounty-amount u0) (err u207))
    
    (map-set wanted-posters bounty-id
      {
        poster: tx-sender,
        target-name: target-name,
        crime-details: crime-details,
        deadline-block: deadline-block,
        bounty-amount: bounty-amount,
        claimed: false,
        hunter: none,
        posted-at: current-block
      }
    )
    
    (record-sheriff-activity tx-sender)
    (ok bounty-id)
  )
)

;; Claim a bounty when deadline is reached
(define-public (claim-bounty (bounty-id uint))
  (let (
    (bounty-info (unwrap! (map-get? wanted-posters bounty-id) err-bounty-missing))
    (current-block stacks-block-height)
  )
    (asserts! (not (var-get saloon-closed)) (err u888))
    (asserts! (not (get claimed bounty-info)) err-bounty-claimed)
    (asserts! (>= current-block (get deadline-block bounty-info)) err-bounty-locked)
    
    (map-set wanted-posters bounty-id
      (merge bounty-info
        {
          claimed: true,
          hunter: (some tx-sender)
        }
      )
    )
    
    ;; Transfer bounty to the hunter
    (try! (stx-transfer? (get bounty-amount bounty-info) (get poster bounty-info) tx-sender))
    
    (ok true)
  )
)

;; Modify bounty details (only by poster, before claim)
(define-public (modify-bounty (bounty-id uint) (new-target (string-ascii 100)) (new-details (string-ascii 500)))
  (let (
    (bounty-info (unwrap! (map-get? wanted-posters bounty-id) err-bounty-missing))
  )
    (asserts! (not (var-get saloon-closed)) (err u888))
    (asserts! (is-bounty-poster bounty-id) err-access-denied)
    (asserts! (not (get claimed bounty-info)) err-bounty-claimed)
    
    (map-set wanted-posters bounty-id
      (merge bounty-info
        {
          target-name: new-target,
          crime-details: new-details
        }
      )
    )
    
    (ok true)
  )
)

;; Remove bounty (only by poster, before claim)
(define-public (remove-bounty (bounty-id uint))
  (let (
    (bounty-info (unwrap! (map-get? wanted-posters bounty-id) err-bounty-missing))
  )
    (asserts! (not (var-get saloon-closed)) (err u888))
    (asserts! (is-bounty-poster bounty-id) err-access-denied)
    (asserts! (not (get claimed bounty-info)) err-bounty-claimed)
    
    (map-delete wanted-posters bounty-id)
    (ok true)
  )
)

;; Close saloon (sheriff only)
(define-public (close-saloon)
  (begin
    (asserts! (is-sheriff) err-sheriff-only)
    (var-set saloon-closed true)
    (ok true)
  )
)

;; Reopen saloon (sheriff only)
(define-public (reopen-saloon)
  (begin
    (asserts! (is-sheriff) err-sheriff-only)
    (var-set saloon-closed false)
    (ok true)
  )
)

;; Read-only Functions

;; Get bounty information
(define-read-only (get-bounty-info (bounty-id uint))
  (map-get? wanted-posters bounty-id)
)

;; Get current bounty ledger
(define-read-only (get-bounty-ledger)
  (var-get bounty-ledger)
)

;; Get sheriff activity record
(define-read-only (get-sheriff-record (lawman principal))
  (default-to u0 (map-get? sheriff-records lawman))
)

;; Check if saloon is closed
(define-read-only (is-saloon-closed)
  (var-get saloon-closed)
)

;; Check if bounty can be claimed
(define-read-only (can-claim-bounty (bounty-id uint))
  (match (map-get? wanted-posters bounty-id)
    bounty-info 
    (and 
      (not (get claimed bounty-info))
      (>= stacks-block-height (get deadline-block bounty-info))
    )
    false
  )
)

;; Get sheriff
(define-read-only (get-sheriff)
  sheriff
)

;; Check if user posted bounty
(define-read-only (did-user-post-bounty (bounty-id uint) (lawman principal))
  (match (map-get? wanted-posters bounty-id)
    bounty-info (is-eq lawman (get poster bounty-info))
    false
  )
)