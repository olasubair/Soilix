;; Soilix - Agricultural Resource Management Smart Contract
;; A comprehensive farm resource management system for Stacks blockchain

;; Constants
(define-constant FARM-MASTER tx-sender)
(define-constant ERR-MASTER-ONLY (err u300))
(define-constant ERR-ACCESS-DENIED (err u301))
(define-constant ERR-FARMLAND-NOT-FOUND (err u302))
(define-constant ERR-CROP-NOT-FOUND (err u303))
(define-constant ERR-INSUFFICIENT-YIELD (err u304))
(define-constant ERR-INVALID-HARVEST (err u305))
(define-constant ERR-FARMLAND-EXISTS (err u306))
(define-constant ERR-INVALID-DISTRIBUTION (err u307))
(define-constant ERR-CROP-EXISTS (err u308))

;; Data Variables
(define-data-var next-farmland-id uint u1)
(define-data-var next-crop-id uint u1)
(define-data-var cooperative-share uint u180) ;; 1.8% in basis points (10000 = 100%)

;; Data Maps
(define-map farmlands 
  { farmland-id: uint }
  {
    farmer: principal,
    farm-name: (string-ascii 64),
    location: (string-ascii 256),
    total-harvest: uint,
    planted-at: uint,
    is-cultivated: bool
  }
)

(define-map farmland-crops
  { farmland-id: uint, crop-id: uint }
  {
    crop-variety: (string-ascii 12),
    botanical-name: (string-ascii 64),
    yield-quantity: uint,
    distribution-share: uint,
    current-worth: uint,
    last-harvested: uint
  }
)

(define-map farmer-lands
  { farmer: principal }
  { farmland-ids: (list 100 uint) }
)

(define-map crop-catalog
  { crop-id: uint }
  {
    variety-code: (string-ascii 12),
    scientific-name: (string-ascii 64),
    seed-source: (optional principal),
    is-heirloom: bool,
    growth-cycle: uint
  }
)

(define-map farmland-access
  { farmland-id: uint, worker: principal }
  { can-inspect: bool, can-harvest: bool, can-cultivate: bool }
)

;; Public Functions

;; Establish new farmland
(define-public (establish-farmland (farm-name (string-ascii 64)) (location (string-ascii 256)))
  (let
    (
      (farmland-id (var-get next-farmland-id))
      (current-farmer tx-sender)
    )
    (asserts! (> (len farm-name) u0) ERR-INVALID-HARVEST)
    (asserts! (is-none (map-get? farmlands { farmland-id: farmland-id })) ERR-FARMLAND-EXISTS)
    
    ;; Create farmland
    (map-set farmlands
      { farmland-id: farmland-id }
      {
        farmer: current-farmer,
        farm-name: farm-name,
        location: location,
        total-harvest: u0,
        planted-at: stacks-block-height,
        is-cultivated: true
      }
    )
    
    ;; Update farmer lands
    (match (map-get? farmer-lands { farmer: current-farmer })
      existing-lands 
        (map-set farmer-lands
          { farmer: current-farmer }
          { farmland-ids: (unwrap! (as-max-len? (append (get farmland-ids existing-lands) farmland-id) u100) ERR-INVALID-HARVEST) }
        )
      (map-set farmer-lands
        { farmer: current-farmer }
        { farmland-ids: (list farmland-id) }
      )
    )
    
    ;; Increment farmland ID
    (var-set next-farmland-id (+ farmland-id u1))
    
    (ok farmland-id)
  )
)

;; Plant crop on farmland
(define-public (plant-crop-on-farmland 
  (farmland-id uint) 
  (crop-variety (string-ascii 12))
  (botanical-name (string-ascii 64))
  (yield-quantity uint)
  (distribution-share uint)
)
  (let
    (
      (crop-id (var-get next-crop-id))
      (farmland (unwrap! (map-get? farmlands { farmland-id: farmland-id }) ERR-FARMLAND-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get farmer farmland)) ERR-ACCESS-DENIED)
    (asserts! (> yield-quantity u0) ERR-INVALID-HARVEST)
    (asserts! (<= distribution-share u10000) ERR-INVALID-DISTRIBUTION)
    (asserts! (get is-cultivated farmland) ERR-ACCESS-DENIED)
    
    ;; Add crop to farmland
    (map-set farmland-crops
      { farmland-id: farmland-id, crop-id: crop-id }
      {
        crop-variety: crop-variety,
        botanical-name: botanical-name,
        yield-quantity: yield-quantity,
        distribution-share: distribution-share,
        current-worth: yield-quantity,
        last-harvested: stacks-block-height
      }
    )
    
    ;; Update farmland total harvest
    (map-set farmlands
      { farmland-id: farmland-id }
      (merge farmland { total-harvest: (+ (get total-harvest farmland) yield-quantity) })
    )
    
    ;; Increment crop ID
    (var-set next-crop-id (+ crop-id u1))
    
    (ok crop-id)
  )
)

