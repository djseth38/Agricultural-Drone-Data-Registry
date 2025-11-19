(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-data (err u104))
(define-constant err-insufficient-payment (err u105))
(define-constant err-invalid-rating (err u106))
(define-constant err-already-rated (err u107))
(define-constant err-no-data-access (err u108))
(define-constant err-cannot-rate-own-flight (err u109))
(define-constant err-batch-not-found (err u400))
(define-constant err-batch-already-finalized (err u401))
(define-constant err-invalid-merkle-root (err u402))
(define-constant err-batch-empty (err u403))
(define-constant err-batch-full (err u404))
(define-constant err-batch-not-finalized (err u405))
(define-constant max-batch-size u100)

(define-data-var next-flight-id uint u1)
(define-data-var next-operator-id uint u1)
(define-data-var registration-fee uint u1000000)
(define-data-var data-access-fee uint u500000)
(define-data-var contract-paused bool false)
(define-data-var batch-counter uint u0)

(define-map operators
    uint 
    {
        address: principal,
        name: (string-ascii 64),
        license: (string-ascii 32),
        registration-block: uint,
        active: bool
    }
)

(define-map operator-by-address principal uint)

(define-map flights
    uint
    {
        operator-id: uint,
        drone-id: (string-ascii 32),
        location: {latitude: int, longitude: int},
        altitude: uint,
        flight-date: uint,
        duration: uint,
        crop-type: (string-ascii 32),
        field-size: uint,
        weather-conditions: (string-ascii 64),
        data-hash: (buff 32),
        verified: bool,
        public-access: bool
    }
)

(define-map crop-analysis
    uint
    {
        flight-id: uint,
        ndvi-average: uint,
        ndvi-min: uint,
        ndvi-max: uint,
        moisture-level: uint,
        pest-detected: bool,
        disease-detected: bool,
        growth-stage: (string-ascii 32),
        yield-estimate: uint,
        recommendations: (string-ascii 256),
        confidence-score: uint
    }
)

(define-map data-access-log
    {buyer: principal, flight-id: uint}
    {
        purchase-block: uint,
        amount-paid: uint
    }
)

(define-map flight-ratings
    {rater: principal, flight-id: uint}
    {
        rating: uint,
        timestamp: uint
    }
)

(define-map operator-reputation
    principal
    {
        total-rating: uint,
        rating-count: uint
    }
)

(define-map flight-batches
    uint
    {
        creator: principal,
        created-at: uint,
        merkle-root: (buff 32),
        flight-count: uint,
        is-finalized: bool
    }
)

(define-map batch-flights
    {batch-id: uint, index: uint}
    {flight-id: uint}
)

(define-map merkle-roots
    (buff 32)
    {batch-id: uint, verified: bool}
)

(define-read-only (get-contract-info)
    {
        next-flight-id: (var-get next-flight-id),
        next-operator-id: (var-get next-operator-id),
        registration-fee: (var-get registration-fee),
        data-access-fee: (var-get data-access-fee),
        contract-paused: (var-get contract-paused),
        total-operators: (- (var-get next-operator-id) u1),
        total-flights: (- (var-get next-flight-id) u1)
    }
)

(define-read-only (get-operator (operator-id uint))
    (map-get? operators operator-id)
)

(define-read-only (get-operator-by-address (address principal))
    (match (map-get? operator-by-address address)
        operator-id (map-get? operators operator-id)
        none
    )
)

(define-read-only (get-flight (flight-id uint))
    (map-get? flights flight-id)
)

(define-read-only (get-crop-analysis (flight-id uint))
    (map-get? crop-analysis flight-id)
)

(define-read-only (get-public-flight-data (flight-id uint))
    (match (map-get? flights flight-id)
        flight (if (get public-access flight)
                   (some flight)
                   none)
        none
    )
)

