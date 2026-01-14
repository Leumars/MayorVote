;; title: MayorVote
;; version: 1.0.0
;; summary: On-chain voting contract for mayoral campaigns and referendums
;; description: Facilitates mayoral campaign coordination and referendum participation
;;              through transparent ballot mechanics and weighted stakeholder voting.

;; =====================
;; CONSTANTS
;; =====================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-REGISTERED (err u102))
(define-constant ERR-CAMPAIGN-NOT-FOUND (err u103))
(define-constant ERR-REFERENDUM-NOT-FOUND (err u104))
(define-constant ERR-ALREADY-VOTED (err u105))
(define-constant ERR-VOTING-CLOSED (err u106))
(define-constant ERR-VOTING-NOT-STARTED (err u107))
(define-constant ERR-INVALID-CANDIDATE (err u108))
(define-constant ERR-CAMPAIGN-EXISTS (err u109))
(define-constant ERR-REFERENDUM-EXISTS (err u110))
(define-constant ERR-INVALID-WEIGHT (err u111))
(define-constant ERR-INVALID-TIMEFRAME (err u112))

;; Voting status constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-CLOSED u2)

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; =====================
;; DATA VARIABLES
;; =====================

;; Campaign counter
(define-data-var campaign-counter uint u0)

;; Referendum counter
(define-data-var referendum-counter uint u0)

;; =====================
;; DATA MAPS
;; =====================

;; Registered stakeholders with their voting weights
(define-map stakeholders
    principal
    {
        weight: uint,
        registered-at: uint,
        is-active: bool
    }
)

;; Mayoral campaigns
(define-map campaigns
    uint
    {
        title: (string-ascii 100),
        creator: principal,
        start-block: uint,
        end-block: uint,
        status: uint,
        total-votes: uint,
        candidate-count: uint
    }
)

;; Candidates in campaigns
(define-map campaign-candidates
    { campaign-id: uint, candidate-id: uint }
    {
        name: (string-ascii 50),
        address: principal,
        votes: uint
    }
)

;; Track votes cast in campaigns
(define-map campaign-votes
    { campaign-id: uint, voter: principal }
    {
        candidate-id: uint,
        weight: uint,
        voted-at: uint
    }
)

;; Referendums
(define-map referendums
    uint
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        creator: principal,
        start-block: uint,
        end-block: uint,
        status: uint,
        yes-votes: uint,
        no-votes: uint,
        total-weight-yes: uint,
        total-weight-no: uint
    }
)

;; Track votes cast in referendums
(define-map referendum-votes
    { referendum-id: uint, voter: principal }
    {
        vote: bool,
        weight: uint,
        voted-at: uint
    }
)

;; =====================
;; PRIVATE FUNCTIONS
;; =====================

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if stakeholder is registered and active
(define-private (is-active-stakeholder (account principal))
    (match (map-get? stakeholders account)
        stakeholder (get is-active stakeholder)
        false
    )
)

;; Get stakeholder weight
(define-private (get-stakeholder-weight (account principal))
    (match (map-get? stakeholders account)
        stakeholder (get weight stakeholder)
        u0
    )
)

;; Check if voting is currently active for a campaign
(define-private (is-campaign-voting-active (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign (and
            (>= stacks-block-height (get start-block campaign))
            (<= stacks-block-height (get end-block campaign))
            (is-eq (get status campaign) STATUS-ACTIVE)
        )
        false
    )
)

;; Check if voting is currently active for a referendum
(define-private (is-referendum-voting-active (referendum-id uint))
    (match (map-get? referendums referendum-id)
        referendum (and
            (>= stacks-block-height (get start-block referendum))
            (<= stacks-block-height (get end-block referendum))
            (is-eq (get status referendum) STATUS-ACTIVE)
        )
        false
    )
)

;; =====================
;; PUBLIC FUNCTIONS
;; =====================

;; Register a new stakeholder (only owner)
(define-public (register-stakeholder (account principal) (weight uint))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> weight u0) ERR-INVALID-WEIGHT)
        (asserts! (is-none (map-get? stakeholders account)) ERR-ALREADY-REGISTERED)
        (ok (map-set stakeholders account {
            weight: weight,
            registered-at: stacks-block-height,
            is-active: true
        }))
    )
)

;; Update stakeholder weight (only owner)
(define-public (update-stakeholder-weight (account principal) (new-weight uint))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> new-weight u0) ERR-INVALID-WEIGHT)
        (match (map-get? stakeholders account)
            stakeholder (ok (map-set stakeholders account
                (merge stakeholder { weight: new-weight })))
            ERR-NOT-REGISTERED
        )
    )
)

