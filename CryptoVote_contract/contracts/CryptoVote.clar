
;; title: CryptoVote
;; version: 1.0.0
;; summary: Token-weighted governance platform for DeFi protocols and blockchain networks
;; description: A smart contract that enables token holders to create proposals and vote on them
;;              with their voting power proportional to their token holdings.

;; traits
;;

;; token definitions
;; Define the governance token with standard SIP-010 trait
(define-fungible-token governance-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-ended (err u103))
(define-constant err-proposal-not-ended (err u104))
(define-constant err-insufficient-tokens (err u105))
(define-constant err-invalid-proposal (err u106))
(define-constant err-proposal-already-executed (err u107))

;; data vars
;;
(define-data-var proposal-count uint u0)
(define-data-var total-supply uint u1000000) ;; 1 million governance tokens
(define-data-var voting-period uint u1440) ;; 1440 blocks (~10 days assuming 10 min blocks)
(define-data-var min-proposal-threshold uint u10000) ;; Minimum tokens required to create proposal

;; data maps
;;
;; Proposal structure
(define-map proposals
  { proposal-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposer: principal,
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    proposal-data: (optional (string-ascii 200)) ;; Additional data for execution
  }
)

;; Track user votes for each proposal
(define-map user-votes
  { proposal-id: uint, voter: principal }
  { voted: bool, vote-weight: uint, vote-choice: bool } ;; true for yes, false for no
)

;; Track token balances
(define-map token-balances
  { holder: principal }
  { balance: uint }
)

;; public functions
;;

;; Initialize the contract with initial token distribution
(define-public (initialize (initial-holders (list 50 { holder: principal, amount: uint })))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (distribute-initial-tokens initial-holders))
    (ok true)
  )
)

;; Create a new governance proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (proposal-data (optional (string-ascii 200))))
  (let
    (
      (proposer-balance (default-to u0 (get balance (map-get? token-balances { holder: tx-sender }))))
      (new-proposal-id (+ (var-get proposal-count) u1))
      (end-block (+ block-height (var-get voting-period)))
    )
    (asserts! (>= proposer-balance (var-get min-proposal-threshold)) err-insufficient-tokens)
    (map-set proposals
      { proposal-id: new-proposal-id }
      {
        title: title,
        description: description,
        proposer: tx-sender,
        start-block: block-height,
        end-block: end-block,
        votes-for: u0,
        votes-against: u0,
        executed: false,
        proposal-data: proposal-data
      }
    )
    (var-set proposal-count new-proposal-id)
    (ok new-proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-choice bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (voter-balance (default-to u0 (get balance (map-get? token-balances { holder: tx-sender }))))
      (existing-vote (map-get? user-votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (<= block-height (get end-block proposal)) err-proposal-ended)
    (asserts! (> voter-balance u0) err-insufficient-tokens)

    ;; Record the vote
    (map-set user-votes
      { proposal-id: proposal-id, voter: tx-sender }
      { voted: true, vote-weight: voter-balance, vote-choice: vote-choice }
    )

    ;; Update proposal vote counts
    (if vote-choice
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-for: (+ (get votes-for proposal) voter-balance) })
      )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-against: (+ (get votes-against proposal) voter-balance) })
      )
    )
    (ok true)
  )
)

;; Execute a proposal (can be called by anyone after voting period ends)
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
    )
    (asserts! (> block-height (get end-block proposal)) err-proposal-not-ended)
    (asserts! (not (get executed proposal)) err-proposal-already-executed)
    (asserts! (> (get votes-for proposal) (get votes-against proposal)) err-invalid-proposal)

    ;; Mark proposal as executed
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { executed: true })
    )
    (ok true)
  )
)

;; Transfer governance tokens between users
(define-public (transfer (amount uint) (recipient principal))
  (let
    (
      (sender-balance (default-to u0 (get balance (map-get? token-balances { holder: tx-sender }))))
    )
    (asserts! (>= sender-balance amount) err-insufficient-tokens)
    (try! (ft-transfer? governance-token amount tx-sender recipient))

    ;; Update balances in our tracking map
    (map-set token-balances
      { holder: tx-sender }
      { balance: (- sender-balance amount) }
    )
    (map-set token-balances
      { holder: recipient }
      { balance: (+ (default-to u0 (get balance (map-get? token-balances { holder: recipient }))) amount) }
    )
    (ok true)
  )
)

;; Admin function to mint new governance tokens
(define-public (mint-tokens (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (try! (ft-mint? governance-token amount recipient))
    (map-set token-balances
      { holder: recipient }
      { balance: (+ (default-to u0 (get balance (map-get? token-balances { holder: recipient }))) amount) }
    )
    (var-set total-supply (+ (var-get total-supply) amount))
    (ok true)
  )
)

;; Admin function to update voting parameters
(define-public (update-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set voting-period new-period)
    (ok true)
  )
)

(define-public (update-min-proposal-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set min-proposal-threshold new-threshold)
    (ok true)
  )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get user's vote on a proposal
(define-read-only (get-user-vote (proposal-id uint) (voter principal))
  (map-get? user-votes { proposal-id: proposal-id, voter: voter })
)

;; Get user's token balance
(define-read-only (get-balance (holder principal))
  (default-to u0 (get balance (map-get? token-balances { holder: holder })))
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
  (var-get proposal-count)
)

;; Get current voting period
(define-read-only (get-voting-period)
  (var-get voting-period)
)

;; Get minimum proposal threshold
(define-read-only (get-min-proposal-threshold)
  (var-get min-proposal-threshold)
)

;; Get total token supply
(define-read-only (get-total-supply)
  (var-get total-supply)
)

;; Check if proposal has passed
(define-read-only (has-proposal-passed (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (and
               (> block-height (get end-block proposal))
               (> (get votes-for proposal) (get votes-against proposal)))
    false
  )
)

;; Get proposal voting results
(define-read-only (get-voting-results (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (some {
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
      passed: (and
                (> block-height (get end-block proposal))
                (> (get votes-for proposal) (get votes-against proposal))),
      executed: (get executed proposal)
    })
    none
  )
)

;; private functions
;;

;; Helper function to distribute initial tokens
(define-private (distribute-initial-tokens (holders (list 50 { holder: principal, amount: uint })))
  (fold distribute-to-holder holders (ok true))
)

(define-private (distribute-to-holder
  (holder-data { holder: principal, amount: uint })
  (prev-result (response bool uint)))
  (match prev-result
    success (begin
              (try! (ft-mint? governance-token (get amount holder-data) (get holder holder-data)))
              (map-set token-balances
                { holder: (get holder holder-data) }
                { balance: (get amount holder-data) }
              )
              (ok true)
            )
    error (err error)
  )
)
