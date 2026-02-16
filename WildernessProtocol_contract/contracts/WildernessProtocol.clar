;; title: WildernessProtocol
;; version: 1.0.0
;; summary: Wilderness governance platform for sanctuary zone designation
;; description: A decentralized platform for voting on natural area preservation
;; through stakeholder participation and expert oracle validation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-voting-open (err u106))
(define-constant err-already-voted (err u107))
(define-constant err-not-oracle (err u108))
(define-constant err-insufficient-stake (err u109))

;; Voting thresholds
(define-constant quorum-percentage u50) ;; 50% quorum required
(define-constant approval-threshold u66) ;; 66% approval required

;; Minimum stake required to vote (in microSTX)
(define-constant min-stake u1000000) ;; 1 STX

;; Data Variables
(define-data-var proposal-nonce uint u0)
(define-data-var oracle-nonce uint u0)

;; Data Maps

;; Sanctuary Zone Proposals
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    zone-name: (string-ascii 100),
    zone-description: (string-utf8 500),
    location-coordinates: (string-ascii 100),
    area-size: uint, ;; in hectares
    status: (string-ascii 20), ;; "pending", "voting", "approved", "rejected", "implemented"
    created-at: uint,
    voting-start: uint,
    voting-end: uint,
    votes-for: uint,
    votes-against: uint,
    total-voters: uint,
    oracle-validated: bool,
    oracle-validator: (optional principal)
  }
)

;; Stakeholder Registry
(define-map stakeholders
  { stakeholder: principal }
  {
    registered-at: uint,
    stake-amount: uint,
    is-active: bool,
    votes-cast: uint
  }
)

;; Vote Records
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote: bool, ;; true = for, false = against
    weight: uint,
    voted-at: uint
  }
)

;; Oracle Registry
(define-map oracles
  { oracle: principal }
  {
    registered-at: uint,
    expertise: (string-ascii 100),
    is-active: bool,
    validations-count: uint
  }
)

;; Oracle Validations
(define-map validations
  { proposal-id: uint, oracle: principal }
  {
    approved: bool,
    comments: (string-utf8 500),
    validated-at: uint
  }
)

;; Read-only functions

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-stakeholder (stakeholder principal))
  (map-get? stakeholders { stakeholder: stakeholder })
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-oracle (oracle principal))
  (map-get? oracles { oracle: oracle })
)

(define-read-only (get-validation (proposal-id uint) (oracle principal))
  (map-get? validations { proposal-id: proposal-id, oracle: oracle })
)

(define-read-only (get-proposal-nonce)
  (ok (var-get proposal-nonce))
)

(define-read-only (is-voting-open (proposal-id uint) (current-height uint))
  (match (get-proposal proposal-id)
    proposal (ok (and
      (is-eq (get status proposal) "voting")
      (>= current-height (get voting-start proposal))
      (<= current-height (get voting-end proposal))
    ))
    (err err-not-found)
  )
)

(define-read-only (get-vote-results (proposal-id uint))
  (match (get-proposal proposal-id)
    proposal (ok {
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      total-voters: (get total-voters proposal),
      participation-rate: (if (> (get total-voters proposal) u0)
        (/ (* (get total-voters proposal) u100) (get total-voters proposal))
        u0
      )
    })
    (err err-not-found)
  )
)

;; Public functions

;; Register as a stakeholder
(define-public (register-stakeholder (stake-amount uint))
  (let
    (
      (caller tx-sender)
      (existing-stakeholder (get-stakeholder caller))
    )
    (asserts! (>= stake-amount min-stake) err-insufficient-stake)
    (asserts! (is-none existing-stakeholder) err-already-exists)

    ;; In production, this would actually lock STX tokens
    (ok (map-set stakeholders
      { stakeholder: caller }
      {
        registered-at: stacks-block-height,
        stake-amount: stake-amount,
        is-active: true,
        votes-cast: u0
      }
    ))
  )
)

;; Register as an oracle (expert validator)
(define-public (register-oracle (expertise (string-ascii 100)))
  (let
    (
      (caller tx-sender)
      (existing-oracle (get-oracle caller))
    )
    (asserts! (is-none existing-oracle) err-already-exists)

    (ok (map-set oracles
      { oracle: caller }
      {
        registered-at: stacks-block-height,
        expertise: expertise,
        is-active: true,
        validations-count: u0
      }
    ))
  )
)

