;; Quantum Wellness Hub Smart Contract
;; A comprehensive contract for managing hub access passes, contributions, and portal control

;; Constants
(define-constant hub-architect tx-sender)
(define-constant err-architect-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-expired (err u103))
(define-constant err-insufficient-payment (err u104))
(define-constant err-invalid-duration (err u105))
(define-constant err-not-active (err u106))
(define-constant err-already-checked-in (err u107))

;; Data Variables
(define-data-var hub-designation (string-ascii 50) "Quantum Wellness Nexus")
(define-data-var cycle-contribution uint u1000000) ;; 1 STX in micro-STX
(define-data-var total-subscribers uint u0)
(define-data-var total-influx uint u0)

;; Access pass tiers
(define-map access-tiers
    { tier-id: uint }
    {
        designation: (string-ascii 30),
        contribution: uint,
        cycle-spans: uint,
        privileges: (string-ascii 100)
    }
)

;; Subscriber data
(define-map subscribers
    { subscriber: principal }
    {
        tier-id: uint,
        initiation-block: uint,
        termination-block: uint,
        is-active: bool,
        total-contributed: uint,
        portal-entries: uint
    }
)

;; Portal entry records
(define-map cycle-entries
    { subscriber: principal, cycle: uint }
    { entered: bool, entry-moment: uint }
)

;; Wellness guide assignments
(define-map wellness-guides
    { guide: principal }
    { designation: (string-ascii 50), is-active: bool, proteges: uint }
)

;; Subscriber-guide relationships
(define-map subscriber-guides
    { subscriber: principal }
    { guide: principal, sessions-remaining: uint }
)

;; Initialize access pass tiers
(map-set access-tiers { tier-id: u1 }
    { designation: "Foundational", contribution: u1000000, cycle-spans: u30, privileges: "Portal access" })
(map-set access-tiers { tier-id: u2 }
    { designation: "Elevated", contribution: u2500000, cycle-spans: u30, privileges: "Portal + Experiences" })
(map-set access-tiers { tier-id: u3 }
    { designation: "Transcendent", contribution: u5000000, cycle-spans: u30, privileges: "All + Personal Guide" })

;; Read-only functions
(define-read-only (get-hub-designation)
    (ok (var-get hub-designation))
)

(define-read-only (get-access-tier (tier-id uint))
    (ok (map-get? access-tiers { tier-id: tier-id }))
)

(define-read-only (get-subscriber-info (subscriber principal))
    (ok (map-get? subscribers { subscriber: subscriber }))
)

(define-read-only (is-pass-active (subscriber principal))
    (match (map-get? subscribers { subscriber: subscriber })
        subscriber-data (ok (and 
            (get is-active subscriber-data)
            (>= (get termination-block subscriber-data) block-height)
        ))
        (ok false)
    )
)

(define-read-only (get-total-subscribers)
    (ok (var-get total-subscribers))
)

(define-read-only (get-total-influx)
    (ok (var-get total-influx))
)

(define-read-only (get-guide-info (guide principal))
    (ok (map-get? wellness-guides { guide: guide }))
)

(define-read-only (get-subscriber-guide (subscriber principal))
    (ok (map-get? subscriber-guides { subscriber: subscriber }))
)

(define-read-only (has-entered-this-cycle (subscriber principal))
    (let ((current-cycle (/ block-height u144)))
        (ok (default-to false 
            (get entered (map-get? cycle-entries { subscriber: subscriber, cycle: current-cycle }))
        ))
    )
)

;; Public functions
(define-public (register-access-pass (tier-id uint))
    (let (
        (tier (unwrap! (map-get? access-tiers { tier-id: tier-id }) err-not-found))
        (contribution (get contribution tier))
        (duration (get cycle-spans tier))
        (termination (+ block-height (* duration u144)))
    )
        (asserts! (is-none (map-get? subscribers { subscriber: tx-sender })) err-already-exists)
        (asserts! (> tier-id u0) err-invalid-duration)
        (try! (stx-transfer? contribution tx-sender hub-architect))
        
        (map-set subscribers { subscriber: tx-sender }
            {
                tier-id: tier-id,
                initiation-block: block-height,
                termination-block: termination,
                is-active: true,
                total-contributed: contribution,
                portal-entries: u0
            }
        )
        
        (var-set total-subscribers (+ (var-get total-subscribers) u1))
        (var-set total-influx (+ (var-get total-influx) contribution))
        (ok true)
    )
)

(define-public (renew-access-pass (tier-id uint))
    (let (
        (subscriber-data (unwrap! (map-get? subscribers { subscriber: tx-sender }) err-not-found))
        (tier (unwrap! (map-get? access-tiers { tier-id: tier-id }) err-not-found))
        (contribution (get contribution tier))
        (duration (get cycle-spans tier))
        (current-termination (get termination-block subscriber-data))
        (new-termination (+ (if (>= current-termination block-height) current-termination block-height) 
                      (* duration u144)))
    )
        (try! (stx-transfer? contribution tx-sender hub-architect))
        
        (map-set subscribers { subscriber: tx-sender }
            (merge subscriber-data {
                tier-id: tier-id,
                termination-block: new-termination,
                is-active: true,
                total-contributed: (+ (get total-contributed subscriber-data) contribution)
            })
        )
        
        (var-set total-influx (+ (var-get total-influx) contribution))
        (ok true)
    )
)

