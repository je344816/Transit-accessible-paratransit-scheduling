;; title: paratransit-scheduler
;; version: 1.0.0
;; summary: ADA-compliant paratransit scheduling and coordination system
;; description: Manages accessible transportation requests, eligibility verification,
;;              vehicle assignment, and service provider coordination for riders
;;              unable to use fixed-route public transit

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-not-eligible (err u104))
(define-constant err-vehicle-unavailable (err u105))
(define-constant err-invalid-time (err u106))
(define-constant err-already-exists (err u107))
(define-constant err-capacity-exceeded (err u108))

;; Ride status constants
(define-constant status-requested u1)
(define-constant status-approved u2)
(define-constant status-assigned u3)
(define-constant status-in-progress u4)
(define-constant status-completed u5)
(define-constant status-cancelled u6)

;; Accessibility type constants
(define-constant accessibility-wheelchair u1)
(define-constant accessibility-ambulatory u2)
(define-constant accessibility-medical u3)
(define-constant accessibility-companion u4)

;; Data Variables
(define-data-var ride-id-nonce uint u0)
(define-data-var provider-id-nonce uint u0)
(define-data-var vehicle-id-nonce uint u0)
(define-data-var total-rides-completed uint u0)
(define-data-var total-active-riders uint u0)

;; Data Maps

;; Rider eligibility and profile
(define-map riders
  principal
  {
    eligible: bool,
    accessibility-type: uint,
    certification-expiry: uint,
    total-rides: uint,
    active: bool
  }
)

;; Ride requests and details
(define-map rides
  uint
  {
    rider: principal,
    pickup-location: (string-ascii 100),
    dropoff-location: (string-ascii 100),
    pickup-time: uint,
    accessibility-requirements: uint,
    status: uint,
    vehicle-id: (optional uint),
    provider-id: (optional uint),
    created-at: uint,
    completed-at: (optional uint)
  }
)

;; Service providers
(define-map providers
  uint
  {
    owner: principal,
    name: (string-ascii 50),
    service-area: (string-ascii 100),
    active: bool,
    total-rides: uint,
    rating: uint
  }
)

;; Vehicles
(define-map vehicles
  uint
  {
    provider-id: uint,
    accessibility-type: uint,
    capacity: uint,
    available: bool,
    certification-expiry: uint,
    total-rides: uint
  }
)

;; Vehicle assignments to rides
(define-map ride-assignments
  uint
  {
    vehicle-id: uint,
    provider-id: uint,
    assigned-at: uint
  }
)

;; Public Functions

;; Register a new rider with eligibility information
(define-public (register-rider (accessibility-type uint) (certification-expiry uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? riders caller)) err-already-exists)
    (asserts! (> certification-expiry block-height) err-invalid-time)
    (asserts! (or (is-eq accessibility-type accessibility-wheelchair)
                  (is-eq accessibility-type accessibility-ambulatory)
                  (is-eq accessibility-type accessibility-medical)
                  (is-eq accessibility-type accessibility-companion)) err-invalid-status)
    (map-set riders caller
      {
        eligible: true,
        accessibility-type: accessibility-type,
        certification-expiry: certification-expiry,
        total-rides: u0,
        active: true
      }
    )
    (var-set total-active-riders (+ (var-get total-active-riders) u1))
    (ok true)
  )
)

;; Update rider eligibility status
(define-public (update-eligibility (rider principal) (eligible bool) (new-expiry uint))
  (let
    (
      (rider-data (unwrap! (map-get? riders rider) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-expiry block-height) err-invalid-time)
    (map-set riders rider
      (merge rider-data { eligible: eligible, certification-expiry: new-expiry })
    )
    (ok true)
  )
)

;; Request a new ride
(define-public (request-ride 
    (pickup-location (string-ascii 100))
    (dropoff-location (string-ascii 100))
    (pickup-time uint)
    (accessibility-requirements uint))
  (let
    (
      (caller tx-sender)
      (rider-data (unwrap! (map-get? riders caller) err-not-eligible))
      (new-ride-id (+ (var-get ride-id-nonce) u1))
    )
    (asserts! (get eligible rider-data) err-not-eligible)
    (asserts! (get active rider-data) err-unauthorized)
    (asserts! (> (get certification-expiry rider-data) block-height) err-not-eligible)
    (asserts! (> pickup-time block-height) err-invalid-time)
    (asserts! (or (is-eq accessibility-requirements accessibility-wheelchair)
                  (is-eq accessibility-requirements accessibility-ambulatory)
                  (is-eq accessibility-requirements accessibility-medical)
                  (is-eq accessibility-requirements accessibility-companion)) err-invalid-status)
    
    (map-set rides new-ride-id
      {
        rider: caller,
        pickup-location: pickup-location,
        dropoff-location: dropoff-location,
        pickup-time: pickup-time,
        accessibility-requirements: accessibility-requirements,
        status: status-requested,
        vehicle-id: none,
        provider-id: none,
        created-at: block-height,
        completed-at: none
      }
    )
    (var-set ride-id-nonce new-ride-id)
    (ok new-ride-id)
  )
)

;; Approve a ride request
(define-public (approve-ride (ride-id uint))
  (let
    (
      (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status ride-data) status-requested) err-invalid-status)
    (map-set rides ride-id
      (merge ride-data { status: status-approved })
    )
    (ok true)
  )
)

