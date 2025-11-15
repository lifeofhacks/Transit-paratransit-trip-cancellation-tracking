;; title: trip-cancellation-tracker
;; version: 1.0.0
;; summary: Track cancellation patterns, monitor late cancellations, implement penalty policies, optimize scheduling, and improve service reliability
;; description: Accessible transportation platform monitoring cancellation patterns, implementing policies, and optimizing service efficiency

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-trip-not-found (err u102))
(define-constant err-trip-exists (err u103))
(define-constant err-already-cancelled (err u104))
(define-constant err-already-completed (err u105))
(define-constant err-rider-suspended (err u106))
(define-constant err-invalid-time (err u107))
(define-constant err-rider-not-found (err u108))

;; Late cancellation window (2 hours = 7200 seconds)
(define-constant late-cancellation-window u7200)
(define-constant warning-threshold u3)
(define-constant suspension-threshold u5)
(define-constant suspension-duration u2592000) ;; 30 days in seconds

;; data vars
(define-data-var trip-counter uint u0)

;; data maps
(define-map trips
  uint
  {
    rider: principal,
    pickup-time: uint,
    route: (string-ascii 50),
    status: (string-ascii 20),
    scheduled-at: uint,
    cancelled-at: (optional uint),
    cancellation-reason: (optional (string-ascii 100)),
    is-late-cancellation: bool
  }
)

(define-map rider-stats
  principal
  {
    total-trips: uint,
    cancelled-trips: uint,
    late-cancellations: uint,
    completed-trips: uint,
    warning-count: uint,
    suspended-until: uint,
    last-violation: uint
  }
)

(define-map authorized-operators principal bool)

;; Initialize contract owner as authorized operator
(map-set authorized-operators contract-owner true)

;; private functions
(define-private (is-authorized (caller principal))
  (or 
    (is-eq caller contract-owner)
    (default-to false (map-get? authorized-operators caller))
  )
)

(define-private (is-late-cancellation (pickup-time uint) (cancel-time uint))
  (let
    ((time-until-pickup (- pickup-time cancel-time)))
    (< time-until-pickup late-cancellation-window)
  )
)

(define-private (get-or-create-rider-stats (rider principal))
  (default-to
    {
      total-trips: u0,
      cancelled-trips: u0,
      late-cancellations: u0,
      completed-trips: u0,
      warning-count: u0,
      suspended-until: u0,
      last-violation: u0
    }
    (map-get? rider-stats rider)
  )
)

(define-private (calculate-penalty (late-count uint))
  (if (>= late-count suspension-threshold)
    suspension-duration
    u0
  )
)

;; public functions
(define-public (add-authorized-operator (operator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-operators operator true))
  )
)

(define-public (remove-authorized-operator (operator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-delete authorized-operators operator))
  )
)

(define-public (register-trip (trip-id uint) (rider principal) (pickup-time uint) (route (string-ascii 50)))
  (let
    (
      (caller tx-sender)
      (current-time block-height)
      (rider-info (get-or-create-rider-stats rider))
    )
    (asserts! (is-authorized caller) err-not-authorized)
    (asserts! (is-none (map-get? trips trip-id)) err-trip-exists)
    (asserts! (> pickup-time current-time) err-invalid-time)
    (asserts! (is-eq (get suspended-until rider-info) u0) err-rider-suspended)
    
    (map-set trips trip-id {
      rider: rider,
      pickup-time: pickup-time,
      route: route,
      status: "scheduled",
      scheduled-at: current-time,
      cancelled-at: none,
      cancellation-reason: none,
      is-late-cancellation: false
    })
    
    (map-set rider-stats rider
      (merge rider-info { total-trips: (+ (get total-trips rider-info) u1) })
    )
    
    (var-set trip-counter (+ (var-get trip-counter) u1))
    (ok trip-id)
  )
)

