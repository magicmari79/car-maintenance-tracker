;; Car Maintenance History Smart Contract
;; Tracks vehicle maintenance records and mileage for resale integrity verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-mileage (err u104))
(define-constant err-invalid-input (err u105))
(define-constant err-vehicle-inactive (err u106))
(define-constant err-transfer-failed (err u107))

;; Data Variables
(define-data-var maintenance-record-nonce uint u0)

;; Data Maps

;; Vehicle registration data
(define-map vehicles
  { vin: (string-ascii 17) }
  {
    owner: principal,
    make: (string-ascii 50),
    model: (string-ascii 50),
    year: uint,
    initial-mileage: uint,
    current-mileage: uint,
    registered-at: uint,
    is-active: bool
  }
)

;; Individual maintenance records
(define-map maintenance-records
  { record-id: uint }
  {
    vin: (string-ascii 17),
    service-date: uint,
    mileage-at-service: uint,
    service-type: (string-ascii 100),
    description: (string-ascii 500),
    cost: uint,
    service-provider: (string-ascii 200),
    recorded-by: principal,
    recorded-at: uint
  }
)

;; Maps VIN to list of maintenance record IDs
(define-map vehicle-maintenance-history
  { vin: (string-ascii 17) }
  { record-ids: (list 200 uint) }
)

;; Track total maintenance cost per vehicle
(define-map vehicle-total-costs
  { vin: (string-ascii 17) }
  { total-cost: uint }
)

;; Read-only functions

;; Get vehicle information by VIN
(define-read-only (get-vehicle (vin (string-ascii 17)))
  (map-get? vehicles { vin: vin })
)

;; Get maintenance record by ID
(define-read-only (get-maintenance-record (record-id uint))
  (map-get? maintenance-records { record-id: record-id })
)

;; Get all maintenance record IDs for a vehicle
(define-read-only (get-vehicle-maintenance-history (vin (string-ascii 17)))
  (default-to 
    { record-ids: (list) }
    (map-get? vehicle-maintenance-history { vin: vin })
  )
)

;; Get total maintenance costs for a vehicle
(define-read-only (get-vehicle-total-cost (vin (string-ascii 17)))
  (default-to
    { total-cost: u0 }
    (map-get? vehicle-total-costs { vin: vin })
  )
)

;; Get current maintenance record nonce
(define-read-only (get-current-record-nonce)
  (var-get maintenance-record-nonce)
)

;; Check if vehicle exists
(define-read-only (vehicle-exists (vin (string-ascii 17)))
  (is-some (map-get? vehicles { vin: vin }))
)

;; Check if caller is vehicle owner
(define-read-only (is-vehicle-owner (vin (string-ascii 17)) (caller principal))
  (match (map-get? vehicles { vin: vin })
    vehicle (is-eq (get owner vehicle) caller)
    false
  )
)

;; Get vehicle owner
(define-read-only (get-vehicle-owner (vin (string-ascii 17)))
  (match (map-get? vehicles { vin: vin })
    vehicle (some (get owner vehicle))
    none
  )
)

;; Get vehicle current mileage
(define-read-only (get-vehicle-current-mileage (vin (string-ascii 17)))
  (match (map-get? vehicles { vin: vin })
    vehicle (some (get current-mileage vehicle))
    none
  )
)

;; Check if vehicle is active
(define-read-only (is-vehicle-active (vin (string-ascii 17)))
  (match (map-get? vehicles { vin: vin })
    vehicle (get is-active vehicle)
    false
  )
)

;; Get maintenance record count for vehicle
(define-read-only (get-maintenance-record-count (vin (string-ascii 17)))
  (len (get record-ids (get-vehicle-maintenance-history vin)))
)

;; Public functions

;; Register a new vehicle
(define-public (register-vehicle 
  (vin (string-ascii 17))
  (make (string-ascii 50))
  (model (string-ascii 50))
  (year uint)
  (initial-mileage uint)
)
  (begin
    ;; Validate inputs
    (asserts! (> (len vin) u0) err-invalid-input)
    (asserts! (> (len make) u0) err-invalid-input)
    (asserts! (> (len model) u0) err-invalid-input)
    (asserts! (> year u1900) err-invalid-input)
    (asserts! (< year u2100) err-invalid-input)
    (asserts! (>= initial-mileage u0) err-invalid-input)
    
    ;; Check if vehicle already exists
    (asserts! (is-none (map-get? vehicles { vin: vin })) err-already-exists)
    
    ;; Register vehicle
    (map-set vehicles
      { vin: vin }
      {
        owner: tx-sender,
        make: make,
        model: model,
        year: year,
        initial-mileage: initial-mileage,
        current-mileage: initial-mileage,
        registered-at: stacks-block-height,
        is-active: true
      }
    )
    
    ;; Initialize maintenance history
    (map-set vehicle-maintenance-history
      { vin: vin }
      { record-ids: (list) }
    )
    
    ;; Initialize total costs
    (map-set vehicle-total-costs
      { vin: vin }
      { total-cost: u0 }
    )
    
    (ok true)
  )
)