;; Deactivate stakeholder (only owner)
(define-public (deactivate-stakeholder (account principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (match (map-get? stakeholders account)
            stakeholder (ok (map-set stakeholders account
                (merge stakeholder { is-active: false })))
            ERR-NOT-REGISTERED
        )
    )
)

;; Reactivate stakeholder (only owner)
(define-public (reactivate-stakeholder (account principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (match (map-get? stakeholders account)
            stakeholder (ok (map-set stakeholders account
                (merge stakeholder { is-active: true })))
            ERR-NOT-REGISTERED
        )
    )
)

;; Create a new mayoral campaign (only owner)
(define-public (create-campaign
    (title (string-ascii 100))
    (start-block uint)
    (end-block uint))
    (let
        ((campaign-id (var-get campaign-counter)))
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> end-block start-block) ERR-INVALID-TIMEFRAME)
        (asserts! (>= start-block stacks-block-height) ERR-INVALID-TIMEFRAME)
        (map-set campaigns campaign-id {
            title: title,
            creator: tx-sender,
            start-block: start-block,
            end-block: end-block,
            status: STATUS-PENDING,
            total-votes: u0,
            candidate-count: u0
        })
        (var-set campaign-counter (+ campaign-id u1))
        (ok campaign-id)
    )
)

;; Add candidate to campaign (only owner)
(define-public (add-candidate
    (campaign-id uint)
    (name (string-ascii 50))
    (candidate-address principal))
    (match (map-get? campaigns campaign-id)
        campaign
        (begin
            (asserts! (is-owner) ERR-NOT-AUTHORIZED)
            (asserts! (is-eq (get status campaign) STATUS-PENDING) ERR-VOTING-CLOSED)
            (let ((candidate-id (get candidate-count campaign)))
                (map-set campaign-candidates
                    { campaign-id: campaign-id, candidate-id: candidate-id }
                    {
                        name: name,
                        address: candidate-address,
                        votes: u0
                    }
                )
                (map-set campaigns campaign-id
                    (merge campaign { candidate-count: (+ candidate-id u1) }))
                (ok candidate-id)
            )
        )
        ERR-CAMPAIGN-NOT-FOUND
    )
)

;; Activate campaign (only owner)
(define-public (activate-campaign (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign
        (begin
            (asserts! (is-owner) ERR-NOT-AUTHORIZED)
            (asserts! (is-eq (get status campaign) STATUS-PENDING) ERR-VOTING-CLOSED)
            (asserts! (> (get candidate-count campaign) u0) ERR-INVALID-CANDIDATE)
            (ok (map-set campaigns campaign-id
                (merge campaign { status: STATUS-ACTIVE })))
        )
        ERR-CAMPAIGN-NOT-FOUND
    )
)

;; Vote in a campaign
(define-public (vote-campaign (campaign-id uint) (candidate-id uint))
    (let
        (
            (voter tx-sender)
            (weight (get-stakeholder-weight voter))
        )
        (asserts! (is-active-stakeholder voter) ERR-NOT-REGISTERED)
        (asserts! (is-campaign-voting-active campaign-id) ERR-VOTING-CLOSED)
        (asserts! (is-none (map-get? campaign-votes { campaign-id: campaign-id, voter: voter })) ERR-ALREADY-VOTED)
        (match (map-get? campaigns campaign-id)
            campaign
            (begin
                (asserts! (< candidate-id (get candidate-count campaign)) ERR-INVALID-CANDIDATE)
                (match (map-get? campaign-candidates { campaign-id: campaign-id, candidate-id: candidate-id })
                    candidate
                    (begin
                        ;; Record the vote
                        (map-set campaign-votes
                            { campaign-id: campaign-id, voter: voter }
                            {
                                candidate-id: candidate-id,
                                weight: weight,
                                voted-at: stacks-block-height
                            }
                        )
                        ;; Update candidate votes
                        (map-set campaign-candidates
                            { campaign-id: campaign-id, candidate-id: candidate-id }
                            (merge candidate { votes: (+ (get votes candidate) weight) })
                        )
                        ;; Update campaign total votes
                        (map-set campaigns campaign-id
                            (merge campaign { total-votes: (+ (get total-votes campaign) weight) }))
                        (ok true)
                    )
                    ERR-INVALID-CANDIDATE
                )
            )
            ERR-CAMPAIGN-NOT-FOUND
        )
    )
)

;; Close a campaign (only owner)
(define-public (close-campaign (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign
        (begin
            (asserts! (is-owner) ERR-NOT-AUTHORIZED)
            (ok (map-set campaigns campaign-id
                (merge campaign { status: STATUS-CLOSED })))
        )
        ERR-CAMPAIGN-NOT-FOUND
    )
)

;; Create a new referendum (only owner)
(define-public (create-referendum
    (title (string-ascii 100))
    (description (string-ascii 500))
    (start-block uint)
    (end-block uint))
    (let
        ((referendum-id (var-get referendum-counter)))
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> end-block start-block) ERR-INVALID-TIMEFRAME)
        (asserts! (>= start-block stacks-block-height) ERR-INVALID-TIMEFRAME)
        (map-set referendums referendum-id {
            title: title,
            description: description,
            creator: tx-sender,
            start-block: start-block,
            end-block: end-block,
            status: STATUS-ACTIVE,
            yes-votes: u0,
            no-votes: u0,
            total-weight-yes: u0,
            total-weight-no: u0
        })
        (var-set referendum-counter (+ referendum-id u1))
        (ok referendum-id)
    )
)