;; Create a new sanctuary zone proposal
(define-public (create-proposal
  (zone-name (string-ascii 100))
  (zone-description (string-utf8 500))
  (location-coordinates (string-ascii 100))
  (area-size uint)
  (voting-duration uint))
  (let
    (
      (caller tx-sender)
      (proposal-id (var-get proposal-nonce))
      (stakeholder-data (unwrap! (get-stakeholder caller) err-unauthorized))
    )
    (asserts! (get is-active stakeholder-data) err-unauthorized)

    (map-set proposals
      { proposal-id: proposal-id }
      {
        proposer: caller,
        zone-name: zone-name,
        zone-description: zone-description,
        location-coordinates: location-coordinates,
        area-size: area-size,
        status: "pending",
        created-at: stacks-block-height,
        voting-start: u0,
        voting-end: u0,
        votes-for: u0,
        votes-against: u0,
        total-voters: u0,
        oracle-validated: false,
        oracle-validator: none
      }
    )

    (var-set proposal-nonce (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Oracle validates a proposal
(define-public (validate-proposal
  (proposal-id uint)
  (approved bool)
  (comments (string-utf8 500)))
  (let
    (
      (caller tx-sender)
      (oracle-data (unwrap! (get-oracle caller) err-not-oracle))
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
    )
    (asserts! (get is-active oracle-data) err-not-oracle)
    (asserts! (is-eq (get status proposal) "pending") err-invalid-status)

    ;; Record validation
    (map-set validations
      { proposal-id: proposal-id, oracle: caller }
      {
        approved: approved,
        comments: comments,
        validated-at: stacks-block-height
      }
    )

    ;; Update oracle stats
    (map-set oracles
      { oracle: caller }
      (merge oracle-data { validations-count: (+ (get validations-count oracle-data) u1) })
    )

    ;; Update proposal with oracle validation
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        oracle-validated: true,
        oracle-validator: (some caller)
      })
    )

    (ok true)
  )
)

;; Start voting on a proposal (only contract owner or proposer)
(define-public (start-voting (proposal-id uint) (voting-duration uint))
  (let
    (
      (caller tx-sender)
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
    )
    (asserts! (or (is-eq caller contract-owner) (is-eq caller (get proposer proposal))) err-unauthorized)
    (asserts! (is-eq (get status proposal) "pending") err-invalid-status)
    (asserts! (get oracle-validated proposal) err-unauthorized)

    (ok (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        status: "voting",
        voting-start: stacks-block-height,
        voting-end: (+ stacks-block-height voting-duration)
      })
    ))
  )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-for bool))
  (let
    (
      (caller tx-sender)
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
      (stakeholder-data (unwrap! (get-stakeholder caller) err-unauthorized))
      (existing-vote (get-vote proposal-id caller))
      (vote-weight (get stake-amount stakeholder-data))
    )
    (asserts! (get is-active stakeholder-data) err-unauthorized)
    (asserts! (unwrap! (is-voting-open proposal-id stacks-block-height) err-voting-closed) err-voting-closed)
    (asserts! (is-none existing-vote) err-already-voted)

    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, voter: caller }
      {
        vote: vote-for,
        weight: vote-weight,
        voted-at: stacks-block-height
      }
    )

    ;; Update proposal vote counts
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal {
        votes-for: (if vote-for (+ (get votes-for proposal) vote-weight) (get votes-for proposal)),
        votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) vote-weight)),
        total-voters: (+ (get total-voters proposal) u1)
      })
    )

    ;; Update stakeholder stats
    (map-set stakeholders
      { stakeholder: caller }
      (merge stakeholder-data { votes-cast: (+ (get votes-cast stakeholder-data) u1) })
    )

    (ok true)
  )
)

;; Finalize voting and determine outcome
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (caller tx-sender)
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (votes-for (get votes-for proposal))
      (approval-rate (if (> total-votes u0) (/ (* votes-for u100) total-votes) u0))
    )
    (asserts! (or (is-eq caller contract-owner) (is-eq caller (get proposer proposal))) err-unauthorized)
    (asserts! (is-eq (get status proposal) "voting") err-invalid-status)
    (asserts! (> stacks-block-height (get voting-end proposal)) err-voting-open)

    ;; Determine if proposal passes
    (let
      (
        (new-status (if (>= approval-rate approval-threshold) "approved" "rejected"))
      )
      (ok (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { status: new-status })
      ))
    )
  )
)

;; Mark a proposal as implemented (only contract owner)
(define-public (mark-implemented (proposal-id uint))
  (let
    (
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status proposal) "approved") err-invalid-status)

    (ok (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { status: "implemented" })
    ))
  )
)

;; Deactivate a stakeholder (only contract owner)
(define-public (deactivate-stakeholder (stakeholder principal))
  (let
    (
      (stakeholder-data (unwrap! (get-stakeholder stakeholder) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (ok (map-set stakeholders
      { stakeholder: stakeholder }
      (merge stakeholder-data { is-active: false })
    ))
  )
)

;; Deactivate an oracle (only contract owner)
(define-public (deactivate-oracle (oracle principal))
  (let
    (
      (oracle-data (unwrap! (get-oracle oracle) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (ok (map-set oracles
      { oracle: oracle }
      (merge oracle-data { is-active: false })
    ))
  )
)
