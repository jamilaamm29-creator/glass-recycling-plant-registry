;; title: glass_recycling_plant_registry
;; version: 1.0.0
;; summary: Smart contract for Glass Recycling Plant Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var plant-counter uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map plants
  { plant-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 150),
    capacity-tons: uint,
    owner: principal,
    created-at: uint,
    is-active: bool
  }
)

(define-map plant-metrics
  { plant-id: uint }
  {
    tons-processed: uint,
    last-updated: uint,
    recycling-rate: uint
  }
)

(define-map owner-plants
  { owner: principal, plant-index: uint }
  { plant-id: uint }
)

(define-map owner-plant-count
  { owner: principal }
  { count: uint }
)

(define-read-only (get-plant-details (plant-id uint))
  (map-get? plants { plant-id: plant-id })
)

(define-read-only (get-plant-metrics (plant-id uint))
  (map-get? plant-metrics { plant-id: plant-id })
)

(define-read-only (get-owner-plant-count (owner principal))
  (default-to
    { count: u0 }
    (map-get? owner-plant-count { owner: owner })
  )
)

(define-public (register-plant (name (string-ascii 100)) (location (string-ascii 150)) (capacity uint))
  (let
    (
      (new-plant-id (+ (var-get plant-counter) u1))
      (caller tx-sender)
      (owner-count (default-to u0 (get count (map-get? owner-plant-count { owner: caller }))))
    )
    (if (and (> (len name) u0) (> capacity u0))
      (begin
        (map-set plants
          { plant-id: new-plant-id }
          {
            name: name,
            location: location,
            capacity-tons: capacity,
            owner: caller,
            created-at: burn-block-height,
            is-active: true
          }
        )
        (map-set plant-metrics
          { plant-id: new-plant-id }
          {
            tons-processed: u0,
            last-updated: burn-block-height,
            recycling-rate: u0
          }
        )
        (map-set owner-plants
          { owner: caller, plant-index: owner-count }
          { plant-id: new-plant-id }
        )
        (map-set owner-plant-count
          { owner: caller }
          { count: (+ owner-count u1) }
        )
        (var-set plant-counter new-plant-id)
        (ok new-plant-id)
      )
      (err ERR-INVALID-INPUT)
    )
  )
)

(define-public (update-plant-metrics (plant-id uint) (tons-processed uint) (recycling-rate uint))
  (let
    (
      (plant (map-get? plants { plant-id: plant-id }))
      (caller tx-sender)
    )
    (match plant
      plant-data
        (if (is-eq (get owner plant-data) caller)
          (begin
            (map-set plant-metrics
              { plant-id: plant-id }
              {
                tons-processed: tons-processed,
                last-updated: burn-block-height,
                recycling-rate: recycling-rate
              }
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (deactivate-plant (plant-id uint))
  (let
    (
      (plant (map-get? plants { plant-id: plant-id }))
      (caller tx-sender)
    )
    (match plant
      plant-data
        (if (is-eq (get owner plant-data) caller)
          (begin
            (map-set plants
              { plant-id: plant-id }
              (merge plant-data { is-active: false })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (activate-plant (plant-id uint))
  (let
    (
      (plant (map-get? plants { plant-id: plant-id }))
      (caller tx-sender)
    )
    (match plant
      plant-data
        (if (is-eq (get owner plant-data) caller)
          (begin
            (map-set plants
              { plant-id: plant-id }
              (merge plant-data { is-active: true })
            )
            (ok true)
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)