;; Vote in a referendum
(define-public (vote-referendum (referendum-id uint) (vote-yes bool))
    (let
        (
            (voter tx-sender)
            (weight (get-stakeholder-weight voter))
        )
        (asserts! (is-active-stakeholder voter) ERR-NOT-REGISTERED)
        (asserts! (is-referendum-voting-active referendum-id) ERR-VOTING-CLOSED)
        (asserts! (is-none (map-get? referendum-votes { referendum-id: referendum-id, voter: voter })) ERR-ALREADY-VOTED)
        (match (map-get? referendums referendum-id)
            referendum
            (begin
                ;; Record the vote
                (map-set referendum-votes
                    { referendum-id: referendum-id, voter: voter }
                    {
                        vote: vote-yes,
                        weight: weight,
                        voted-at: stacks-block-height
                    }
                )
                ;; Update referendum vote counts
                (if vote-yes
                    (map-set referendums referendum-id
                        (merge referendum {
                            yes-votes: (+ (get yes-votes referendum) u1),
                            total-weight-yes: (+ (get total-weight-yes referendum) weight)
                        }))
                    (map-set referendums referendum-id
                        (merge referendum {
                            no-votes: (+ (get no-votes referendum) u1),
                            total-weight-no: (+ (get total-weight-no referendum) weight)
                        }))
                )
                (ok true)
            )
            ERR-REFERENDUM-NOT-FOUND
        )
    )
)

;; Close a referendum (only owner)
(define-public (close-referendum (referendum-id uint))
    (match (map-get? referendums referendum-id)
        referendum
        (begin
            (asserts! (is-owner) ERR-NOT-AUTHORIZED)
            (ok (map-set referendums referendum-id
                (merge referendum { status: STATUS-CLOSED })))
        )
        ERR-REFERENDUM-NOT-FOUND
    )
)

;; =====================
;; READ-ONLY FUNCTIONS
;; =====================

;; Get stakeholder info
(define-read-only (get-stakeholder (account principal))
    (map-get? stakeholders account)
)

;; Get campaign details
(define-read-only (get-campaign (campaign-id uint))
    (map-get? campaigns campaign-id)
)

;; Get candidate details
(define-read-only (get-candidate (campaign-id uint) (candidate-id uint))
    (map-get? campaign-candidates { campaign-id: campaign-id, candidate-id: candidate-id })
)

;; Get campaign vote by voter
(define-read-only (get-campaign-vote (campaign-id uint) (voter principal))
    (map-get? campaign-votes { campaign-id: campaign-id, voter: voter })
)

;; Get referendum details
(define-read-only (get-referendum (referendum-id uint))
    (map-get? referendums referendum-id)
)

;; Get referendum vote by voter
(define-read-only (get-referendum-vote (referendum-id uint) (voter principal))
    (map-get? referendum-votes { referendum-id: referendum-id, voter: voter })
)

;; Get total campaigns created
(define-read-only (get-campaign-count)
    (var-get campaign-counter)
)

;; Get total referendums created
(define-read-only (get-referendum-count)
    (var-get referendum-counter)
)

;; Check if address is contract owner
(define-read-only (is-contract-owner (account principal))
    (is-eq account CONTRACT-OWNER)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    CONTRACT-OWNER
)

;; Check voting status for campaign
(define-read-only (get-campaign-voting-status (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign
        (if (< stacks-block-height (get start-block campaign))
            (ok "pending")
            (if (and
                    (>= stacks-block-height (get start-block campaign))
                    (<= stacks-block-height (get end-block campaign))
                    (is-eq (get status campaign) STATUS-ACTIVE))
                (ok "active")
                (ok "closed")
            )
        )
        (err "not-found")
    )
)

;; Check voting status for referendum
(define-read-only (get-referendum-voting-status (referendum-id uint))
    (match (map-get? referendums referendum-id)
        referendum
        (if (< stacks-block-height (get start-block referendum))
            (ok "pending")
            (if (and
                    (>= stacks-block-height (get start-block referendum))
                    (<= stacks-block-height (get end-block referendum))
                    (is-eq (get status referendum) STATUS-ACTIVE))
                (ok "active")
                (ok "closed")
            )
        )
        (err "not-found")
    )
)

;; Get campaign winner (returns candidate with most weighted votes)
(define-read-only (get-campaign-leader (campaign-id uint) (candidate-id uint))
    (match (map-get? campaign-candidates { campaign-id: campaign-id, candidate-id: candidate-id })
        candidate (ok (get votes candidate))
        (err u0)
    )
)

;; Get referendum result
(define-read-only (get-referendum-result (referendum-id uint))
    (match (map-get? referendums referendum-id)
        referendum
        (ok {
            yes-votes: (get yes-votes referendum),
            no-votes: (get no-votes referendum),
            yes-weight: (get total-weight-yes referendum),
            no-weight: (get total-weight-no referendum),
            passed-by-count: (> (get yes-votes referendum) (get no-votes referendum)),
            passed-by-weight: (> (get total-weight-yes referendum) (get total-weight-no referendum))
        })
        ERR-REFERENDUM-NOT-FOUND
    )
)