(define-read-only (has-data-access (buyer principal) (flight-id uint))
    (match (map-get? flights flight-id)
        flight (or 
                (get public-access flight)
                (is-some (map-get? data-access-log {buyer: buyer, flight-id: flight-id}))
                (is-eq buyer (get address (unwrap! (map-get? operators (get operator-id flight)) false))))
        false
    )
)

(define-read-only (get-flight-count-by-operator (operator-id uint))
    (fold check-operator-flight 
          (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10 u11 u12 u13 u14 u15 u16 u17 u18 u19 u20)
          {target-operator: operator-id, count: u0, current-id: u1})
)

(define-read-only (get-operator-reputation (operator principal))
    (let ((rep (default-to {total-rating: u0, rating-count: u0}
                           (map-get? operator-reputation operator)))
          (count (get rating-count rep)))
        (if (> count u0)
            {
                average-rating: (/ (get total-rating rep) count),
                total-ratings: count
            }
            {
                average-rating: u0,
                total-ratings: u0
            }
        )
    )
)

(define-read-only (get-flight-rating (rater principal) (flight-id uint))
    (map-get? flight-ratings {rater: rater, flight-id: flight-id})
)

(define-read-only (has-user-rated (rater principal) (flight-id uint))
    (is-some (map-get? flight-ratings {rater: rater, flight-id: flight-id}))
)

(define-read-only (get-batch-info (batch-id uint))
    (map-get? flight-batches batch-id)
)

(define-read-only (get-batch-flights (batch-id uint) (index uint))
    (map-get? batch-flights {batch-id: batch-id, index: index})
)

(define-read-only (get-batch-by-merkle-root (root (buff 32)))
    (map-get? merkle-roots root)
)

(define-read-only (get-current-batch-id)
    (var-get batch-counter)
)

(define-private (check-operator-flight (item uint) (data {target-operator: uint, count: uint, current-id: uint}))
    (let ((flight (map-get? flights (get current-id data))))
        (merge data {
            count: (if (and (is-some flight) 
                           (is-eq (get operator-id (unwrap-panic flight)) (get target-operator data)))
                      (+ (get count data) u1)
                      (get count data)),
            current-id: (+ (get current-id data) u1)
        })
    )
)

(define-private (user-has-data-access (user principal) (flight-id uint))
    (is-some (map-get? data-access-log {buyer: user, flight-id: flight-id}))
)

(define-private (update-operator-reputation (operator-address principal) (new-rating uint))
    (let ((current-rep (default-to {total-rating: u0, rating-count: u0}
                                   (map-get? operator-reputation operator-address))))
        (map-set operator-reputation operator-address {
            total-rating: (+ (get total-rating current-rep) new-rating),
            rating-count: (+ (get rating-count current-rep) u1)
        })
    )
)

