;; Rewatch Comfort Show Probability Engine
;; Predicts likelihood of watching The Office again instead of new content

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-input (err u201))
(define-constant err-not-found (err u202))
(define-constant err-overflow (err u203))
(define-constant max-probability u100)
(define-constant base-probability u50)

;; Data Variables
(define-data-var total-rewatches uint u0)
(define-data-var total-new-content-views uint u0)
(define-data-var unique-users uint u0)
(define-data-var contract-paused bool false)
(define-data-var global-rewatch-rate uint u0)

;; Data Maps
(define-map user-viewing-history
  principal
  {
    total-rewatches: uint,
    total-new-content: uint,
    last-rewatch-block: uint,
    last-new-content-block: uint,
    rewatch-streak: uint,
    probability-score: uint,
    total-sessions: uint
  }
)

(define-map comfort-show-catalog
  (string-ascii 100)
  {
    total-views: uint,
    unique-viewers: uint,
    popularity-score: uint
  }
)

(define-map user-show-preferences
  { user: principal, show-name: (string-ascii 100) }
  {
    watch-count: uint,
    last-watched-block: uint,
    favorite: bool
  }
)

(define-map viewing-sessions
  { user: principal, session-id: uint }
  {
    content-type: (string-ascii 20),
    show-name: (string-ascii 100),
    block-height: uint,
    was-rewatch: bool
  }
)

(define-map user-session-ids
  principal
  uint
)

(define-map weekly-stats
  { week: uint, user: principal }
  {
    rewatch-count: uint,
    new-content-count: uint,
    probability-average: uint
  }
)

;; Private Functions
(define-private (get-current-week)
  (/ stacks-block-height u1008)
)

(define-private (calculate-probability (rewatches uint) (new-content uint))
  (let
    (
      (total-views (+ rewatches new-content))
    )
    (if (is-eq total-views u0)
      base-probability
      (let
        (
          (raw-probability (/ (* rewatches u100) total-views))
        )
        (if (> raw-probability max-probability)
          max-probability
          raw-probability
        )
      )
    )
  )
)

(define-private (update-weekly-stats (user principal) (is-rewatch bool) (probability uint))
  (let
    (
      (current-week (get-current-week))
      (existing-stats (default-to
        { rewatch-count: u0, new-content-count: u0, probability-average: u0 }
        (map-get? weekly-stats { week: current-week, user: user })
      ))
    )
    (map-set weekly-stats
      { week: current-week, user: user }
      {
        rewatch-count: (if is-rewatch (+ (get rewatch-count existing-stats) u1) (get rewatch-count existing-stats)),
        new-content-count: (if is-rewatch (get new-content-count existing-stats) (+ (get new-content-count existing-stats) u1)),
        probability-average: probability
      }
    )
  )
)

(define-private (calculate-streak-bonus (streak uint))
  (if (>= streak u5)
    u20
    (if (>= streak u3)
      u10
      u0
    )
  )
)

(define-private (update-show-catalog (show-name (string-ascii 100)) (user principal))
  (let
    (
      (existing-data (default-to
        { total-views: u0, unique-viewers: u0, popularity-score: u0 }
        (map-get? comfort-show-catalog show-name)
      ))
      (new-total-views (+ (get total-views existing-data) u1))
    )
    (map-set comfort-show-catalog
      show-name
      {
        total-views: new-total-views,
        unique-viewers: (get unique-viewers existing-data),
        popularity-score: (/ new-total-views u10)
      }
    )
  )
)

;; Public Functions
(define-public (record-rewatch (show-name (string-ascii 100)))
  (begin
    (asserts! (not (var-get contract-paused)) (err u204))
    (asserts! (> (len show-name) u0) err-invalid-input)
    
    (let
      (
        (user tx-sender)
        (session-id (+ (default-to u0 (map-get? user-session-ids user)) u1))
        (user-data (default-to
          {
            total-rewatches: u0,
            total-new-content: u0,
            last-rewatch-block: u0,
            last-new-content-block: u0,
            rewatch-streak: u0,
            probability-score: base-probability,
            total-sessions: u0
          }
          (map-get? user-viewing-history user)
        ))
        (new-rewatch-count (+ (get total-rewatches user-data) u1))
        (new-streak (+ (get rewatch-streak user-data) u1))
        (new-probability (calculate-probability new-rewatch-count (get total-new-content user-data)))
        (adjusted-probability (+ new-probability (calculate-streak-bonus new-streak)))
        (final-probability (if (> adjusted-probability max-probability) max-probability adjusted-probability))
      )
      
      ;; Update session tracking
      (map-set user-session-ids user session-id)
      (map-set viewing-sessions
        { user: user, session-id: session-id }
        {
          content-type: "rewatch",
          show-name: show-name,
          block-height: stacks-block-height,
          was-rewatch: true
        }
      )
      
      ;; Update user viewing history
      (map-set user-viewing-history
        user
        {
          total-rewatches: new-rewatch-count,
          total-new-content: (get total-new-content user-data),
          last-rewatch-block: stacks-block-height,
          last-new-content-block: (get last-new-content-block user-data),
          rewatch-streak: new-streak,
          probability-score: final-probability,
          total-sessions: (+ (get total-sessions user-data) u1)
        }
      )
      
      ;; Update show preferences
      (let
        (
          (show-pref (default-to
            { watch-count: u0, last-watched-block: u0, favorite: false }
            (map-get? user-show-preferences { user: user, show-name: show-name })
          ))
        )
        (map-set user-show-preferences
          { user: user, show-name: show-name }
          {
            watch-count: (+ (get watch-count show-pref) u1),
            last-watched-block: stacks-block-height,
            favorite: (>= (+ (get watch-count show-pref) u1) u5)
          }
        )
      )
      
      ;; Update global stats
      (var-set total-rewatches (+ (var-get total-rewatches) u1))
      (update-show-catalog show-name user)
      (update-weekly-stats user true final-probability)
      
      ;; Track new users
      (if (is-eq (get total-sessions user-data) u0)
        (var-set unique-users (+ (var-get unique-users) u1))
        true
      )
      
      (ok final-probability)
    )
  )
)