(define-public (cancel-trip (trip-id uint) (reason (string-ascii 100)))
  (let
    (
      (trip (unwrap! (map-get? trips trip-id) err-trip-not-found))
      (caller tx-sender)
      (current-time block-height)
      (rider (get rider trip))
      (rider-info (get-or-create-rider-stats rider))
      (is-late (is-late-cancellation (get pickup-time trip) current-time))
    )
    (asserts! (or (is-authorized caller) (is-eq caller rider)) err-not-authorized)
    (asserts! (is-eq (get status trip) "scheduled") err-already-cancelled)
    
    ;; Update trip status
    (map-set trips trip-id
      (merge trip {
        status: "cancelled",
        cancelled-at: (some current-time),
        cancellation-reason: (some reason),
        is-late-cancellation: is-late
      })
    )
    
    ;; Update rider statistics
    (let
      (
        (new-cancelled (+ (get cancelled-trips rider-info) u1))
        (new-late-cancellations (if is-late (+ (get late-cancellations rider-info) u1) (get late-cancellations rider-info)))
        (new-warnings (if (and is-late (>= new-late-cancellations warning-threshold)) (+ (get warning-count rider-info) u1) (get warning-count rider-info)))
        (penalty-duration (calculate-penalty new-late-cancellations))
        (new-suspended-until (if (> penalty-duration u0) (+ current-time penalty-duration) u0))
      )
      (map-set rider-stats rider {
        total-trips: (get total-trips rider-info),
        cancelled-trips: new-cancelled,
        late-cancellations: new-late-cancellations,
        completed-trips: (get completed-trips rider-info),
        warning-count: new-warnings,
        suspended-until: new-suspended-until,
        last-violation: (if is-late current-time (get last-violation rider-info))
      })
    )
    
    (ok is-late)
  )
)

(define-public (complete-trip (trip-id uint))
  (let
    (
      (trip (unwrap! (map-get? trips trip-id) err-trip-not-found))
      (caller tx-sender)
      (rider (get rider trip))
      (rider-info (get-or-create-rider-stats rider))
    )
    (asserts! (is-authorized caller) err-not-authorized)
    (asserts! (is-eq (get status trip) "scheduled") err-already-completed)
    
    (map-set trips trip-id (merge trip { status: "completed" }))
    
    (map-set rider-stats rider
      (merge rider-info { completed-trips: (+ (get completed-trips rider-info) u1) })
    )
    
    (ok true)
  )
)

(define-public (reset-rider-violations (rider principal))
  (let
    ((rider-info (unwrap! (map-get? rider-stats rider) err-rider-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (ok (map-set rider-stats rider
      (merge rider-info {
        late-cancellations: u0,
        warning-count: u0,
        suspended-until: u0
      })
    ))
  )
)

(define-public (update-suspension (rider principal) (suspended-until uint))
  (let
    ((rider-info (unwrap! (map-get? rider-stats rider) err-rider-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (ok (map-set rider-stats rider
      (merge rider-info { suspended-until: suspended-until })
    ))
  )
)

;; read only functions
(define-read-only (get-trip-details (trip-id uint))
  (ok (map-get? trips trip-id))
)

(define-read-only (get-rider-statistics (rider principal))
  (ok (map-get? rider-stats rider))
)

(define-read-only (check-eligibility (rider principal))
  (let
    (
      (rider-info (get-or-create-rider-stats rider))
      (current-time block-height)
    )
    (ok (or 
      (is-eq (get suspended-until rider-info) u0)
      (> current-time (get suspended-until rider-info))
    ))
  )
)

(define-read-only (is-operator-authorized (operator principal))
  (ok (is-authorized operator))
)

(define-read-only (get-cancellation-rate (rider principal))
  (let
    ((rider-info (get-or-create-rider-stats rider)))
    (if (> (get total-trips rider-info) u0)
      (ok (/ (* (get cancelled-trips rider-info) u100) (get total-trips rider-info)))
      (ok u0)
    )
  )
)

(define-read-only (get-late-cancellation-rate (rider principal))
  (let
    ((rider-info (get-or-create-rider-stats rider)))
    (if (> (get total-trips rider-info) u0)
      (ok (/ (* (get late-cancellations rider-info) u100) (get total-trips rider-info)))
      (ok u0)
    )
  )
)

(define-read-only (get-trip-counter)
  (ok (var-get trip-counter))
)

(define-read-only (get-policy-parameters)
  (ok {
    late-cancellation-window: late-cancellation-window,
    warning-threshold: warning-threshold,
    suspension-threshold: suspension-threshold,
    suspension-duration: suspension-duration
  })
)

