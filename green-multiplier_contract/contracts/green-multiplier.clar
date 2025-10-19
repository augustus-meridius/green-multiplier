;; title: green-multiplier
;; version: 1.0.0
;; summary: A smart contract for applying multipliers to carbon credits based on project impact and verification standards
;; description: This contract manages carbon credit projects, assigns multipliers based on verification standards,
;;              and calculates effective carbon credits with applied multipliers.

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROJECT-NOT-FOUND (err u101))
(define-constant ERR-PROJECT-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-MULTIPLIER (err u103))
(define-constant ERR-INVALID-CREDITS (err u104))
(define-constant ERR-VERIFICATION-NOT-FOUND (err u105))

;; Multiplier is stored as basis points (100 = 1.00x, 150 = 1.50x, etc.)
(define-constant MIN-MULTIPLIER u50)   ;; 0.50x minimum
(define-constant MAX-MULTIPLIER u300)  ;; 3.00x maximum

;; data vars
(define-data-var project-counter uint u0)

;; data maps

;; Verification standards with their default multipliers
(define-map verification-standards
    { standard-id: uint }
    {
        name: (string-ascii 50),
        multiplier: uint,
        active: bool
    }
)

;; Carbon credit projects
(define-map carbon-projects
    { project-id: uint }
    {
        name: (string-ascii 100),
        owner: principal,
        base-credits: uint,
        verification-standard: uint,
        custom-multiplier: (optional uint),
        active: bool
    }
)

;; Track project ownership
(define-map project-owners
    { owner: principal, project-id: uint }
    { exists: bool }
)

;; private functions

;; Calculate effective credits with multiplier applied
(define-private (calculate-effective-credits (base-credits uint) (multiplier uint))
    (/ (* base-credits multiplier) u100)
)

;; Get the applicable multiplier for a project
(define-private (get-applicable-multiplier (project-id uint))
    (let (
        (project (unwrap! (map-get? carbon-projects { project-id: project-id }) (err ERR-PROJECT-NOT-FOUND)))
    )
        (match (get custom-multiplier project)
            custom-mult (ok custom-mult)
            (let (
                (verification (unwrap!
                    (map-get? verification-standards { standard-id: (get verification-standard project) })
                    (err ERR-VERIFICATION-NOT-FOUND)
                ))
            )
                (ok (get multiplier verification))
            )
        )
    )
)

;; public functions

;; Initialize verification standards (only contract owner)
(define-public (create-verification-standard (standard-id uint) (name (string-ascii 50)) (multiplier uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= multiplier MIN-MULTIPLIER) (<= multiplier MAX-MULTIPLIER)) ERR-INVALID-MULTIPLIER)
        (ok (map-set verification-standards
            { standard-id: standard-id }
            {
                name: name,
                multiplier: multiplier,
                active: true
            }
        ))
    )
)

;; Update verification standard multiplier (only contract owner)
(define-public (update-verification-multiplier (standard-id uint) (new-multiplier uint))
    (let (
        (standard (unwrap! (map-get? verification-standards { standard-id: standard-id }) ERR-VERIFICATION-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= new-multiplier MIN-MULTIPLIER) (<= new-multiplier MAX-MULTIPLIER)) ERR-INVALID-MULTIPLIER)
        (ok (map-set verification-standards
            { standard-id: standard-id }
            (merge standard { multiplier: new-multiplier })
        ))
    )
)

;; Register a new carbon credit project
(define-public (register-project
    (name (string-ascii 100))
    (base-credits uint)
    (verification-standard uint))
    (let (
        (new-project-id (+ (var-get project-counter) u1))
    )
        (asserts! (> base-credits u0) ERR-INVALID-CREDITS)
        (asserts! (is-some (map-get? verification-standards { standard-id: verification-standard })) ERR-VERIFICATION-NOT-FOUND)

        (map-set carbon-projects
            { project-id: new-project-id }
            {
                name: name,
                owner: tx-sender,
                base-credits: base-credits,
                verification-standard: verification-standard,
                custom-multiplier: none,
                active: true
            }
        )
        (map-set project-owners
            { owner: tx-sender, project-id: new-project-id }
            { exists: true }
        )
        (var-set project-counter new-project-id)
        (ok new-project-id)
    )
)

;; Update project base credits (only project owner)
(define-public (update-project-credits (project-id uint) (new-credits uint))
    (let (
        (project (unwrap! (map-get? carbon-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get owner project)) ERR-NOT-AUTHORIZED)
        (asserts! (> new-credits u0) ERR-INVALID-CREDITS)
        (ok (map-set carbon-projects
            { project-id: project-id }
            (merge project { base-credits: new-credits })
        ))
    )
)

;; Set custom multiplier for a project (only contract owner)
(define-public (set-custom-multiplier (project-id uint) (multiplier uint))
    (let (
        (project (unwrap! (map-get? carbon-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (and (>= multiplier MIN-MULTIPLIER) (<= multiplier MAX-MULTIPLIER)) ERR-INVALID-MULTIPLIER)
        (ok (map-set carbon-projects
            { project-id: project-id }
            (merge project { custom-multiplier: (some multiplier) })
        ))
    )
)

;; Remove custom multiplier (only contract owner)
(define-public (remove-custom-multiplier (project-id uint))
    (let (
        (project (unwrap! (map-get? carbon-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set carbon-projects
            { project-id: project-id }
            (merge project { custom-multiplier: none })
        ))
    )
)

;; Deactivate a project (only project owner)
(define-public (deactivate-project (project-id uint))
    (let (
        (project (unwrap! (map-get? carbon-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get owner project)) ERR-NOT-AUTHORIZED)
        (ok (map-set carbon-projects
            { project-id: project-id }
            (merge project { active: false })
        ))
    )
)

;; Reactivate a project (only project owner)
(define-public (reactivate-project (project-id uint))
    (let (
        (project (unwrap! (map-get? carbon-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get owner project)) ERR-NOT-AUTHORIZED)
        (ok (map-set carbon-projects
            { project-id: project-id }
            (merge project { active: true })
        ))
    )
)

;; read only functions

;; Get verification standard details
(define-read-only (get-verification-standard (standard-id uint))
    (ok (unwrap! (map-get? verification-standards { standard-id: standard-id }) ERR-VERIFICATION-NOT-FOUND))
)

;; Get project details
(define-read-only (get-project (project-id uint))
    (ok (unwrap! (map-get? carbon-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
)

;; Get effective credits for a project (base credits * multiplier)
(define-read-only (get-effective-credits (project-id uint))
    (let (
        (project (unwrap! (map-get? carbon-projects { project-id: project-id }) ERR-PROJECT-NOT-FOUND))
        (multiplier (unwrap-panic (get-applicable-multiplier project-id)))
    )
        (ok {
            base-credits: (get base-credits project),
            multiplier: multiplier,
            effective-credits: (calculate-effective-credits (get base-credits project) multiplier)
        })
    )
)

;; Get current project counter
(define-read-only (get-project-count)
    (ok (var-get project-counter))
)

;; Check if user owns a specific project
(define-read-only (is-project-owner (owner principal) (project-id uint))
    (is-some (map-get? project-owners { owner: owner, project-id: project-id }))
)
