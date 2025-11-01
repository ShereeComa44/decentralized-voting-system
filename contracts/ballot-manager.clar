;; Ballot Manager Contract
;; Creates voting ballots, manages registration, and processes encrypted votes

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-ballot-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-registered (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-ballot-not-active (err u105))
(define-constant err-ballot-ended (err u106))
(define-constant err-invalid-option (err u107))
(define-constant err-not-ballot-owner (err u108))
(define-constant err-ballot-not-ended (err u109))

;; Ballot status constants
(define-constant status-pending u1)
(define-constant status-active u2)
(define-constant status-ended u3)
(define-constant status-finalized u4)

;; Data Variables
(define-data-var ballot-id-nonce uint u0)
(define-data-var total-ballots-created uint u0)

;; Data Maps
(define-map ballots
  { ballot-id: uint }
  {
    creator: principal,
    title: (string-ascii 200),
    description: (string-ascii 500),
    options-count: uint,
    status: uint,
    created-at: uint,
    start-time: uint,
    end-time: uint,
    total-votes: uint,
    registration-required: bool
  }
)

(define-map ballot-options
  { ballot-id: uint, option-id: uint }
  {
    option-text: (string-ascii 200),
    vote-count: uint
  }
)

(define-map voter-registration
  { ballot-id: uint, voter: principal }
  { registered: bool, voted: bool, registration-time: uint }
)

(define-map votes
  { ballot-id: uint, voter: principal }
  {
    option-id: uint,
    vote-time: uint,
    encrypted-vote: (optional (string-ascii 500))
  }
)

(define-map ballot-results
  { ballot-id: uint }
  {
    finalized: bool,
    winning-option: uint,
    finalized-at: uint,
    total-registered-voters: uint
  }
)

(define-map voter-count
  { ballot-id: uint }
  { count: uint }
)

;; Private Functions
(define-private (is-ballot-owner (ballot-id uint) (caller principal))
  (match (map-get? ballots { ballot-id: ballot-id })
    ballot (is-eq (get creator ballot) caller)
    false
  )
)

(define-private (is-voter-registered (ballot-id uint) (voter principal))
  (default-to false
    (get registered (map-get? voter-registration { ballot-id: ballot-id, voter: voter }))
  )
)

(define-private (has-voted (ballot-id uint) (voter principal))
  (default-to false
    (get voted (map-get? voter-registration { ballot-id: ballot-id, voter: voter }))
  )
)

(define-private (increment-ballot-id)
  (let ((current-id (var-get ballot-id-nonce)))
    (var-set ballot-id-nonce (+ current-id u1))
    current-id
  )
)

(define-private (get-voter-count (ballot-id uint))
  (default-to u0
    (get count (map-get? voter-count { ballot-id: ballot-id }))
  )
)

(define-private (increment-voter-count (ballot-id uint))
  (let ((current-count (get-voter-count ballot-id)))
    (map-set voter-count
      { ballot-id: ballot-id }
      { count: (+ current-count u1) }
    )
    (+ current-count u1)
  )
)

;; Public Functions

;; Create a new ballot
(define-public (create-ballot
    (title (string-ascii 200))
    (description (string-ascii 500))
    (options-count uint)
    (start-time uint)
    (end-time uint)
    (registration-required bool)
  )
  (let
    (
      (new-ballot-id (increment-ballot-id))
    )
    (asserts! (> options-count u1) err-invalid-option)
    (asserts! (> end-time start-time) err-ballot-not-active)
    
    (map-set ballots
      { ballot-id: new-ballot-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        options-count: options-count,
        status: status-pending,
        created-at: stacks-block-height,
        start-time: start-time,
        end-time: end-time,
        total-votes: u0,
        registration-required: registration-required
      }
    )
    
    (map-set voter-count { ballot-id: new-ballot-id } { count: u0 })
    (var-set total-ballots-created (+ (var-get total-ballots-created) u1))
    (ok new-ballot-id)
  )
)

;; Add option to ballot
(define-public (add-ballot-option
    (ballot-id uint)
    (option-id uint)
    (option-text (string-ascii 200))
  )
  (let
    (
      (ballot (unwrap! (map-get? ballots { ballot-id: ballot-id }) err-ballot-not-found))
    )
    (asserts! (is-ballot-owner ballot-id tx-sender) err-not-ballot-owner)
    (asserts! (is-eq (get status ballot) status-pending) err-ballot-not-active)
    (asserts! (< option-id (get options-count ballot)) err-invalid-option)
    
    (map-set ballot-options
      { ballot-id: ballot-id, option-id: option-id }
      {
        option-text: option-text,
        vote-count: u0
      }
    )
    (ok true)
  )
)

;; Activate ballot
(define-public (activate-ballot (ballot-id uint))
  (let
    (
      (ballot (unwrap! (map-get? ballots { ballot-id: ballot-id }) err-ballot-not-found))
    )
    (asserts! (is-ballot-owner ballot-id tx-sender) err-not-ballot-owner)
    (asserts! (is-eq (get status ballot) status-pending) err-ballot-not-active)
    
    (map-set ballots
      { ballot-id: ballot-id }
      (merge ballot { status: status-active })
    )
    (ok true)
  )
)

