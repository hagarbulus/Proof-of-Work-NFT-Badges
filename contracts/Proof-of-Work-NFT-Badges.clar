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

(define-map project-milestones
    {
        project-id: uint,
        milestone-id: uint,
    }
    {
        title: (string-ascii 100),
        description: (string-ascii 300),
        payment-amount: uint,
        deadline: uint,
        status: (string-ascii 20),
        completion-date: uint,
        deliverable-hash: (string-ascii 64),
    }
)

(define-map project-milestone-counts
    uint
    {
        total-milestones: uint,
        completed-milestones: uint,
        next-milestone-id: uint,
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

;; =============================================================================
;; CONTRACT EXPIRATION AND AUTO-RENEWAL SYSTEM DATA STRUCTURES
;; =============================================================================

;; Contract Expiration Tracking
(define-map contract-expirations
    uint
    {
        expiration-date: uint,
        is-active: bool,
        last-renewed: uint,
        renewal-count: uint,
    }
)

;; Auto-Renewal Settings
(define-map renewal-settings
    uint
    {
        auto-renewal-enabled: bool,
        renewal-interval: uint,
        max-renewals: uint,
        owner: principal,
    }
)

;; Expired Contracts Archive
(define-map expired-contracts
    { project-id: uint, archive-id: uint }
    {
        expired-at: uint,
        archived-at: uint,
        final-status: (string-ascii 50),
        total-renewals: uint,
    }
)

;; Archive counter for expired contracts
(define-data-var next-archive-id uint u1)

(define-constant ERR_NOT_AUTHORIZED (err u401))
(define-constant ERR_BADGE_NOT_FOUND (err u404))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_INVALID_INPUT (err u400))
(define-constant ERR_NOT_VERIFIED (err u403))
(define-constant ERR_ALREADY_APPROVED (err u410))
(define-constant ERR_MILESTONE_NOT_FOUND (err u411))
(define-constant ERR_MILESTONE_COMPLETED (err u412))

;; New error constants for expiration/renewal system
(define-constant ERR_PROJECT_EXPIRED (err u413))
(define-constant ERR_INVALID_EXPIRATION_DATE (err u414))
(define-constant ERR_RENEWAL_DISABLED (err u415))
(define-constant ERR_NOT_PROJECT_OWNER (err u416))
(define-constant ERR_ALREADY_EXPIRED (err u417))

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

(define-read-only (get-project-milestone
        (project-id uint)
        (milestone-id uint)
    )
    (map-get? project-milestones {
        project-id: project-id,
        milestone-id: milestone-id,
    })
)

(define-read-only (get-project-milestone-count (project-id uint))
    (map-get? project-milestone-counts project-id)
)

(define-read-only (get-project-progress (project-id uint))
    (match (get-project-milestone-count project-id)
        counts
        {
            total: (get total-milestones counts),
            completed: (get completed-milestones counts),
            progress-percentage: (if (> (get total-milestones counts) u0)
                (/ (* (get completed-milestones counts) u100)
                    (get total-milestones counts)
                )
                u0
            ),
        }
        {
            total: u0,
            completed: u0,
            progress-percentage: u0,
        }
    )
)

;; =============================================================================
;; CONTRACT EXPIRATION AND AUTO-RENEWAL READ-ONLY FUNCTIONS
;; =============================================================================

;; Get project expiration status
(define-read-only (get-project-expiration-status (project-id uint))
    (match (map-get? contract-expirations project-id)
        expiration-data
        {
            expiration-date: (get expiration-date expiration-data),
            is-active: (get is-active expiration-data),
            is-expired: (> stacks-block-height (get expiration-date expiration-data)),
            last-renewed: (get last-renewed expiration-data),
            renewal-count: (get renewal-count expiration-data),
        }
        {
            expiration-date: u0,
            is-active: false,
            is-expired: false,
            last-renewed: u0,
            renewal-count: u0,
        }
    )
)

;; Get renewal settings for project
(define-read-only (get-renewal-settings (project-id uint))
    (map-get? renewal-settings project-id)
)

;; Get expired contract archive data
(define-read-only (get-expired-contract-archive (project-id uint) (archive-id uint))
    (map-get? expired-contracts { project-id: project-id, archive-id: archive-id })
)

;; Check if project is expired
(define-read-only (is-project-expired (project-id uint))
    (match (map-get? contract-expirations project-id)
        expiration-data
        (and 
            (get is-active expiration-data)
            (> stacks-block-height (get expiration-date expiration-data))
        )
        false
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
        (map-set project-milestone-counts current-badge-id {
            total-milestones: u0,
            completed-milestones: u0,
            next-milestone-id: u1,
        })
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

(define-public (create-milestone
        (project-id uint)
        (title (string-ascii 100))
        (description (string-ascii 300))
        (payment-amount uint)
        (deadline uint)
    )
    (let (
            (badge-data (unwrap! (get-badge-metadata project-id) ERR_BADGE_NOT_FOUND))
            (milestone-counts (unwrap! (get-project-milestone-count project-id) ERR_BADGE_NOT_FOUND))
            (current-milestone-id (get next-milestone-id milestone-counts))
        )
        (asserts! (is-eq tx-sender (get client badge-data)) ERR_NOT_AUTHORIZED)
        (asserts! (> (len title) u0) ERR_INVALID_INPUT)
        (asserts! (> payment-amount u0) ERR_INVALID_INPUT)
        (asserts! (> deadline stacks-block-height) ERR_INVALID_INPUT)

        (map-set project-milestones {
            project-id: project-id,
            milestone-id: current-milestone-id,
        } {
            title: title,
            description: description,
            payment-amount: payment-amount,
            deadline: deadline,
            status: "pending",
            completion-date: u0,
            deliverable-hash: "",
        })

        (map-set project-milestone-counts project-id {
            total-milestones: (+ (get total-milestones milestone-counts) u1),
            completed-milestones: (get completed-milestones milestone-counts),
            next-milestone-id: (+ current-milestone-id u1),
        })

        (ok current-milestone-id)
    )
)

(define-public (submit-milestone
        (project-id uint)
        (milestone-id uint)
        (deliverable-hash (string-ascii 64))
    )
    (let (
            (badge-data (unwrap! (get-badge-metadata project-id) ERR_BADGE_NOT_FOUND))
            (milestone-data (unwrap! (get-project-milestone project-id milestone-id)
                ERR_MILESTONE_NOT_FOUND
            ))
        )
        (asserts! (is-eq tx-sender (get freelancer badge-data))
            ERR_NOT_AUTHORIZED
        )
        (asserts! (is-eq (get status milestone-data) "pending")
            ERR_ALREADY_APPROVED
        )
        (asserts! (> (len deliverable-hash) u0) ERR_INVALID_INPUT)

        (map-set project-milestones {
            project-id: project-id,
            milestone-id: milestone-id,
        }
            (merge milestone-data {
                status: "submitted",
                deliverable-hash: deliverable-hash,
            })
        )

        (ok true)
    )
)

(define-public (approve-milestone
        (project-id uint)
        (milestone-id uint)
    )
    (let (
            (badge-data (unwrap! (get-badge-metadata project-id) ERR_BADGE_NOT_FOUND))
            (milestone-data (unwrap! (get-project-milestone project-id milestone-id)
                ERR_MILESTONE_NOT_FOUND
            ))
            (milestone-counts (unwrap! (get-project-milestone-count project-id) ERR_BADGE_NOT_FOUND))
        )
        (asserts! (is-eq tx-sender (get client badge-data)) ERR_NOT_AUTHORIZED)
        (asserts! (is-eq (get status milestone-data) "submitted")
            ERR_INVALID_INPUT
        )

        (map-set project-milestones {
            project-id: project-id,
            milestone-id: milestone-id,
        }
            (merge milestone-data {
                status: "completed",
                completion-date: stacks-block-height,
            })
        )

        (map-set project-milestone-counts project-id {
            total-milestones: (get total-milestones milestone-counts),
            completed-milestones: (+ (get completed-milestones milestone-counts) u1),
            next-milestone-id: (get next-milestone-id milestone-counts),
        })

        (ok true)
    )
)

(define-public (reject-milestone
        (project-id uint)
        (milestone-id uint)
    )
    (let (
            (badge-data (unwrap! (get-badge-metadata project-id) ERR_BADGE_NOT_FOUND))
            (milestone-data (unwrap! (get-project-milestone project-id milestone-id)
                ERR_MILESTONE_NOT_FOUND
            ))
        )
        (asserts! (is-eq tx-sender (get client badge-data)) ERR_NOT_AUTHORIZED)
        (asserts! (is-eq (get status milestone-data) "submitted")
            ERR_INVALID_INPUT
        )

        (map-set project-milestones {
            project-id: project-id,
            milestone-id: milestone-id,
        }
            (merge milestone-data { status: "rejected" })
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

;; =============================================================================
;; CONTRACT EXPIRATION AND AUTO-RENEWAL PUBLIC FUNCTIONS
;; =============================================================================

;; Set expiration date for project
(define-public (set-project-expiration (project-id uint) (expiration-date uint))
    (let ((badge-data (unwrap! (get-badge-metadata project-id) ERR_BADGE_NOT_FOUND)))
        ;; Validate caller is client (project owner)
        (asserts! (is-eq tx-sender (get client badge-data)) ERR_NOT_PROJECT_OWNER)
        ;; Validate expiration date is in the future
        (asserts! (> expiration-date stacks-block-height) ERR_INVALID_EXPIRATION_DATE)
        
        (map-set contract-expirations project-id {
            expiration-date: expiration-date,
            is-active: true,
            last-renewed: stacks-block-height,
            renewal-count: u0,
        })
        
        (ok true)
    )
)

;; Enable auto-renewal for project
(define-public (enable-auto-renewal 
        (project-id uint) 
        (renewal-interval uint) 
        (max-renewals uint)
    )
    (let ((badge-data (unwrap! (get-badge-metadata project-id) ERR_BADGE_NOT_FOUND)))
        ;; Validate caller is client (project owner)
        (asserts! (is-eq tx-sender (get client badge-data)) ERR_NOT_PROJECT_OWNER)
        ;; Validate renewal interval is reasonable (at least 144 blocks = ~1 day)
        (asserts! (>= renewal-interval u144) ERR_INVALID_INPUT)
        ;; Validate max renewals is reasonable
        (asserts! (<= max-renewals u100) ERR_INVALID_INPUT)
        
        (map-set renewal-settings project-id {
            auto-renewal-enabled: true,
            renewal-interval: renewal-interval,
            max-renewals: max-renewals,
            owner: tx-sender,
        })
        
        (ok true)
    )
)

;; Disable auto-renewal for project
(define-public (disable-auto-renewal (project-id uint))
    (let ((badge-data (unwrap! (get-badge-metadata project-id) ERR_BADGE_NOT_FOUND)))
        ;; Validate caller is client (project owner)
        (asserts! (is-eq tx-sender (get client badge-data)) ERR_NOT_PROJECT_OWNER)
        
        (match (map-get? renewal-settings project-id)
            settings
            (map-set renewal-settings project-id
                (merge settings { auto-renewal-enabled: false })
            )
            false ;; No settings exist, nothing to disable
        )
        
        (ok true)
    )
)

;; Manually renew expired project
(define-public (renew-expired-project (project-id uint))
    (let (
            (badge-data (unwrap! (get-badge-metadata project-id) ERR_BADGE_NOT_FOUND))
            (expiration-data (unwrap! (map-get? contract-expirations project-id) ERR_BADGE_NOT_FOUND))
            (renewal-settings-data (map-get? renewal-settings project-id))
        )
        ;; Validate caller is client (project owner)
        (asserts! (is-eq tx-sender (get client badge-data)) ERR_NOT_PROJECT_OWNER)
        ;; Validate project is expired
        (asserts! (> stacks-block-height (get expiration-date expiration-data)) ERR_INVALID_INPUT)
        ;; Validate project is still active
        (asserts! (get is-active expiration-data) ERR_ALREADY_EXPIRED)
        
        ;; Check renewal limits if auto-renewal is configured
        (match renewal-settings-data
            settings
            (begin
                (asserts! (< (get renewal-count expiration-data) (get max-renewals settings)) 
                    ERR_RENEWAL_DISABLED)
                (map-set contract-expirations project-id {
                    expiration-date: (+ stacks-block-height (get renewal-interval settings)),
                    is-active: true,
                    last-renewed: stacks-block-height,
                    renewal-count: (+ (get renewal-count expiration-data) u1),
                })
            )
            ;; No auto-renewal settings, use default 30-day renewal (4320 blocks)
            (map-set contract-expirations project-id {
                expiration-date: (+ stacks-block-height u4320),
                is-active: true,
                last-renewed: stacks-block-height,
                renewal-count: (+ (get renewal-count expiration-data) u1),
            })
        )
        
        (ok true)
    )
)

;; Cleanup expired contracts (archive and deactivate)
(define-public (cleanup-expired-contracts (project-id uint))
    (let (
            (badge-data (unwrap! (get-badge-metadata project-id) ERR_BADGE_NOT_FOUND))
            (expiration-data (unwrap! (map-get? contract-expirations project-id) ERR_BADGE_NOT_FOUND))
            (current-archive-id (var-get next-archive-id))
        )
        ;; Validate caller is client (project owner)
        (asserts! (is-eq tx-sender (get client badge-data)) ERR_NOT_PROJECT_OWNER)
        ;; Validate project is expired
        (asserts! (> stacks-block-height (get expiration-date expiration-data)) ERR_INVALID_INPUT)
        ;; Validate project is still active
        (asserts! (get is-active expiration-data) ERR_ALREADY_EXPIRED)
        
        ;; Archive the expired contract
        (map-set expired-contracts 
            { project-id: project-id, archive-id: current-archive-id }
            {
                expired-at: (get expiration-date expiration-data),
                archived-at: stacks-block-height,
                final-status: (get verification-status badge-data),
                total-renewals: (get renewal-count expiration-data),
            }
        )
        
        ;; Deactivate the contract expiration
        (map-set contract-expirations project-id
            (merge expiration-data { is-active: false })
        )
        
        ;; Increment archive counter
        (var-set next-archive-id (+ current-archive-id u1))
        
        (ok current-archive-id)
    )
)