(define-public (enter-portal)
    (let (
        (subscriber-data (unwrap! (map-get? subscribers { subscriber: tx-sender }) err-not-found))
        (current-cycle (/ block-height u144))
        (already-entered (default-to false 
            (get entered (map-get? cycle-entries { subscriber: tx-sender, cycle: current-cycle }))))
    )
        (asserts! (get is-active subscriber-data) err-not-active)
        (asserts! (>= (get termination-block subscriber-data) block-height) err-expired)
        (asserts! (not already-entered) err-already-checked-in)
        
        (map-set cycle-entries { subscriber: tx-sender, cycle: current-cycle }
            { entered: true, entry-moment: block-height }
        )
        
        (map-set subscribers { subscriber: tx-sender }
            (merge subscriber-data { portal-entries: (+ (get portal-entries subscriber-data) u1) })
        )
        (ok true)
    )
)

(define-public (terminate-pass)
    (let (
        (subscriber-data (unwrap! (map-get? subscribers { subscriber: tx-sender }) err-not-found))
    )
        (asserts! (get is-active subscriber-data) err-not-active)
        (map-set subscribers { subscriber: tx-sender }
            (merge subscriber-data { is-active: false })
        )
        (ok true)
    )
)

(define-public (register-wellness-guide (designation (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender hub-architect) err-architect-only)
        (asserts! (is-none (map-get? wellness-guides { guide: tx-sender })) err-already-exists)
        (asserts! (> (len designation) u0) err-invalid-duration)
        
        (map-set wellness-guides { guide: tx-sender }
            { designation: designation, is-active: true, proteges: u0 }
        )
        (ok true)
    )
)

(define-public (assign-wellness-guide (subscriber principal) (guide principal) (sessions uint))
    (let (
        (subscriber-data (unwrap! (map-get? subscribers { subscriber: subscriber }) err-not-found))
        (guide-data (unwrap! (map-get? wellness-guides { guide: guide }) err-not-found))
    )
        (asserts! (is-eq tx-sender hub-architect) err-architect-only)
        (asserts! (get is-active subscriber-data) err-not-active)
        (asserts! (get is-active guide-data) err-not-active)
        (asserts! (> sessions u0) err-invalid-duration)
        
        (map-set subscriber-guides { subscriber: subscriber }
            { guide: guide, sessions-remaining: sessions }
        )
        
        (map-set wellness-guides { guide: guide }
            (merge guide-data { proteges: (+ (get proteges guide-data) u1) })
        )
        (ok true)
    )
)

(define-public (complete-guidance-session)
    (let (
        (assignment (unwrap! (map-get? subscriber-guides { subscriber: tx-sender }) err-not-found))
        (sessions (get sessions-remaining assignment))
    )
        (asserts! (> sessions u0) err-not-found)
        
        (map-set subscriber-guides { subscriber: tx-sender }
            (merge assignment { sessions-remaining: (- sessions u1) })
        )
        (ok true)
    )
)

;; Admin functions
(define-public (update-hub-designation (new-designation (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender hub-architect) err-architect-only)
        (asserts! (> (len new-designation) u0) err-invalid-duration)
        (var-set hub-designation new-designation)
        (ok true)
    )
)

(define-public (add-access-tier (tier-id uint) (designation (string-ascii 30)) 
                                    (contribution uint) (duration uint) (privileges (string-ascii 100)))
    (begin
        (asserts! (is-eq tx-sender hub-architect) err-architect-only)
        (asserts! (> duration u0) err-invalid-duration)
        (asserts! (> tier-id u0) err-invalid-duration)
        (asserts! (> contribution u0) err-insufficient-payment)
        (asserts! (> (len designation) u0) err-invalid-duration)
        (asserts! (> (len privileges) u0) err-invalid-duration)
        
        (map-set access-tiers { tier-id: tier-id }
            { designation: designation, contribution: contribution, cycle-spans: duration, privileges: privileges }
        )
        (ok true)
    )
)

(define-public (deactivate-wellness-guide (guide principal))
    (let (
        (guide-data (unwrap! (map-get? wellness-guides { guide: guide }) err-not-found))
    )
        (asserts! (is-eq tx-sender hub-architect) err-architect-only)
        (map-set wellness-guides { guide: guide }
            (merge guide-data { is-active: false })
        )
        (ok true)
    )
)

(define-public (withdraw-influx (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender hub-architect) err-architect-only)
        (try! (as-contract (stx-transfer? amount tx-sender recipient)))
        (ok true)
    )
)