(define-public (rate-flight (flight-id uint) (rating uint))
    (let ((flight (unwrap! (map-get? flights flight-id) err-not-found))
          (operator-address (get address (unwrap! (map-get? operators (get operator-id flight)) err-not-found)))
          (rating-key {rater: tx-sender, flight-id: flight-id}))
        (asserts! (not (var-get contract-paused)) err-unauthorized)
        (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
        (asserts! (not (is-eq tx-sender operator-address)) err-cannot-rate-own-flight)
        (asserts! (user-has-data-access tx-sender flight-id) err-no-data-access)
        (asserts! (is-none (map-get? flight-ratings rating-key)) err-already-rated)
        
        (map-set flight-ratings rating-key {
            rating: rating,
            timestamp: block-height
        })
        
        (update-operator-reputation operator-address rating)
        (ok true)
    )
)

(define-public (register-operator (name (string-ascii 64)) (license (string-ascii 32)))
    (let ((operator-id (var-get next-operator-id))
          (current-block block-height))
        (asserts! (not (var-get contract-paused)) err-unauthorized)
        (asserts! (is-none (map-get? operator-by-address tx-sender)) err-already-exists)
        (asserts! (> (len name) u0) err-invalid-data)
        (asserts! (> (len license) u0) err-invalid-data)
        
        (try! (stx-transfer? (var-get registration-fee) tx-sender contract-owner))
        
        (map-set operators operator-id {
            address: tx-sender,
            name: name,
            license: license,
            registration-block: current-block,
            active: true
        })
        
        (map-set operator-by-address tx-sender operator-id)
        (var-set next-operator-id (+ operator-id u1))
        (ok operator-id)
    )
)

(define-public (update-operator-status (operator-id uint) (active bool))
    (let ((operator (unwrap! (map-get? operators operator-id) err-not-found)))
        (asserts! (or (is-eq tx-sender contract-owner) 
                     (is-eq tx-sender (get address operator))) err-unauthorized)
        
        (map-set operators operator-id (merge operator {active: active}))
        (ok true)
    )
)

(define-public (log-flight 
    (drone-id (string-ascii 32))
    (latitude int)
    (longitude int)
    (altitude uint)
    (duration uint)
    (crop-type (string-ascii 32))
    (field-size uint)
    (weather-conditions (string-ascii 64))
    (data-hash (buff 32))
    (public-access bool))
    
    (let ((flight-id (var-get next-flight-id))
          (operator-id (unwrap! (map-get? operator-by-address tx-sender) err-unauthorized))
          (operator (unwrap! (map-get? operators operator-id) err-unauthorized)))
        
        (asserts! (not (var-get contract-paused)) err-unauthorized)
        (asserts! (get active operator) err-unauthorized)
        (asserts! (> (len drone-id) u0) err-invalid-data)
        (asserts! (> (len crop-type) u0) err-invalid-data)
        (asserts! (> altitude u0) err-invalid-data)
        (asserts! (> duration u0) err-invalid-data)
        (asserts! (> field-size u0) err-invalid-data)
        
        (map-set flights flight-id {
            operator-id: operator-id,
            drone-id: drone-id,
            location: {latitude: latitude, longitude: longitude},
            altitude: altitude,
            flight-date: block-height,
            duration: duration,
            crop-type: crop-type,
            field-size: field-size,
            weather-conditions: weather-conditions,
            data-hash: data-hash,
            verified: false,
            public-access: public-access
        })
        
        (var-set next-flight-id (+ flight-id u1))
        (ok flight-id)
    )
)

(define-public (add-crop-analysis
    (flight-id uint)
    (ndvi-average uint)
    (ndvi-min uint)
    (ndvi-max uint)
    (moisture-level uint)
    (pest-detected bool)
    (disease-detected bool)
    (growth-stage (string-ascii 32))
    (yield-estimate uint)
    (recommendations (string-ascii 256))
    (confidence-score uint))
    
    (let ((flight (unwrap! (map-get? flights flight-id) err-not-found))
          (operator-id (unwrap! (map-get? operator-by-address tx-sender) err-unauthorized))
          (operator (unwrap! (map-get? operators operator-id) err-unauthorized)))
        
        (asserts! (not (var-get contract-paused)) err-unauthorized)
        (asserts! (get active operator) err-unauthorized)
        (asserts! (is-eq (get operator-id flight) operator-id) err-unauthorized)
        (asserts! (<= confidence-score u100) err-invalid-data)
        (asserts! (<= ndvi-min ndvi-max) err-invalid-data)
        (asserts! (> (len growth-stage) u0) err-invalid-data)
        
        (map-set crop-analysis flight-id {
            flight-id: flight-id,
            ndvi-average: ndvi-average,
            ndvi-min: ndvi-min,
            ndvi-max: ndvi-max,
            moisture-level: moisture-level,
            pest-detected: pest-detected,
            disease-detected: disease-detected,
            growth-stage: growth-stage,
            yield-estimate: yield-estimate,
            recommendations: recommendations,
            confidence-score: confidence-score
        })
        
        (ok true)
    )
)

(define-public (verify-flight (flight-id uint))
    (let ((flight (unwrap! (map-get? flights flight-id) err-not-found)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set flights flight-id (merge flight {verified: true}))
        (ok true)
    )
)

(define-public (purchase-flight-data (flight-id uint))
    (let ((flight (unwrap! (map-get? flights flight-id) err-not-found))
          (operator-id (get operator-id flight))
          (operator (unwrap! (map-get? operators operator-id) err-not-found))
          (access-fee (var-get data-access-fee)))
        
        (asserts! (not (var-get contract-paused)) err-unauthorized)
        (asserts! (not (get public-access flight)) err-invalid-data)
        (asserts! (not (is-eq tx-sender (get address operator))) err-invalid-data)
        (asserts! (is-none (map-get? data-access-log {buyer: tx-sender, flight-id: flight-id})) err-already-exists)
        
        (try! (stx-transfer? access-fee tx-sender (get address operator)))
        
        (map-set data-access-log {buyer: tx-sender, flight-id: flight-id} {
            purchase-block: block-height,
            amount-paid: access-fee
        })
        
        (ok true)
    )
)

(define-public (set-registration-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set registration-fee new-fee)
        (ok true)
    )
)

(define-public (set-data-access-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set data-access-fee new-fee)
        (ok true)
    )
)