;; Register a new service provider
(define-public (register-provider (name (string-ascii 50)) (service-area (string-ascii 100)))
  (let
    (
      (new-provider-id (+ (var-get provider-id-nonce) u1))
    )
    (map-set providers new-provider-id
      {
        owner: tx-sender,
        name: name,
        service-area: service-area,
        active: true,
        total-rides: u0,
        rating: u50
      }
    )
    (var-set provider-id-nonce new-provider-id)
    (ok new-provider-id)
  )
)

;; Register a vehicle for a provider
(define-public (register-vehicle 
    (provider-id uint)
    (accessibility-type uint)
    (capacity uint)
    (certification-expiry uint))
  (let
    (
      (provider-data (unwrap! (map-get? providers provider-id) err-not-found))
      (new-vehicle-id (+ (var-get vehicle-id-nonce) u1))
    )
    (asserts! (is-eq tx-sender (get owner provider-data)) err-unauthorized)
    (asserts! (> certification-expiry block-height) err-invalid-time)
    (asserts! (> capacity u0) err-invalid-status)
    (asserts! (or (is-eq accessibility-type accessibility-wheelchair)
                  (is-eq accessibility-type accessibility-ambulatory)
                  (is-eq accessibility-type accessibility-medical)
                  (is-eq accessibility-type accessibility-companion)) err-invalid-status)
    
    (map-set vehicles new-vehicle-id
      {
        provider-id: provider-id,
        accessibility-type: accessibility-type,
        capacity: capacity,
        available: true,
        certification-expiry: certification-expiry,
        total-rides: u0
      }
    )
    (var-set vehicle-id-nonce new-vehicle-id)
    (ok new-vehicle-id)
  )
)