(define-public (record-new-content (show-name (string-ascii 100)))
  (begin
    (asserts! (not (var-get contract-paused)) (err u204))
    (asserts! (> (len show-name) u0) err-invalid-input)
    
    (let
      (
        (user tx-sender)
        (session-id (+ (default-to u0 (map-get? user-session-ids user)) u1))
        (user-data (default-to
          {
            total-rewatches: u0,
            total-new-content: u0,
            last-rewatch-block: u0,
            last-new-content-block: u0,
            rewatch-streak: u0,
            probability-score: base-probability,
            total-sessions: u0
          }
          (map-get? user-viewing-history user)
        ))
        (new-content-count (+ (get total-new-content user-data) u1))
        (new-probability (calculate-probability (get total-rewatches user-data) new-content-count))
      )
      
      ;; Reset rewatch streak
      (map-set user-session-ids user session-id)
      (map-set viewing-sessions
        { user: user, session-id: session-id }
        {
          content-type: "new",
          show-name: show-name,
          block-height: stacks-block-height,
          was-rewatch: false
        }
      )
      
      ;; Update user stats
      (map-set user-viewing-history
        user
        {
          total-rewatches: (get total-rewatches user-data),
          total-new-content: new-content-count,
          last-rewatch-block: (get last-rewatch-block user-data),
          last-new-content-block: stacks-block-height,
          rewatch-streak: u0,
          probability-score: new-probability,
          total-sessions: (+ (get total-sessions user-data) u1)
        }
      )
      
      ;; Update global stats
      (var-set total-new-content-views (+ (var-get total-new-content-views) u1))
      (update-weekly-stats user false new-probability)
      
      (ok new-probability)
    )
  )
)

;; Read-only Functions
(define-read-only (get-rewatch-probability (user principal))
  (ok (get probability-score (default-to
    { total-rewatches: u0, total-new-content: u0, last-rewatch-block: u0, last-new-content-block: u0, rewatch-streak: u0, probability-score: base-probability, total-sessions: u0 }
    (map-get? user-viewing-history user)
  )))
)

(define-read-only (get-user-history (user principal))
  (ok (map-get? user-viewing-history user))
)

(define-read-only (get-comfort-show-count (user principal))
  (ok (get total-rewatches (default-to
    { total-rewatches: u0, total-new-content: u0, last-rewatch-block: u0, last-new-content-block: u0, rewatch-streak: u0, probability-score: base-probability, total-sessions: u0 }
    (map-get? user-viewing-history user)
  )))
)

(define-read-only (get-show-stats (show-name (string-ascii 100)))
  (ok (map-get? comfort-show-catalog show-name))
)

(define-read-only (get-user-show-preference (user principal) (show-name (string-ascii 100)))
  (ok (map-get? user-show-preferences { user: user, show-name: show-name }))
)

(define-read-only (get-session-details (user principal) (session-id uint))
  (ok (map-get? viewing-sessions { user: user, session-id: session-id }))
)

(define-read-only (get-weekly-stats (week uint) (user principal))
  (ok (map-get? weekly-stats { week: week, user: user }))
)

(define-read-only (get-global-stats)
  (ok {
    total-rewatches: (var-get total-rewatches),
    total-new-content: (var-get total-new-content-views),
    unique-users: (var-get unique-users),
    global-rewatch-rate: (calculate-probability (var-get total-rewatches) (var-get total-new-content-views))
  })
)

(define-read-only (get-rewatch-streak (user principal))
  (ok (get rewatch-streak (default-to
    { total-rewatches: u0, total-new-content: u0, last-rewatch-block: u0, last-new-content-block: u0, rewatch-streak: u0, probability-score: base-probability, total-sessions: u0 }
    (map-get? user-viewing-history user)
  )))
)

;; Admin Functions
(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; title: rewatch-comfort-show-probability-engine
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

