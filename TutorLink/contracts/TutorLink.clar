;; TutorLink Smart Contract
;; A decentralized education platform where students request tutoring sessions
;; and tutors earn rewards for teaching

;; Constants
(define-constant contract-coordinator tx-sender)
(define-constant err-coordinator-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-already-claimed (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-invalid-status (err u107))

;; Data Variables
(define-data-var session-nonce uint u0)
(define-data-var proposal-nonce uint u0)
(define-data-var network-fee-percentage uint u5) ;; 5% network fee

;; Data Maps
(define-map sessions
    uint
    {
        student: principal,
        topic: (string-ascii 100),
        learning-goals: (string-utf8 500),
        compensation: uint,
        session-status: (string-ascii 20),
        selected-tutor: (optional principal),
        requested-at: uint
    }
)

(define-map proposals
    uint
    {
        session-id: uint,
        tutor: principal,
        credentials-hash: (string-ascii 64),
        teaching-approach: (string-utf8 300),
        proposed-at: uint,
        session-status: (string-ascii 20)
    }
)

(define-map session-proposals
    { session-id: uint, proposal-id: uint }
    bool
)

(define-map tutor-revenue
    principal
    uint
)

;; Private Functions
(define-private (get-next-session-id)
    (let ((current-nonce (var-get session-nonce)))
        (var-set session-nonce (+ current-nonce u1))
        current-nonce
    )
)

(define-private (get-next-proposal-id)
    (let ((current-nonce (var-get proposal-nonce)))
        (var-set proposal-nonce (+ current-nonce u1))
        current-nonce
    )
)

(define-private (calculate-network-fee (amount uint))
    (/ (* amount (var-get network-fee-percentage)) u100)
)

;; Public Functions

;; Request a new tutoring session
(define-public (request-session (topic (string-ascii 100)) (learning-goals (string-utf8 500)) (compensation uint))
    (let
        (
            (session-id (get-next-session-id))
        )
        (asserts! (> compensation u0) err-invalid-amount)
        (try! (stx-transfer? compensation tx-sender (as-contract tx-sender)))
        (map-set sessions session-id {
            student: tx-sender,
            topic: topic,
            learning-goals: learning-goals,
            compensation: compensation,
            session-status: "open",
            selected-tutor: none,
            requested-at: stacks-block-height
        })
        (ok session-id)
    )
)

;; Submit tutoring proposal
(define-public (submit-proposal (session-id uint) (credentials-hash (string-ascii 64)) (teaching-approach (string-utf8 300)))
    (let
        (
            (proposal-id (get-next-proposal-id))
            (session (unwrap! (map-get? sessions session-id) err-not-found))
        )
        (asserts! (is-eq (get session-status session) "open") err-invalid-status)
        (map-set proposals proposal-id {
            session-id: session-id,
            tutor: tx-sender,
            credentials-hash: credentials-hash,
            teaching-approach: teaching-approach,
            proposed-at: stacks-block-height,
            session-status: "pending"
        })
        (map-set session-proposals { session-id: session-id, proposal-id: proposal-id } true)
        (ok proposal-id)
    )
)

;; Approve proposal and pay tutor
(define-public (approve-proposal (session-id uint) (proposal-id uint))
    (let
        (
            (session (unwrap! (map-get? sessions session-id) err-not-found))
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (compensation (get compensation session))
            (network-fee (calculate-network-fee compensation))
            (tutor-payment (- compensation network-fee))
        )
        (asserts! (is-eq (get student session) tx-sender) err-unauthorized)
        (asserts! (is-eq (get session-status session) "open") err-invalid-status)
        (asserts! (is-eq (get session-id proposal) session-id) err-not-found)
        
        ;; Update session status
        (map-set sessions session-id (merge session {
            session-status: "completed",
            selected-tutor: (some (get tutor proposal))
        }))
        
        ;; Update proposal status
        (map-set proposals proposal-id (merge proposal {
            session-status: "accepted"
        }))
        
        ;; Process payments
        (try! (as-contract (stx-transfer? tutor-payment tx-sender (get tutor proposal))))
        (try! (as-contract (stx-transfer? network-fee tx-sender contract-coordinator)))
        
        (ok true)
    )
)

;; Withdraw session request and refund student
(define-public (withdraw-session (session-id uint))
    (let
        (
            (session (unwrap! (map-get? sessions session-id) err-not-found))
        )
        (asserts! (is-eq (get student session) tx-sender) err-unauthorized)
        (asserts! (is-eq (get session-status session) "open") err-invalid-status)
        
        ;; Update session status
        (map-set sessions session-id (merge session {
            session-status: "cancelled"
        }))
        
        ;; Refund the student
        (try! (as-contract (stx-transfer? (get compensation session) tx-sender (get student session))))
        
        (ok true)
    )
)

;; Update network fee (coordinator only)
(define-public (set-network-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-coordinator) err-coordinator-only)
        (asserts! (<= new-fee u20) err-invalid-amount) ;; Max 20% fee
        (var-set network-fee-percentage new-fee)
        (ok true)
    )
)

;; Read-only functions

(define-read-only (get-session (session-id uint))
    (map-get? sessions session-id)
)

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-network-fee)
    (var-get network-fee-percentage)
)

(define-read-only (get-session-count)
    (var-get session-nonce)
)

(define-read-only (get-proposal-count)
    (var-get proposal-nonce)
)

(define-read-only (is-proposal-for-session (session-id uint) (proposal-id uint))
    (default-to false (map-get? session-proposals { session-id: session-id, proposal-id: proposal-id }))
)