;; Assign a vehicle to a ride
(define-public (assign-vehicle (ride-id uint) (vehicle-id uint))
  (let
    (
      (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
      (vehicle-data (unwrap! (map-get? vehicles vehicle-id) err-not-found))
      (provider-data (unwrap! (map-get? providers (get provider-id vehicle-data)) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status ride-data) status-approved) err-invalid-status)
    (asserts! (get available vehicle-data) err-vehicle-unavailable)
    (asserts! (>= (get accessibility-type vehicle-data) (get accessibility-requirements ride-data)) err-vehicle-unavailable)
    (asserts! (> (get certification-expiry vehicle-data) block-height) err-invalid-status)
    
    (map-set rides ride-id
      (merge ride-data 
        { 
          status: status-assigned,
          vehicle-id: (some vehicle-id),
          provider-id: (some (get provider-id vehicle-data))
        }
      )
    )
    (map-set vehicles vehicle-id
      (merge vehicle-data { available: false })
    )
    (map-set ride-assignments ride-id
      {
        vehicle-id: vehicle-id,
        provider-id: (get provider-id vehicle-data),
        assigned-at: block-height
      }
    )
    (ok true)
  )
)

;; Update ride status
(define-public (update-ride-status (ride-id uint) (new-status uint))
  (let
    (
      (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
      (rider-data (unwrap! (map-get? riders (get rider ride-data)) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner)
                  (is-eq tx-sender (get rider ride-data))) err-unauthorized)
    (asserts! (or (is-eq new-status status-in-progress)
                  (is-eq new-status status-completed)
                  (is-eq new-status status-cancelled)) err-invalid-status)
    
    (if (is-eq new-status status-completed)
      (begin
        (map-set rides ride-id
          (merge ride-data 
            { 
              status: new-status,
              completed-at: (some block-height)
            }
          )
        )
        (map-set riders (get rider ride-data)
          (merge rider-data { total-rides: (+ (get total-rides rider-data) u1) })
        )
        (var-set total-rides-completed (+ (var-get total-rides-completed) u1))
        (match (get vehicle-id ride-data)
          vehicle-id-val
            (match (map-get? vehicles vehicle-id-val)
              vehicle-data
                (begin
                  (map-set vehicles vehicle-id-val
                    (merge vehicle-data 
                      { 
                        available: true,
                        total-rides: (+ (get total-rides vehicle-data) u1)
                      }
                    )
                  )
                  (match (get provider-id ride-data)
                    provider-id-val
                      (match (map-get? providers provider-id-val)
                        provider-data
                          (map-set providers provider-id-val
                            (merge provider-data { total-rides: (+ (get total-rides provider-data) u1) })
                          )
                        true
                      )
                    true
                  )
                  true
                )
              true
            )
          true
        )
        (ok true)
      )
      (begin
        (map-set rides ride-id
          (merge ride-data { status: new-status })
        )
        (if (is-eq new-status status-cancelled)
          (match (get vehicle-id ride-data)
            vehicle-id-val
              (match (map-get? vehicles vehicle-id-val)
                vehicle-data
                  (map-set vehicles vehicle-id-val
                    (merge vehicle-data { available: true })
                  )
                true
              )
            true
          )
          true
        )
        (ok true)
      )
    )
  )
)

;; Cancel a ride
(define-public (cancel-ride (ride-id uint))
  (let
    (
      (ride-data (unwrap! (map-get? rides ride-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get rider ride-data)) err-unauthorized)
    (asserts! (or (is-eq (get status ride-data) status-requested)
                  (is-eq (get status ride-data) status-approved)
                  (is-eq (get status ride-data) status-assigned)) err-invalid-status)
    (update-ride-status ride-id status-cancelled)
  )
)

;; Update vehicle availability
(define-public (update-vehicle-availability (vehicle-id uint) (available bool))
  (let
    (
      (vehicle-data (unwrap! (map-get? vehicles vehicle-id) err-not-found))
      (provider-data (unwrap! (map-get? providers (get provider-id vehicle-data)) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner provider-data)) err-unauthorized)
    (map-set vehicles vehicle-id
      (merge vehicle-data { available: available })
    )
    (ok true)
  )
)

;; Deactivate provider
(define-public (deactivate-provider (provider-id uint))
  (let
    (
      (provider-data (unwrap! (map-get? providers provider-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set providers provider-id
      (merge provider-data { active: false })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get rider information
(define-read-only (get-rider (rider principal))
  (ok (map-get? riders rider))
)

;; Get ride details
(define-read-only (get-ride (ride-id uint))
  (ok (map-get? rides ride-id))
)

;; Get provider information
(define-read-only (get-provider (provider-id uint))
  (ok (map-get? providers provider-id))
)

;; Get vehicle information
(define-read-only (get-vehicle (vehicle-id uint))
  (ok (map-get? vehicles vehicle-id))
)

;; Get ride assignment details
(define-read-only (get-ride-assignment (ride-id uint))
  (ok (map-get? ride-assignments ride-id))
)

;; Check if rider is eligible
(define-read-only (is-rider-eligible (rider principal))
  (match (map-get? riders rider)
    rider-data
      (ok (and (get eligible rider-data)
               (get active rider-data)
               (> (get certification-expiry rider-data) block-height)))
    (ok false)
  )
)

;; Check if vehicle is available and certified
(define-read-only (is-vehicle-available (vehicle-id uint))
  (match (map-get? vehicles vehicle-id)
    vehicle-data
      (ok (and (get available vehicle-data)
               (> (get certification-expiry vehicle-data) block-height)))
    (ok false)
  )
)

;; Get total rides completed
(define-read-only (get-total-rides-completed)
  (ok (var-get total-rides-completed))
)

;; Get total active riders
(define-read-only (get-total-active-riders)
  (ok (var-get total-active-riders))
)

;; Get current ride nonce
(define-read-only (get-ride-nonce)
  (ok (var-get ride-id-nonce))
)

;; Get current provider nonce
(define-read-only (get-provider-nonce)
  (ok (var-get provider-id-nonce))
)

;; Get current vehicle nonce
(define-read-only (get-vehicle-nonce)
  (ok (var-get vehicle-id-nonce))
)

