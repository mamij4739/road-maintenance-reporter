;; Road Maintenance Reporter Contract
;; A decentralized system for incentivizing road damage reporting

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-severity (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-insufficient-stake (err u105))
(define-constant err-already-validated (err u106))
(define-constant err-invalid-status (err u107))
(define-constant err-duplicate-location (err u108))
(define-constant err-spam-prevention (err u109))
(define-constant err-not-validator (err u110))
(define-constant err-contract-paused (err u111))
(define-constant err-invalid-coordinates (err u112))

;; Status constants
(define-constant status-pending u1)
(define-constant status-verified u2)
(define-constant status-rejected u3)
(define-constant status-in-progress u4)
(define-constant status-resolved u5)

;; Severity levels
(define-constant severity-minor u1)
(define-constant severity-moderate u2)
(define-constant severity-severe u3)
(define-constant severity-critical u4)

;; Economic constants
(define-constant min-validator-stake u500000000) ;; 500 STX
(define-constant validation-fee u5000000) ;; 5 STX
(define-constant base-reward-minor u10000000) ;; 10 STX
(define-constant base-reward-moderate u25000000) ;; 25 STX
(define-constant base-reward-severe u50000000) ;; 50 STX
(define-constant base-reward-critical u100000000) ;; 100 STX
(define-constant duplicate-radius u100) ;; 100 meters
(define-constant min-report-interval u144) ;; blocks (~24 hours)

;; Data Variables
(define-data-var report-counter uint u0)
(define-data-var validator-counter uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var contract-paused bool false)
(define-data-var authority-address (optional principal) none)

;; Data Maps
(define-map reports
  uint
  {
    reporter: principal,
    latitude: int,
    longitude: int,
    severity: uint,
    description: (string-ascii 500),
    status: uint,
    validator: (optional principal),
    reward-amount: uint,
    submitted-at: uint,
    validated-at: (optional uint),
    resolved-at: (optional uint)
  }
)

(define-map reporter-stats
  principal
  {
    total-reports: uint,
    verified-reports: uint,
    rejected-reports: uint,
    total-earned: uint,
    reputation-score: int,
    last-report-block: uint
  }
)

(define-map validators
  principal
  {
    staked-amount: uint,
    validations-completed: uint,
    validations-correct: uint,
    reputation-score: int,
    is-active: bool,
    registered-at: uint
  }
)

(define-map location-reports
  {latitude: int, longitude: int}
  (list 50 uint)
)

(define-map authority-permissions
  principal
  bool
)

;; Private Functions
(define-private (calculate-reward (severity uint))
  (if (is-eq severity severity-minor)
    base-reward-minor
    (if (is-eq severity severity-moderate)
      base-reward-moderate
      (if (is-eq severity severity-severe)
        base-reward-severe
        base-reward-critical
      )
    )
  )
)

(define-private (calculate-distance (lat1 int) (lon1 int) (lat2 int) (lon2 int))
  (let
    (
      (lat-diff (if (> lat1 lat2) (- lat1 lat2) (- lat2 lat1)))
      (lon-diff (if (> lon1 lon2) (- lon1 lon2) (- lon2 lon1)))
    )
    (+ lat-diff lon-diff) ;; Simplified Manhattan distance
  )
)

(define-private (is-duplicate-location (lat int) (lon int))
  (let
    (
      (existing-reports (default-to (list) (map-get? location-reports {latitude: lat, longitude: lon})))
    )
    (> (len existing-reports) u0)
  )
)

(define-private (add-location-report (lat int) (lon int) (report-id uint))
  (let
    (
      (existing-reports (default-to (list) (map-get? location-reports {latitude: lat, longitude: lon})))
    )
    (map-set location-reports
      {latitude: lat, longitude: lon}
      (unwrap-panic (as-max-len? (append existing-reports report-id) u50))
    )
  )
)

(define-private (update-reporter-stats (reporter principal) (verified bool) (reward uint) (current-block uint))
  (let
    (
      (current-stats (default-to
        {total-reports: u0, verified-reports: u0, rejected-reports: u0, total-earned: u0, reputation-score: 0, last-report-block: u0}
        (map-get? reporter-stats reporter)
      ))
    )
    (map-set reporter-stats
      reporter
      {
        total-reports: (+ (get total-reports current-stats) u1),
        verified-reports: (if verified (+ (get verified-reports current-stats) u1) (get verified-reports current-stats)),
        rejected-reports: (if verified (get rejected-reports current-stats) (+ (get rejected-reports current-stats) u1)),
        total-earned: (+ (get total-earned current-stats) reward),
        reputation-score: (if verified (+ (get reputation-score current-stats) 10) (- (get reputation-score current-stats) 50)),
        last-report-block: current-block
      }
    )
  )
)

(define-private (is-valid-severity (severity uint))
  (or
    (is-eq severity severity-minor)
    (or
      (is-eq severity severity-moderate)
      (or
        (is-eq severity severity-severe)
        (is-eq severity severity-critical)
      )
    )
  )
)