;; Update crop yield quantity
(define-public (update-crop-yield (farmland-id uint) (crop-id uint) (new-quantity uint))
  (let
    (
      (farmland (unwrap! (map-get? farmlands { farmland-id: farmland-id }) ERR-FARMLAND-NOT-FOUND))
      (crop (unwrap! (map-get? farmland-crops { farmland-id: farmland-id, crop-id: crop-id }) ERR-CROP-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get farmer farmland)) ERR-ACCESS-DENIED)
    (asserts! (> new-quantity u0) ERR-INVALID-HARVEST)
    (asserts! (get is-cultivated farmland) ERR-ACCESS-DENIED)
    
    (let
      (
        (old-quantity (get yield-quantity crop))
        (yield-difference (if (> new-quantity old-quantity) 
                          (- new-quantity old-quantity) 
                          (- old-quantity new-quantity)))
        (new-total-harvest (if (> new-quantity old-quantity)
                           (+ (get total-harvest farmland) yield-difference)
                           (- (get total-harvest farmland) yield-difference)))
      )
      
      ;; Update crop
      (map-set farmland-crops
        { farmland-id: farmland-id, crop-id: crop-id }
        (merge crop { 
          yield-quantity: new-quantity, 
          current-worth: new-quantity,
          last-harvested: stacks-block-height 
        })
      )
      
      ;; Update farmland total harvest
      (map-set farmlands
        { farmland-id: farmland-id }
        (merge farmland { total-harvest: new-total-harvest })
      )
      
      (ok true)
    )
  )
)

;; Remove crop from farmland
(define-public (remove-crop-from-farmland (farmland-id uint) (crop-id uint))
  (let
    (
      (farmland (unwrap! (map-get? farmlands { farmland-id: farmland-id }) ERR-FARMLAND-NOT-FOUND))
      (crop (unwrap! (map-get? farmland-crops { farmland-id: farmland-id, crop-id: crop-id }) ERR-CROP-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get farmer farmland)) ERR-ACCESS-DENIED)
    (asserts! (get is-cultivated farmland) ERR-ACCESS-DENIED)
    
    ;; Remove crop
    (map-delete farmland-crops { farmland-id: farmland-id, crop-id: crop-id })
    
    ;; Update farmland total harvest
    (map-set farmlands
      { farmland-id: farmland-id }
      (merge farmland { total-harvest: (- (get total-harvest farmland) (get current-worth crop)) })
    )
    
    (ok true)
  )
)

;; Grant farmland access
(define-public (grant-farmland-access 
  (farmland-id uint) 
  (worker principal) 
  (can-inspect bool) 
  (can-harvest bool) 
  (can-cultivate bool)
)
  (let
    (
      (farmland (unwrap! (map-get? farmlands { farmland-id: farmland-id }) ERR-FARMLAND-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get farmer farmland)) ERR-ACCESS-DENIED)
    
    (map-set farmland-access
      { farmland-id: farmland-id, worker: worker }
      { can-inspect: can-inspect, can-harvest: can-harvest, can-cultivate: can-cultivate }
    )
    
    (ok true)
  )
)

;; Set farmland fallow
(define-public (set-farmland-fallow (farmland-id uint))
  (let
    (
      (farmland (unwrap! (map-get? farmlands { farmland-id: farmland-id }) ERR-FARMLAND-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get farmer farmland)) ERR-ACCESS-DENIED)
    
    (map-set farmlands
      { farmland-id: farmland-id }
      (merge farmland { is-cultivated: false })
    )
    
    (ok true)
  )
)

;; Resume cultivation
(define-public (resume-cultivation (farmland-id uint))
  (let
    (
      (farmland (unwrap! (map-get? farmlands { farmland-id: farmland-id }) ERR-FARMLAND-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get farmer farmland)) ERR-ACCESS-DENIED)
    
    (map-set farmlands
      { farmland-id: farmland-id }
      (merge farmland { is-cultivated: true })
    )
    
    (ok true)
  )
)

;; Admin function to update cooperative share
(define-public (set-cooperative-share (new-share uint))
  (begin
    (asserts! (is-eq tx-sender FARM-MASTER) ERR-MASTER-ONLY)
    (asserts! (<= new-share u1000) ERR-INVALID-DISTRIBUTION) ;; Max 10%
    (var-set cooperative-share new-share)
    (ok true)
  )
)

;; Read-only Functions

;; Get farmland details
(define-read-only (get-farmland (farmland-id uint))
  (map-get? farmlands { farmland-id: farmland-id })
)

;; Get farmland crop
(define-read-only (get-farmland-crop (farmland-id uint) (crop-id uint))
  (map-get? farmland-crops { farmland-id: farmland-id, crop-id: crop-id })
)

;; Get farmer lands
(define-read-only (get-farmer-lands (farmer principal))
  (map-get? farmer-lands { farmer: farmer })
)

;; Get farmland access
(define-read-only (get-farmland-access (farmland-id uint) (worker principal))
  (map-get? farmland-access { farmland-id: farmland-id, worker: worker })
)

;; Check if worker can access farmland
(define-read-only (can-access-farmland (farmland-id uint) (worker principal))
  (match (map-get? farmlands { farmland-id: farmland-id })
    farmland
      (if (is-eq worker (get farmer farmland))
        (ok true)
        (match (map-get? farmland-access { farmland-id: farmland-id, worker: worker })
          access (ok (get can-inspect access))
          (ok false)
        )
      )
    ERR-FARMLAND-NOT-FOUND
  )
)

;; Get cooperative share
(define-read-only (get-cooperative-share)
  (var-get cooperative-share)
)

;; Get next farmland ID
(define-read-only (get-next-farmland-id)
  (var-get next-farmland-id)
)

;; Get next crop ID
(define-read-only (get-next-crop-id)
  (var-get next-crop-id)
)

;; Get farm master
(define-read-only (get-farm-master)
  FARM-MASTER
)