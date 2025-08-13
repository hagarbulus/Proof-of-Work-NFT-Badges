(define-non-fungible-token work-badge uint)

(define-data-var next-badge-id uint u1)
(define-data-var contract-owner principal tx-sender)

(define-map badge-metadata
    uint
    {
        freelancer: principal,
        client: principal,
        work-title: (string-ascii 100),
        work-description: (string-ascii 500),
        completion-date: uint,
        verification-status: (string-ascii 20),
        skill-category: (string-ascii 50),
        difficulty-level: uint,
        payment-amount: uint,
        work-duration: uint,
    }
)

(define-map freelancer-profiles
    principal
    {
        total-badges: uint,
        reputation-score: uint,
        skills: (list 10 (string-ascii 50)),
        join-date: uint,
        verified: bool,
    }
)

(define-map client-profiles
    principal
    {
        total-projects: uint,
        total-spent: uint,
        join-date: uint,
        verified: bool,
    }
)

(define-map work-submissions
    uint
    {
        badge-id: uint,
        submission-hash: (string-ascii 64),
        submission-date: uint,
        client-approved: bool,
        freelancer-confirmed: bool,
    }
)

(define-map badge-transfers
    uint
    {
        from-freelancer: principal,
        to-freelancer: principal,
        transfer-date: uint,
        reason: (string-ascii 200),
    }
)

(define-map leaderboard-entries
    principal
    {
        reputation-score: uint,
        total-badges: uint,
        last-updated: uint,
        rank-position: uint,
    }
)

(define-data-var leaderboard-size uint u0)

(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_BADGE_NOT_FOUND (err u404))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_INVALID_INPUT (err u400))
(define-constant ERR_NOT_VERIFIED (err u403))
(define-constant ERR_ALREADY_APPROVED (err u410))

(define-read-only (get-badge-metadata (badge-id uint))
    (map-get? badge-metadata badge-id)
)

(define-read-only (get-freelancer-profile (freelancer principal))
    (map-get? freelancer-profiles freelancer)
)

(define-read-only (get-client-profile (client principal))
    (map-get? client-profiles client)
)

(define-read-only (get-work-submission (submission-id uint))
    (map-get? work-submissions submission-id)
)

(define-read-only (get-badge-transfer (badge-id uint))
    (map-get? badge-transfers badge-id)
)

(define-read-only (get-next-badge-id)
    (var-get next-badge-id)
)

(define-read-only (get-badge-owner (badge-id uint))
    (nft-get-owner? work-badge badge-id)
)

