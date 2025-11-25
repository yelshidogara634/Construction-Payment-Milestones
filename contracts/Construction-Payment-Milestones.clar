(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-project-not-found (err u102))
(define-constant err-milestone-not-found (err u103))
(define-constant err-invalid-milestone-state (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-already-approved (err u106))
(define-constant err-not-ready-for-payment (err u107))
(define-constant err-payment-already-released (err u108))
(define-constant err-invalid-project-state (err u109))
(define-constant err-milestone-already-exists (err u110))
(define-constant err-invalid-amount (err u111))

(define-constant milestone-pending u0)
(define-constant milestone-in-progress u1)
(define-constant milestone-completed u2)
(define-constant milestone-approved u3)
(define-constant milestone-paid u4)
(define-constant milestone-disputed u5)

(define-constant project-active u0)
(define-constant project-completed u1)
(define-constant project-cancelled u2)

(define-data-var next-project-id uint u1)

(define-map projects
    { project-id: uint }
    {
        client: principal,
        contractor: principal,
        inspector: principal,
        total-amount: uint,
        paid-amount: uint,
        status: uint,
        created-at: uint,
        title: (string-ascii 100),
        description: (string-ascii 500),
    }
)

(define-map milestones
    {
        project-id: uint,
        milestone-id: uint,
    }
    {
        title: (string-ascii 100),
        description: (string-ascii 300),
        amount: uint,
        status: uint,
        due-date: uint,
        completed-at: (optional uint),
        approved-at: (optional uint),
        paid-at: (optional uint),
    }
)

(define-map project-milestone-count
    { project-id: uint }
    { count: uint }
)

(define-map project-escrow
    { project-id: uint }
    { balance: uint }
)

(define-map user-projects
    {
        user: principal,
        project-id: uint,
    }
    { role: (string-ascii 20) }
)

(define-private (is-project-participant
        (project-id uint)
        (user principal)
    )
    (let ((project-data (unwrap! (map-get? projects { project-id: project-id }) false)))
        (or
            (is-eq user (get client project-data))
            (is-eq user (get contractor project-data))
            (is-eq user (get inspector project-data))
        )
    )
)

(define-private (is-client
        (project-id uint)
        (user principal)
    )
    (let ((project-data (unwrap! (map-get? projects { project-id: project-id }) false)))
        (is-eq user (get client project-data))
    )
)

(define-private (is-contractor
        (project-id uint)
        (user principal)
    )
    (let ((project-data (unwrap! (map-get? projects { project-id: project-id }) false)))
        (is-eq user (get contractor project-data))
    )
)

(define-private (is-inspector
        (project-id uint)
        (user principal)
    )
    (let ((project-data (unwrap! (map-get? projects { project-id: project-id }) false)))
        (is-eq user (get inspector project-data))
    )
)

(define-private (get-milestone-count (project-id uint))
    (default-to u0
        (get count (map-get? project-milestone-count { project-id: project-id }))
    )
)

(define-private (increment-milestone-count (project-id uint))
    (let ((current-count (get-milestone-count project-id)))
        (map-set project-milestone-count { project-id: project-id } { count: (+ current-count u1) })
        (+ current-count u1)
    )
)

(define-public (create-project
        (contractor principal)
        (inspector principal)
        (total-amount uint)
        (title (string-ascii 100))
        (description (string-ascii 500))
    )
    (let ((project-id (var-get next-project-id)))
        (asserts! (> total-amount u0) err-invalid-amount)
        (try! (stx-transfer? total-amount tx-sender (as-contract tx-sender)))

        (map-set projects { project-id: project-id } {
            client: tx-sender,
            contractor: contractor,
            inspector: inspector,
            total-amount: total-amount,
            paid-amount: u0,
            status: project-active,
            created-at: stacks-block-height,
            title: title,
            description: description,
        })

        (map-set project-escrow { project-id: project-id } { balance: total-amount })

        (map-set user-projects {
            user: tx-sender,
            project-id: project-id,
        } { role: "client" }
        )
        (map-set user-projects {
            user: contractor,
            project-id: project-id,
        } { role: "contractor" }
        )
        (map-set user-projects {
            user: inspector,
            project-id: project-id,
        } { role: "inspector" }
        )

        (var-set next-project-id (+ project-id u1))
        (ok project-id)
    )
)

(define-public (add-milestone
        (project-id uint)
        (title (string-ascii 100))
        (description (string-ascii 300))
        (amount uint)
        (due-date uint)
    )
    (let (
            (project-data (unwrap! (map-get? projects { project-id: project-id })
                err-project-not-found
            ))
            (milestone-id (increment-milestone-count project-id))
        )
        (asserts! (is-client project-id tx-sender) err-unauthorized)
        (asserts! (is-eq (get status project-data) project-active)
            err-invalid-project-state
        )
        (asserts! (> amount u0) err-invalid-amount)

        (map-set milestones {
            project-id: project-id,
            milestone-id: milestone-id,
        } {
            title: title,
            description: description,
            amount: amount,
            status: milestone-pending,
            due-date: due-date,
            completed-at: none,
            approved-at: none,
            paid-at: none,
        })

        (ok milestone-id)
    )
)

(define-public (start-milestone
        (project-id uint)
        (milestone-id uint)
    )
    (let ((milestone-data (unwrap!
            (map-get? milestones {
                project-id: project-id,
                milestone-id: milestone-id,
            })
            err-milestone-not-found
        )))
        (asserts! (is-contractor project-id tx-sender) err-unauthorized)
        (asserts! (is-eq (get status milestone-data) milestone-pending)
            err-invalid-milestone-state
        )

        (map-set milestones {
            project-id: project-id,
            milestone-id: milestone-id,
        }
            (merge milestone-data { status: milestone-in-progress })
        )

        (ok true)
    )
)

(define-public (complete-milestone
        (project-id uint)
        (milestone-id uint)
    )
    (let ((milestone-data (unwrap!
            (map-get? milestones {
                project-id: project-id,
                milestone-id: milestone-id,
            })
            err-milestone-not-found
        )))
        (asserts! (is-contractor project-id tx-sender) err-unauthorized)
        (asserts! (is-eq (get status milestone-data) milestone-in-progress)
            err-invalid-milestone-state
        )

        (map-set milestones {
            project-id: project-id,
            milestone-id: milestone-id,
        }
            (merge milestone-data {
                status: milestone-completed,
                completed-at: (some stacks-block-height),
            })
        )

        (ok true)
    )
)

(define-public (approve-milestone
        (project-id uint)
        (milestone-id uint)
    )
    (let ((milestone-data (unwrap!
            (map-get? milestones {
                project-id: project-id,
                milestone-id: milestone-id,
            })
            err-milestone-not-found
        )))
        (asserts! (is-inspector project-id tx-sender) err-unauthorized)
        (asserts! (is-eq (get status milestone-data) milestone-completed)
            err-invalid-milestone-state
        )

        (map-set milestones {
            project-id: project-id,
            milestone-id: milestone-id,
        }
            (merge milestone-data {
                status: milestone-approved,
                approved-at: (some stacks-block-height),
            })
        )

        (ok true)
    )
)

(define-public (release-payment
        (project-id uint)
        (milestone-id uint)
    )
    (let (
            (project-data (unwrap! (map-get? projects { project-id: project-id })
                err-project-not-found
            ))
            (milestone-data (unwrap!
                (map-get? milestones {
                    project-id: project-id,
                    milestone-id: milestone-id,
                })
                err-milestone-not-found
            ))
            (escrow-data (unwrap! (map-get? project-escrow { project-id: project-id })
                err-insufficient-funds
            ))
            (payment-amount (get amount milestone-data))
        )
        (asserts! (is-client project-id tx-sender) err-unauthorized)
        (asserts! (is-eq (get status milestone-data) milestone-approved)
            err-not-ready-for-payment
        )
        (asserts! (>= (get balance escrow-data) payment-amount)
            err-insufficient-funds
        )

        (try! (as-contract (stx-transfer? payment-amount tx-sender (get contractor project-data))))

        (map-set milestones {
            project-id: project-id,
            milestone-id: milestone-id,
        }
            (merge milestone-data {
                status: milestone-paid,
                paid-at: (some stacks-block-height),
            })
        )

        (map-set project-escrow { project-id: project-id } { balance: (- (get balance escrow-data) payment-amount) })

        (map-set projects { project-id: project-id }
            (merge project-data { paid-amount: (+ (get paid-amount project-data) payment-amount) })
        )

        (ok true)
    )
)

(define-public (dispute-milestone
        (project-id uint)
        (milestone-id uint)
    )
    (let ((milestone-data (unwrap!
            (map-get? milestones {
                project-id: project-id,
                milestone-id: milestone-id,
            })
            err-milestone-not-found
        )))
        (asserts!
            (or (is-client project-id tx-sender) (is-inspector project-id tx-sender))
            err-unauthorized
        )
        (asserts!
            (or
                (is-eq (get status milestone-data) milestone-completed)
                (is-eq (get status milestone-data) milestone-approved)
            )
            err-invalid-milestone-state
        )

        (map-set milestones {
            project-id: project-id,
            milestone-id: milestone-id,
        }
            (merge milestone-data { status: milestone-disputed })
        )

        (ok true)
    )
)

(define-public (resolve-dispute
        (project-id uint)
        (milestone-id uint)
        (approved bool)
    )
    (let ((milestone-data (unwrap!
            (map-get? milestones {
                project-id: project-id,
                milestone-id: milestone-id,
            })
            err-milestone-not-found
        )))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-eq (get status milestone-data) milestone-disputed)
            err-invalid-milestone-state
        )

        (map-set milestones {
            project-id: project-id,
            milestone-id: milestone-id,
        }
            (merge milestone-data {
                status: (if approved
                    milestone-approved
                    milestone-in-progress
                ),
                approved-at: (if approved
                    (some stacks-block-height)
                    none
                ),
            })
        )

        (ok true)
    )
)