(define-public (pause-contract)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set contract-paused true)
        (ok true)
    )
)

(define-public (unpause-contract)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set contract-paused false)
        (ok true)
    )
)

(define-public (create-flight-batch)
    (let ((batch-id (+ (var-get batch-counter) u1)))
        (asserts! (not (var-get contract-paused)) err-unauthorized)
        (asserts! (is-some (map-get? operator-by-address tx-sender)) err-unauthorized)
        
        (map-set flight-batches batch-id {
            creator: tx-sender,
            created-at: block-height,
            merkle-root: 0x0000000000000000000000000000000000000000000000000000000000000000,
            flight-count: u0,
            is-finalized: false
        })
        
        (var-set batch-counter batch-id)
        (ok batch-id)
    )
)

(define-public (add-flight-to-batch (batch-id uint) (flight-id uint))
    (let (
            (batch (unwrap! (map-get? flight-batches batch-id) err-batch-not-found))
            (flight (unwrap! (map-get? flights flight-id) err-not-found))
            (current-count (get flight-count batch))
        )
        (asserts! (not (var-get contract-paused)) err-unauthorized)
        (asserts! (is-eq tx-sender (get creator batch)) err-unauthorized)
        (asserts! (not (get is-finalized batch)) err-batch-already-finalized)
        (asserts! (< current-count max-batch-size) err-batch-full)
        
        (map-set batch-flights
            {batch-id: batch-id, index: current-count}
            {flight-id: flight-id}
        )
        
        (map-set flight-batches batch-id
            (merge batch {flight-count: (+ current-count u1)})
        )
        
        (ok true)
    )
)

(define-public (generate-batch-merkle-root (batch-id uint) (computed-root (buff 32)))
    (let ((batch (unwrap! (map-get? flight-batches batch-id) err-batch-not-found)))
        (asserts! (not (var-get contract-paused)) err-unauthorized)
        (asserts! (is-eq tx-sender (get creator batch)) err-unauthorized)
        (asserts! (not (get is-finalized batch)) err-batch-already-finalized)
        (asserts! (> (get flight-count batch) u0) err-batch-empty)
        
        (map-set flight-batches batch-id
            (merge batch {
                merkle-root: computed-root,
                is-finalized: true
            })
        )
        
        (map-set merkle-roots computed-root
            {batch-id: batch-id, verified: true}
        )
        
        (ok computed-root)
    )
)

(define-public (verify-batch-merkle-root (batch-id uint) (provided-root (buff 32)))
    (let (
            (batch (unwrap! (map-get? flight-batches batch-id) err-batch-not-found))
            (stored-root (get merkle-root batch))
        )
        (asserts! (get is-finalized batch) err-batch-not-finalized)
        (if (is-eq stored-root provided-root)
            (ok true)
            (ok false)
        )
    )
)