;; Register voter
(define-public (register-voter (ballot-id uint))
  (let
    (
      (ballot (unwrap! (map-get? ballots { ballot-id: ballot-id }) err-ballot-not-found))
    )
    (asserts! (get registration-required ballot) err-not-authorized)
    (asserts! (not (is-voter-registered ballot-id tx-sender)) err-already-registered)
    
    (map-set voter-registration
      { ballot-id: ballot-id, voter: tx-sender }
      {
        registered: true,
        voted: false,
        registration-time: stacks-block-height
      }
    )
    (increment-voter-count ballot-id)
    (ok true)
  )
)

;; Cast vote
(define-public (cast-vote
    (ballot-id uint)
    (option-id uint)
    (encrypted-vote (optional (string-ascii 500)))
  )
  (let
    (
      (ballot (unwrap! (map-get? ballots { ballot-id: ballot-id }) err-ballot-not-found))
      (ballot-option (unwrap! (map-get? ballot-options { ballot-id: ballot-id, option-id: option-id }) err-invalid-option))
      (current-vote-count (get vote-count ballot-option))
    )
    (asserts! (is-eq (get status ballot) status-active) err-ballot-not-active)
    (asserts! (>= stacks-block-height (get start-time ballot)) err-ballot-not-active)
    (asserts! (<= stacks-block-height (get end-time ballot)) err-ballot-ended)
    
    (if (get registration-required ballot)
      (asserts! (is-voter-registered ballot-id tx-sender) err-not-registered)
      true
    )
    
    (asserts! (not (has-voted ballot-id tx-sender)) err-already-voted)
    (asserts! (< option-id (get options-count ballot)) err-invalid-option)
    
    (map-set votes
      { ballot-id: ballot-id, voter: tx-sender }
      {
        option-id: option-id,
        vote-time: stacks-block-height,
        encrypted-vote: encrypted-vote
      }
    )
    
    (map-set voter-registration
      { ballot-id: ballot-id, voter: tx-sender }
      (merge
        (default-to
          { registered: false, voted: true, registration-time: u0 }
          (map-get? voter-registration { ballot-id: ballot-id, voter: tx-sender })
        )
        { voted: true }
      )
    )
    
    (map-set ballot-options
      { ballot-id: ballot-id, option-id: option-id }
      { option-text: (get option-text ballot-option), vote-count: (+ current-vote-count u1) }
    )
    
    (map-set ballots
      { ballot-id: ballot-id }
      (merge ballot { total-votes: (+ (get total-votes ballot) u1) })
    )
    (ok true)
  )
)

;; End ballot
(define-public (end-ballot (ballot-id uint))
  (let
    (
      (ballot (unwrap! (map-get? ballots { ballot-id: ballot-id }) err-ballot-not-found))
    )
    (asserts! (is-ballot-owner ballot-id tx-sender) err-not-ballot-owner)
    (asserts! (is-eq (get status ballot) status-active) err-ballot-not-active)
    
    (map-set ballots
      { ballot-id: ballot-id }
      (merge ballot { status: status-ended })
    )
    (ok true)
  )
)

;; Finalize results
(define-public (finalize-results (ballot-id uint) (winning-option uint))
  (let
    (
      (ballot (unwrap! (map-get? ballots { ballot-id: ballot-id }) err-ballot-not-found))
    )
    (asserts! (is-ballot-owner ballot-id tx-sender) err-not-ballot-owner)
    (asserts! (is-eq (get status ballot) status-ended) err-ballot-not-ended)
    (asserts! (< winning-option (get options-count ballot)) err-invalid-option)
    
    (map-set ballot-results
      { ballot-id: ballot-id }
      {
        finalized: true,
        winning-option: winning-option,
        finalized-at: stacks-block-height,
        total-registered-voters: (get-voter-count ballot-id)
      }
    )
    
    (map-set ballots
      { ballot-id: ballot-id }
      (merge ballot { status: status-finalized })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get ballot information
(define-read-only (get-ballot (ballot-id uint))
  (map-get? ballots { ballot-id: ballot-id })
)

;; Get ballot option
(define-read-only (get-ballot-option (ballot-id uint) (option-id uint))
  (map-get? ballot-options { ballot-id: ballot-id, option-id: option-id })
)

;; Get voter registration status
(define-read-only (get-voter-registration (ballot-id uint) (voter principal))
  (map-get? voter-registration { ballot-id: ballot-id, voter: voter })
)

;; Get vote
(define-read-only (get-vote (ballot-id uint) (voter principal))
  (map-get? votes { ballot-id: ballot-id, voter: voter })
)

;; Get ballot results
(define-read-only (get-ballot-results (ballot-id uint))
  (map-get? ballot-results { ballot-id: ballot-id })
)

;; Get total registered voters
(define-read-only (get-total-registered-voters (ballot-id uint))
  (ok (get-voter-count ballot-id))
)

;; Get total ballots created
(define-read-only (get-total-ballots-created)
  (ok (var-get total-ballots-created))
)

;; Get current ballot ID
(define-read-only (get-current-ballot-id)
  (ok (var-get ballot-id-nonce))
)

;; Check if voter has voted
(define-read-only (check-has-voted (ballot-id uint) (voter principal))
  (ok (has-voted ballot-id voter))
)

;; Check if voter is registered
(define-read-only (check-is-registered (ballot-id uint) (voter principal))
  (ok (is-voter-registered ballot-id voter))
)

;; title: ballot-manager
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