(define-public (complete-project (project-id uint))
    (let (
            (project-data (unwrap! (map-get? projects { project-id: project-id })
                err-project-not-found
            ))
            (escrow-data (unwrap! (map-get? project-escrow { project-id: project-id })
                err-insufficient-funds
            ))
        )
        (asserts! (is-client project-id tx-sender) err-unauthorized)
        (asserts! (is-eq (get status project-data) project-active)
            err-invalid-project-state
        )

        (if (> (get balance escrow-data) u0)
            (try! (as-contract (stx-transfer? (get balance escrow-data) tx-sender
                (get client project-data)
            )))
            true
        )

        (map-set projects { project-id: project-id }
            (merge project-data { status: project-completed })
        )

        (map-set project-escrow { project-id: project-id } { balance: u0 })

        (ok true)
    )
)

(define-public (deposit-escrow
        (project-id uint)
        (amount uint)
    )
    (let (
            (project-data (unwrap! (map-get? projects { project-id: project-id })
                err-project-not-found
            ))
            (escrow-data (unwrap! (map-get? project-escrow { project-id: project-id })
                err-insufficient-funds
            ))
        )
        (asserts! (is-client project-id tx-sender) err-unauthorized)
        (asserts! (is-eq (get status project-data) project-active)
            err-invalid-project-state
        )
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set project-escrow { project-id: project-id } { balance: (+ (get balance escrow-data) amount) })
        (map-set projects { project-id: project-id }
            (merge project-data { total-amount: (+ (get total-amount project-data) amount) })
        )
        (ok true)
    )
)