(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

(define-read-only (get-freelancer-badge-count (freelancer principal))
    (match (get-freelancer-profile freelancer)
        profile (get total-badges profile)
        u0
    )
)

(define-read-only (get-client-project-count (client principal))
    (match (get-client-profile client)
        profile (get total-projects profile)
        u0
    )
)

(define-read-only (get-leaderboard-entry (freelancer principal))
    (map-get? leaderboard-entries freelancer)
)

(define-read-only (get-leaderboard-size)
    (var-get leaderboard-size)
)

(define-read-only (get-top-freelancers (limit uint))
    (let ((total-size (var-get leaderboard-size)))
        (if (> limit total-size)
            total-size
            limit
        )
    )
)

(define-public (register-freelancer (skills (list 10 (string-ascii 50))))
    (let ((current-block stacks-block-height))
        (asserts! (is-none (get-freelancer-profile tx-sender)) ERR_ALREADY_EXISTS)
        (map-set freelancer-profiles tx-sender {
            total-badges: u0,
            reputation-score: u50,
            skills: skills,
            join-date: current-block,
            verified: false,
        })
        (update-leaderboard tx-sender u0 u50)
        (ok true)
    )
)

(define-public (register-client)
    (let ((current-block stacks-block-height))
        (asserts! (is-none (get-client-profile tx-sender)) ERR_ALREADY_EXISTS)
        (map-set client-profiles tx-sender {
            total-projects: u0,
            total-spent: u0,
            join-date: current-block,
            verified: false,
        })
        (ok true)
    )
)

(define-public (create-work-project
        (freelancer principal)
        (work-title (string-ascii 100))
        (work-description (string-ascii 500))
        (skill-category (string-ascii 50))
        (difficulty-level uint)
        (payment-amount uint)
        (work-duration uint)
    )
    (let (
            (current-badge-id (var-get next-badge-id))
            (current-block stacks-block-height)
        )
        (asserts! (is-some (get-client-profile tx-sender)) ERR_NOT_AUTHORIZED)
        (asserts! (is-some (get-freelancer-profile freelancer))
            ERR_NOT_AUTHORIZED
        )
        (asserts! (> (len work-title) u0) ERR_INVALID_INPUT)
        (asserts! (> payment-amount u0) ERR_INVALID_INPUT)
        (asserts! (<= difficulty-level u10) ERR_INVALID_INPUT)

        (map-set badge-metadata current-badge-id {
            freelancer: freelancer,
            client: tx-sender,
            work-title: work-title,
            work-description: work-description,
            completion-date: u0,
            verification-status: "pending",
            skill-category: skill-category,
            difficulty-level: difficulty-level,
            payment-amount: payment-amount,
            work-duration: work-duration,
        })

        (var-set next-badge-id (+ current-badge-id u1))
        (ok current-badge-id)
    )
)

(define-public (submit-work
        (badge-id uint)
        (submission-hash (string-ascii 64))
    )
    (let ((badge-data (unwrap! (get-badge-metadata badge-id) ERR_BADGE_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get freelancer badge-data))
            ERR_NOT_AUTHORIZED
        )
        (asserts! (is-eq (get verification-status badge-data) "pending")
            ERR_ALREADY_APPROVED
        )

        (map-set work-submissions badge-id {
            badge-id: badge-id,
            submission-hash: submission-hash,
            submission-date: stacks-block-height,
            client-approved: false,
            freelancer-confirmed: true,
        })

        (map-set badge-metadata badge-id
            (merge badge-data { verification-status: "submitted" })
        )

        (ok true)
    )
)

(define-public (approve-work (badge-id uint))
    (let (
            (badge-data (unwrap! (get-badge-metadata badge-id) ERR_BADGE_NOT_FOUND))
            (submission-data (unwrap! (get-work-submission badge-id) ERR_BADGE_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (get client badge-data)) ERR_NOT_AUTHORIZED)
        (asserts! (is-eq (get verification-status badge-data) "submitted")
            ERR_INVALID_INPUT
        )

        (map-set work-submissions badge-id
            (merge submission-data { client-approved: true })
        )

        (map-set badge-metadata badge-id
            (merge badge-data {
                verification-status: "approved",
                completion-date: stacks-block-height,
            })
        )

        (unwrap! (nft-mint? work-badge badge-id (get freelancer badge-data))
            ERR_NOT_AUTHORIZED
        )

        (update-freelancer-stats (get freelancer badge-data) badge-data)
        (update-client-stats (get client badge-data)
            (get payment-amount badge-data)
        )

        (ok true)
    )
)

(define-private (update-freelancer-stats
        (freelancer principal)
        (badge-data {
            freelancer: principal,
            client: principal,
            work-title: (string-ascii 100),
            work-description: (string-ascii 500),
            completion-date: uint,
            verification-status: (string-ascii 20),
            skill-category: (string-ascii 50),
            difficulty-level: uint,
            payment-amount: uint,
            work-duration: uint,
        })
    )
    (let ((profile (unwrap! (get-freelancer-profile freelancer) false)))
        (map-set freelancer-profiles freelancer
            (merge profile {
                total-badges: (+ (get total-badges profile) u1),
                reputation-score: (+ (get reputation-score profile)
                    (get difficulty-level badge-data)
                ),
            })
        )
        (update-leaderboard freelancer (+ (get total-badges profile) u1)
            (+ (get reputation-score profile) (get difficulty-level badge-data))
        )
        true
    )
)

(define-private (update-client-stats
        (client principal)
        (payment-amount uint)
    )
    (let ((profile (unwrap! (get-client-profile client) false)))
        (map-set client-profiles client
            (merge profile {
                total-projects: (+ (get total-projects profile) u1),
                total-spent: (+ (get total-spent profile) payment-amount),
            })
        )
        true
    )
)

(define-public (verify-freelancer (freelancer principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (let ((profile (unwrap! (get-freelancer-profile freelancer) ERR_BADGE_NOT_FOUND)))
            (map-set freelancer-profiles freelancer
                (merge profile { verified: true })
            )
            (ok true)
        )
    )
)

(define-public (verify-client (client principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (let ((profile (unwrap! (get-client-profile client) ERR_BADGE_NOT_FOUND)))
            (map-set client-profiles client (merge profile { verified: true }))
            (ok true)
        )
    )
)

(define-public (transfer-badge
        (badge-id uint)
        (new-owner principal)
        (reason (string-ascii 200))
    )
    (let ((current-owner (unwrap! (nft-get-owner? work-badge badge-id) ERR_BADGE_NOT_FOUND)))
        (asserts! (is-eq tx-sender current-owner) ERR_NOT_AUTHORIZED)
        (asserts! (is-some (get-freelancer-profile new-owner)) ERR_NOT_AUTHORIZED)

        (map-set badge-transfers badge-id {
            from-freelancer: current-owner,
            to-freelancer: new-owner,
            transfer-date: stacks-block-height,
            reason: reason,
        })

        (nft-transfer? work-badge badge-id current-owner new-owner)
    )
)

(define-public (reject-work
        (badge-id uint)
        (reason (string-ascii 200))
    )
    (let ((badge-data (unwrap! (get-badge-metadata badge-id) ERR_BADGE_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get client badge-data)) ERR_NOT_AUTHORIZED)
        (asserts! (is-eq (get verification-status badge-data) "submitted")
            ERR_INVALID_INPUT
        )

        (map-set badge-metadata badge-id
            (merge badge-data { verification-status: "rejected" })
        )

        (ok true)
    )
)

(define-public (resubmit-work
        (badge-id uint)
        (submission-hash (string-ascii 64))
    )
    (let ((badge-data (unwrap! (get-badge-metadata badge-id) ERR_BADGE_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get freelancer badge-data))
            ERR_NOT_AUTHORIZED
        )
        (asserts! (is-eq (get verification-status badge-data) "rejected")
            ERR_INVALID_INPUT
        )

        (map-set work-submissions badge-id {
            badge-id: badge-id,
            submission-hash: submission-hash,
            submission-date: stacks-block-height,
            client-approved: false,
            freelancer-confirmed: true,
        })

        (map-set badge-metadata badge-id
            (merge badge-data { verification-status: "resubmitted" })
        )

        (ok true)
    )
)

(define-public (set-contract-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR_NOT_AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

(define-private (update-leaderboard
        (freelancer principal)
        (total-badges uint)
        (reputation-score uint)
    )
    (let (
            (existing-entry (get-leaderboard-entry freelancer))
            (current-size (var-get leaderboard-size))
        )
        (match existing-entry
            entry (map-set leaderboard-entries freelancer {
                reputation-score: reputation-score,
                total-badges: total-badges,
                last-updated: stacks-block-height,
                rank-position: (calculate-rank reputation-score),
            })
            (begin
                (map-set leaderboard-entries freelancer {
                    reputation-score: reputation-score,
                    total-badges: total-badges,
                    last-updated: stacks-block-height,
                    rank-position: (calculate-rank reputation-score),
                })
                (var-set leaderboard-size (+ current-size u1))
            )
        )
        true
    )
)

(define-private (calculate-rank (reputation-score uint))
    (let ((base-rank (/ reputation-score u10)))
        (if (> base-rank u100)
            u100
            (+ base-rank u1)
        )
    )
)

(define-public (get-freelancer-rank (freelancer principal))
    (match (get-leaderboard-entry freelancer)
        entry (ok (get rank-position entry))
        ERR_BADGE_NOT_FOUND
    )
)

(define-public (update-freelancer-leaderboard (freelancer principal))
    (let ((profile (unwrap! (get-freelancer-profile freelancer) ERR_BADGE_NOT_FOUND)))
        (update-leaderboard freelancer (get total-badges profile)
            (get reputation-score profile)
        )
        (ok true)
    )
)