;; Add maintenance record for a vehicle
(define-public (add-maintenance-record
  (vin (string-ascii 17))
  (service-date uint)
  (mileage-at-service uint)
  (service-type (string-ascii 100))
  (description (string-ascii 500))
  (cost uint)
  (service-provider (string-ascii 200))
)
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
      (record-id (var-get maintenance-record-nonce))
      (current-history (get record-ids (get-vehicle-maintenance-history vin)))
      (current-total (get total-cost (get-vehicle-total-cost vin)))
    )
    ;; Validate caller is vehicle owner
    (asserts! (is-eq (get owner vehicle) tx-sender) err-unauthorized)
    
    ;; Validate vehicle is active
    (asserts! (get is-active vehicle) err-vehicle-inactive)
    
    ;; Validate inputs
    (asserts! (> (len service-type) u0) err-invalid-input)
    (asserts! (>= mileage-at-service (get current-mileage vehicle)) err-invalid-mileage)
    (asserts! (>= cost u0) err-invalid-input)
    
    ;; Create maintenance record
    (map-set maintenance-records
      { record-id: record-id }
      {
        vin: vin,
        service-date: service-date,
        mileage-at-service: mileage-at-service,
        service-type: service-type,
        description: description,
        cost: cost,
        service-provider: service-provider,
        recorded-by: tx-sender,
        recorded-at: stacks-block-height
      }
    )
    
    ;; Update maintenance history
    (map-set vehicle-maintenance-history
      { vin: vin }
      { record-ids: (unwrap! (as-max-len? (append current-history record-id) u200) err-invalid-input) }
    )
    
    ;; Update vehicle current mileage
    (map-set vehicles
      { vin: vin }
      (merge vehicle { current-mileage: mileage-at-service })
    )
    
    ;; Update total costs
    (map-set vehicle-total-costs
      { vin: vin }
      { total-cost: (+ current-total cost) }
    )
    
    ;; Increment nonce
    (var-set maintenance-record-nonce (+ record-id u1))
    
    (ok record-id)
  )
)

;; Transfer vehicle ownership
(define-public (transfer-vehicle-ownership
  (vin (string-ascii 17))
  (new-owner principal)
)
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
    )
    ;; Validate caller is current owner
    (asserts! (is-eq (get owner vehicle) tx-sender) err-unauthorized)
    
    ;; Validate vehicle is active
    (asserts! (get is-active vehicle) err-vehicle-inactive)
    
    ;; Validate new owner is valid
    (asserts! (not (is-eq new-owner tx-sender)) err-invalid-input)
    
    ;; Transfer ownership
    (map-set vehicles
      { vin: vin }
      (merge vehicle { owner: new-owner })
    )
    
    (ok true)
  )
)

;; Deactivate vehicle (soft delete)
(define-public (deactivate-vehicle (vin (string-ascii 17)))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
    )
    ;; Validate caller is vehicle owner
    (asserts! (is-eq (get owner vehicle) tx-sender) err-unauthorized)
    
    ;; Deactivate vehicle
    (map-set vehicles
      { vin: vin }
      (merge vehicle { is-active: false })
    )
    
    (ok true)
  )
)

;; Reactivate vehicle
(define-public (reactivate-vehicle (vin (string-ascii 17)))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
    )
    ;; Validate caller is vehicle owner
    (asserts! (is-eq (get owner vehicle) tx-sender) err-unauthorized)
    
    ;; Reactivate vehicle
    (map-set vehicles
      { vin: vin }
      (merge vehicle { is-active: true })
    )
    
    (ok true)
  )
)

;; Update vehicle mileage only (without maintenance record)
(define-public (update-vehicle-mileage
  (vin (string-ascii 17))
  (new-mileage uint)
)
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vin: vin }) err-not-found))
    )
    ;; Validate caller is vehicle owner
    (asserts! (is-eq (get owner vehicle) tx-sender) err-unauthorized)
    
    ;; Validate vehicle is active
    (asserts! (get is-active vehicle) err-vehicle-inactive)
    
    ;; Validate mileage is increasing
    (asserts! (>= new-mileage (get current-mileage vehicle)) err-invalid-mileage)
    
    ;; Update mileage
    (map-set vehicles
      { vin: vin }
      (merge vehicle { current-mileage: new-mileage })
    )
    
    (ok true)
  )
)

;; title: car-maintenance-history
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