;; Public Functions - Reporting
(define-public (submit-report (latitude int) (longitude int) (severity uint) (description (string-ascii 500)))
  (let
    (
      (report-id (+ (var-get report-counter) u1))
      (reporter tx-sender)
      (current-block stacks-block-height)
      (current-stats (default-to
        {total-reports: u0, verified-reports: u0, rejected-reports: u0, total-earned: u0, reputation-score: 0, last-report-block: u0}
        (map-get? reporter-stats reporter)
      ))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-valid-severity severity) err-invalid-severity)
    (asserts! (and (>= latitude -90000000) (<= latitude 90000000)) err-invalid-coordinates)
    (asserts! (and (>= longitude -180000000) (<= longitude 180000000)) err-invalid-coordinates)
    (asserts! (not (is-duplicate-location latitude longitude)) err-duplicate-location)
    (asserts! 
      (>= (- current-block (get last-report-block current-stats)) min-report-interval)
      err-spam-prevention
    )
    
    (map-set reports
      report-id
      {
        reporter: reporter,
        latitude: latitude,
        longitude: longitude,
        severity: severity,
        description: description,
        status: status-pending,
        validator: none,
        reward-amount: u0,
        submitted-at: current-block,
        validated-at: none,
        resolved-at: none
      }
    )
    
    (add-location-report latitude longitude report-id)
    (var-set report-counter report-id)
    (ok report-id)
  )
)

;; Public Functions - Validation
(define-public (register-validator (stake-amount uint))
  (let
    (
      (validator tx-sender)
      (current-block stacks-block-height)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (>= stake-amount min-validator-stake) err-insufficient-stake)
    (asserts! (is-none (map-get? validators validator)) err-already-exists)
    
    (try! (stx-transfer? stake-amount validator (as-contract tx-sender)))
    
    (map-set validators
      validator
      {
        staked-amount: stake-amount,
        validations-completed: u0,
        validations-correct: u0,
        reputation-score: 0,
        is-active: true,
        registered-at: current-block
      }
    )
    (var-set validator-counter (+ (var-get validator-counter) u1))
    (ok true)
  )
)

(define-public (validate-report (report-id uint) (approved bool))
  (let
    (
      (validator tx-sender)
      (current-block stacks-block-height)
      (report (unwrap! (map-get? reports report-id) err-not-found))
      (validator-info (unwrap! (map-get? validators validator) err-not-validator))
      (reward-amount (calculate-reward (get severity report)))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (get is-active validator-info) err-unauthorized)
    (asserts! (is-eq (get status report) status-pending) err-already-validated)
    
    (if approved
      (begin
        (try! (as-contract (stx-transfer? reward-amount tx-sender (get reporter report))))
        (map-set reports
          report-id
          (merge report {
            status: status-verified,
            validator: (some validator),
            reward-amount: reward-amount,
            validated-at: (some current-block)
          })
        )
        (update-reporter-stats (get reporter report) true reward-amount current-block)
        (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward-amount))
      )
      (begin
        (map-set reports
          report-id
          (merge report {
            status: status-rejected,
            validator: (some validator),
            validated-at: (some current-block)
          })
        )
        (update-reporter-stats (get reporter report) false u0 current-block)
      )
    )
    
    (map-set validators
      validator
      (merge validator-info {
        validations-completed: (+ (get validations-completed validator-info) u1),
        validations-correct: (+ (get validations-correct validator-info) u1),
        reputation-score: (+ (get reputation-score validator-info) 5)
      })
    )
    
    (ok true)
  )
)

;; Public Functions - Authority Actions
(define-public (mark-in-progress (report-id uint))
  (let
    (
      (report (unwrap! (map-get? reports report-id) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-some (var-get authority-address)) err-unauthorized)
    (asserts! (is-eq tx-sender (unwrap-panic (var-get authority-address))) err-unauthorized)
    (asserts! (is-eq (get status report) status-verified) err-invalid-status)
    
    (map-set reports
      report-id
      (merge report {status: status-in-progress})
    )
    (ok true)
  )
)

(define-public (mark-resolved (report-id uint))
  (let
    (
      (current-block stacks-block-height)
      (report (unwrap! (map-get? reports report-id) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-some (var-get authority-address)) err-unauthorized)
    (asserts! (is-eq tx-sender (unwrap-panic (var-get authority-address))) err-unauthorized)
    (asserts! (is-eq (get status report) status-in-progress) err-invalid-status)
    
    (map-set reports
      report-id
      (merge report {
        status: status-resolved,
        resolved-at: (some current-block)
      })
    )
    (ok true)
  )
)

;; Public Functions - Administrative
(define-public (set-authority (authority principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set authority-address (some authority))
    (ok true)
  )
)

(define-public (pause-contract (paused bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused paused)
    (ok true)
  )
)

(define-public (withdraw-validator-stake)
  (let
    (
      (validator tx-sender)
      (validator-info (unwrap! (map-get? validators validator) err-not-validator))
      (stake-amount (get staked-amount validator-info))
    )
    (asserts! (get is-active validator-info) err-unauthorized)
    
    (try! (as-contract (stx-transfer? stake-amount tx-sender validator)))
    
    (map-set validators
      validator
      (merge validator-info {
        staked-amount: u0,
        is-active: false
      })
    )
    (ok stake-amount)
  )
)

;; Read-only Functions
(define-read-only (get-report (report-id uint))
  (ok (map-get? reports report-id))
)

(define-read-only (get-reporter-stats (reporter principal))
  (ok (map-get? reporter-stats reporter))
)

(define-read-only (get-validator-info (validator principal))
  (ok (map-get? validators validator))
)

(define-read-only (get-location-reports (latitude int) (longitude int))
  (ok (map-get? location-reports {latitude: latitude, longitude: longitude}))
)

(define-read-only (get-contract-stats)
  (ok {
    total-reports: (var-get report-counter),
    total-validators: (var-get validator-counter),
    total-rewards-distributed: (var-get total-rewards-distributed),
    is-paused: (var-get contract-paused)
  })
)

(define-read-only (get-reward-for-severity (severity uint))
  (ok (calculate-reward severity))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-authority)
  (ok (var-get authority-address))
)

