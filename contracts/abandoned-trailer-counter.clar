;; Abandoned Trailer Counter
;; Counts videos watched for 8 seconds before returning to infinite scroll

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-duration (err u101))
(define-constant err-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))
(define-constant threshold-duration u8)

;; Data Variables
(define-data-var total-abandonments uint u0)
(define-data-var total-users uint u0)
(define-data-var global-watch-time uint u0)
(define-data-var contract-active bool true)

;; Data Maps
(define-map user-abandonments
  principal
  {
    total-count: uint,
    last-abandonment-block: uint,
    total-duration-watched: uint,
    first-abandonment-block: uint,
    average-duration: uint
  }
)

(define-map abandonment-sessions
  { user: principal, session-id: uint }
  {
    duration: uint,
    block-height: uint,
    content-type: (string-ascii 50),
    timestamp: uint
  }
)

(define-map user-session-counter
  principal
  uint
)

(define-map daily-stats
  { day: uint, user: principal }
  {
    abandonment-count: uint,
    total-duration: uint
  }
)

(define-map content-type-stats
  (string-ascii 50)
  {
    total-abandonments: uint,
    unique-users: uint
  }
)

;; Private Functions
(define-private (get-current-day)
  (/ stacks-block-height u144)
)

(define-private (update-daily-stats (user principal) (duration uint))
  (let
    (
      (current-day (get-current-day))
      (existing-stats (default-to 
        { abandonment-count: u0, total-duration: u0 }
        (map-get? daily-stats { day: current-day, user: user })
      ))
    )
    (map-set daily-stats
      { day: current-day, user: user }
      {
        abandonment-count: (+ (get abandonment-count existing-stats) u1),
        total-duration: (+ (get total-duration existing-stats) duration)
      }
    )
  )
)

(define-private (update-content-type-stats (content-type (string-ascii 50)) (user principal))
  (let
    (
      (existing-stats (default-to
        { total-abandonments: u0, unique-users: u0 }
        (map-get? content-type-stats content-type)
      ))
    )
    (map-set content-type-stats
      content-type
      {
        total-abandonments: (+ (get total-abandonments existing-stats) u1),
        unique-users: (get unique-users existing-stats)
      }
    )
  )
)

(define-private (calculate-average (total uint) (count uint))
  (if (is-eq count u0)
    u0
    (/ total count)
  )
)

;; Public Functions
(define-public (record-abandonment (duration uint) (content-type (string-ascii 50)))
  (begin
    (asserts! (var-get contract-active) (err u105))
    (asserts! (<= duration threshold-duration) err-invalid-duration)
    (asserts! (> duration u0) err-invalid-duration)
    
    (let
      (
        (user tx-sender)
        (current-session-id (default-to u0 (map-get? user-session-counter user)))
        (new-session-id (+ current-session-id u1))
        (user-data (default-to
          {
            total-count: u0,
            last-abandonment-block: u0,
            total-duration-watched: u0,
            first-abandonment-block: stacks-block-height,
            average-duration: u0
          }
          (map-get? user-abandonments user)
        ))
        (new-total-count (+ (get total-count user-data) u1))
        (new-total-duration (+ (get total-duration-watched user-data) duration))
        (new-average (calculate-average new-total-duration new-total-count))
      )
      
      ;; Update session counter
      (map-set user-session-counter user new-session-id)
      
      ;; Store session details
      (map-set abandonment-sessions
        { user: user, session-id: new-session-id }
        {
          duration: duration,
          block-height: stacks-block-height,
          content-type: content-type,
          timestamp: burn-block-height
        }
      )
      
      ;; Update user stats
      (map-set user-abandonments
        user
        {
          total-count: new-total-count,
          last-abandonment-block: stacks-block-height,
          total-duration-watched: new-total-duration,
          first-abandonment-block: (get first-abandonment-block user-data),
          average-duration: new-average
        }
      )
      
      ;; Update global stats
      (var-set total-abandonments (+ (var-get total-abandonments) u1))
      (var-set global-watch-time (+ (var-get global-watch-time) duration))
      
      ;; Update daily stats
      (update-daily-stats user duration)
      
      ;; Update content type stats
      (update-content-type-stats content-type user)
      
      ;; Increment total users if this is first abandonment
      (if (is-eq (get total-count user-data) u0)
        (var-set total-users (+ (var-get total-users) u1))
        true
      )
      
      (ok new-session-id)
    )
  )
)

;; Read-only Functions
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-abandonments user))
)

(define-read-only (get-abandonment-count (user principal))
  (ok (get total-count (default-to
    { total-count: u0, last-abandonment-block: u0, total-duration-watched: u0, first-abandonment-block: u0, average-duration: u0 }
    (map-get? user-abandonments user)
  )))
)

(define-read-only (get-global-stats)
  (ok {
    total-abandonments: (var-get total-abandonments),
    total-users: (var-get total-users),
    global-watch-time: (var-get global-watch-time),
    average-per-user: (calculate-average (var-get total-abandonments) (var-get total-users))
  })
)

(define-read-only (get-session-details (user principal) (session-id uint))
  (ok (map-get? abandonment-sessions { user: user, session-id: session-id }))
)

(define-read-only (get-user-session-count (user principal))
  (ok (default-to u0 (map-get? user-session-counter user)))
)

(define-read-only (get-daily-stats (day uint) (user principal))
  (ok (map-get? daily-stats { day: day, user: user }))
)

(define-read-only (get-content-type-stats (content-type (string-ascii 50)))
  (ok (map-get? content-type-stats content-type))
)

(define-read-only (get-user-average-duration (user principal))
  (ok (get average-duration (default-to
    { total-count: u0, last-abandonment-block: u0, total-duration-watched: u0, first-abandonment-block: u0, average-duration: u0 }
    (map-get? user-abandonments user)
  )))
)

(define-read-only (is-contract-active)
  (ok (var-get contract-active))
)

;; Admin Functions
(define-public (toggle-contract-status)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-active (not (var-get contract-active)))
    (ok (var-get contract-active))
  )
)

(define-public (get-contract-info)
  (ok {
    owner: contract-owner,
    active: (var-get contract-active),
    threshold: threshold-duration,
    total-abandonments: (var-get total-abandonments),
    total-users: (var-get total-users)
  })
)

;; title: abandoned-trailer-counter
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

