;; title: CivicChain
;; version: 1.0.0
;; summary: Decentralized governance protocol for municipal voting and local referendum execution
;; description: This contract enables transparent municipal governance through on-chain voting,
;;              referendum creation, and automated proposal execution.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-voting-closed (err u103))
(define-constant err-voting-active (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-params (err u106))
(define-constant err-not-enough-votes (err u107))

;; Voting periods in blocks (approximately 1 week at 10 min/block)
(define-constant voting-period u1008)

;; data vars
;;
(define-data-var proposal-nonce uint u0)
(define-data-var min-votes-required uint u10)

;; data maps
;;

;; Proposal structure
(define-map proposals
    uint
    {
        title: (string-ascii 100),
        description: (string-utf8 500),
        proposer: principal,
        start-block: uint,
        end-block: uint,
        yes-votes: uint,
        no-votes: uint,
        executed: bool,
        cancelled: bool
    }
)

;; Track who has voted on each proposal
(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, block-height: uint}
)

;; Authorized voters (municipalities can control who can vote)
(define-map authorized-voters
    principal
    bool
)

;; Municipality admins who can authorize voters
(define-map admins
    principal
    bool
)

;; public functions
;;

;; Initialize contract owner as admin
(map-set admins contract-owner true)

;; Admin function: Add a new admin
(define-public (add-admin (new-admin principal))
    (begin
        (asserts! (is-admin tx-sender) err-unauthorized)
        (ok (map-set admins new-admin true))
    )
)

;; Admin function: Remove an admin
(define-public (remove-admin (admin principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set admins admin false))
    )
)

;; Admin function: Authorize a voter
(define-public (authorize-voter (voter principal))
    (begin
        (asserts! (is-admin tx-sender) err-unauthorized)
        (ok (map-set authorized-voters voter true))
    )
)

;; Admin function: Revoke voter authorization
(define-public (revoke-voter (voter principal))
    (begin
        (asserts! (is-admin tx-sender) err-unauthorized)
        (ok (map-set authorized-voters voter false))
    )
)

;; Admin function: Set minimum votes required for proposal execution
(define-public (set-min-votes (new-min uint))
    (begin
        (asserts! (is-admin tx-sender) err-unauthorized)
        (ok (var-set min-votes-required new-min))
    )
)

;; Create a new referendum/proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-utf8 500)))
    (let
        (
            (proposal-id (var-get proposal-nonce))
            (start-block stacks-block-height)
            (end-block (+ stacks-block-height voting-period))
        )
        (asserts! (is-authorized-voter tx-sender) err-unauthorized)
        (asserts! (> (len title) u0) err-invalid-params)
        (asserts! (> (len description) u0) err-invalid-params)

        (map-set proposals proposal-id {
            title: title,
            description: description,
            proposer: tx-sender,
            start-block: start-block,
            end-block: end-block,
            yes-votes: u0,
            no-votes: u0,
            executed: false,
            cancelled: false
        })

        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (vote-yes bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (voter tx-sender)
        )
        (asserts! (is-authorized-voter voter) err-unauthorized)
        (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: voter})) err-already-voted)
        (asserts! (>= stacks-block-height (get start-block proposal)) err-voting-closed)
        (asserts! (< stacks-block-height (get end-block proposal)) err-voting-closed)
        (asserts! (not (get cancelled proposal)) err-voting-closed)

        ;; Record the vote
        (map-set votes {proposal-id: proposal-id, voter: voter} {vote: vote-yes, block-height: stacks-block-height})

        ;; Update vote count
        (if vote-yes
            (map-set proposals proposal-id (merge proposal {yes-votes: (+ (get yes-votes proposal) u1)}))
            (map-set proposals proposal-id (merge proposal {no-votes: (+ (get no-votes proposal) u1)}))
        )

        (ok true)
    )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
        )
        (asserts! (>= stacks-block-height (get end-block proposal)) err-voting-active)
        (asserts! (not (get executed proposal)) err-invalid-params)
        (asserts! (not (get cancelled proposal)) err-voting-closed)
        (asserts! (>= total-votes (var-get min-votes-required)) err-not-enough-votes)
        (asserts! (> (get yes-votes proposal) (get no-votes proposal)) err-not-enough-votes)

        ;; Mark as executed
        (map-set proposals proposal-id (merge proposal {executed: true}))

        (ok true)
    )
)

;; Admin function: Cancel a proposal
(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        (asserts! (is-admin tx-sender) err-unauthorized)
        (asserts! (not (get executed proposal)) err-invalid-params)

        (map-set proposals proposal-id (merge proposal {cancelled: true}))
        (ok true)
    )
)

;; read only functions
;;

;; Check if an address is an admin
(define-read-only (is-admin (address principal))
    (default-to false (map-get? admins address))
)

;; Check if an address is an authorized voter
(define-read-only (is-authorized-voter (address principal))
    (default-to false (map-get? authorized-voters address))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote details for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Check if a voter has already voted on a proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

;; Get current proposal nonce (total proposals created)
(define-read-only (get-proposal-count)
    (ok (var-get proposal-nonce))
)

;; Get minimum votes required
(define-read-only (get-min-votes-required)
    (ok (var-get min-votes-required))
)

;; Check if proposal has passed
(define-read-only (has-proposal-passed (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let
            (
                (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
                (voting-ended (>= stacks-block-height (get end-block proposal)))
            )
            (ok (and
                voting-ended
                (not (get cancelled proposal))
                (>= total-votes (var-get min-votes-required))
                (> (get yes-votes proposal) (get no-votes proposal))
            ))
        )
        err-not-found
    )
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (ok {
            active: (and
                (>= stacks-block-height (get start-block proposal))
                (< stacks-block-height (get end-block proposal))
                (not (get cancelled proposal))
            ),
            ended: (>= stacks-block-height (get end-block proposal)),
            executed: (get executed proposal),
            cancelled: (get cancelled proposal),
            yes-votes: (get yes-votes proposal),
            no-votes: (get no-votes proposal)
        })
        err-not-found
    )
)

;; private functions
;;