(define-read-only (get-project (project-id uint))
    (map-get? projects { project-id: project-id })
)

(define-read-only (get-milestone
        (project-id uint)
        (milestone-id uint)
    )
    (map-get? milestones {
        project-id: project-id,
        milestone-id: milestone-id,
    })
)

(define-read-only (get-project-escrow-balance (project-id uint))
    (default-to u0
        (get balance (map-get? project-escrow { project-id: project-id }))
    )
)

(define-read-only (get-project-milestone-count (project-id uint))
    (get-milestone-count project-id)
)

(define-read-only (get-user-role
        (project-id uint)
        (user principal)
    )
    (map-get? user-projects {
        user: user,
        project-id: project-id,
    })
)

(define-read-only (get-next-project-id)
    (var-get next-project-id)
)

(define-read-only (get-project-overview (project-id uint))
    (let (
            (project-data (map-get? projects { project-id: project-id }))
            (escrow-balance (get-project-escrow-balance project-id))
            (milestone-count (get-milestone-count project-id))
        )
        (match project-data
            project-found (some {
                project-id: project-id,
                client: (get client project-found),
                contractor: (get contractor project-found),
                inspector: (get inspector project-found),
                total-amount: (get total-amount project-found),
                paid-amount: (get paid-amount project-found),
                status: (get status project-found),
                created-at: (get created-at project-found),
                title: (get title project-found),
                description: (get description project-found),
                escrow-balance: escrow-balance,
                milestone-count: milestone-count,
            })
            none
        )
    )
)
