;; Fresh Food Delivery Protocol Contract
;; Last-mile distribution system for affordable produce in underserved areas
;; Facilitates community orders, distribution networks, and affordability programs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only u200)
(define-constant err-unauthorized u201)
(define-constant err-not-found u202)
(define-constant err-already-exists u203)
(define-constant err-invalid-input u204)
(define-constant err-insufficient-inventory u205)
(define-constant err-delivery-route-full u206)
(define-constant err-payment-required u207)
(define-constant err-location-not-served u208)

;; Data Variables
(define-data-var distribution-hub-counter uint u0)
(define-data-var delivery-route-counter uint u0)
(define-data-var community-order-counter uint u0)
(define-data-var produce-item-counter uint u0)
(define-data-var access-point-counter uint u0)
(define-data-var total-deliveries uint u0)
(define-data-var total-served-households uint u0)

;; Data Maps
;; Distribution hubs and centers
(define-map distribution-hubs
  { hub-id: uint }
  {
    hub-name: (string-ascii 100),
    location: (string-ascii 150),
    coordinator: principal,
    service-radius: uint, ;; miles
    storage-capacity: uint,
    refrigeration-available: bool,
    operating-hours: (string-ascii 100),
    contact-info: (string-ascii 100),
    active-status: bool
  }
)

;; Fresh produce inventory
(define-map produce-inventory
  { item-id: uint }
  {
    produce-name: (string-ascii 100),
    produce-type: (string-ascii 50), ;; vegetables, fruits, herbs
    source-garden: uint,
    quantity-available: uint, ;; pounds
    price-per-pound: uint, ;; micro-STX
    quality-grade: (string-ascii 20),
    harvest-date: uint,
    expiration-estimate: uint,
    nutritional-info: (string-ascii 200),
    organic-certified: bool
  }
)

;; Community access points
(define-map access-points
  { point-id: uint }
  {
    point-name: (string-ascii 100),
    location-address: (string-ascii 150),
    point-type: (string-ascii 50), ;; mobile, fixed, community-center
    serving-hub: uint,
    capacity: uint,
    accessibility-features: (string-ascii 150),
    schedule: (string-ascii 150),
    coordinator-contact: (string-ascii 100),
    active: bool
  }
)

;; Community bulk orders
(define-map community-orders
  { order-id: uint }
  {
    ordering-community: (string-ascii 100),
    access-point: uint,
    order-coordinator: principal,
    total-households: uint,
    order-items: (string-ascii 300),
    total-amount: uint, ;; micro-STX
    subsidy-applied: uint,
    order-status: (string-ascii 20),
    order-date: uint,
    delivery-date: uint,
    special-requests: (string-ascii 200)
  }
)

;; Delivery routes and scheduling
(define-map delivery-routes
  { route-id: uint }
  {
    route-name: (string-ascii 100),
    origin-hub: uint,
    access-points: (string-ascii 200), ;; comma-separated point IDs
    delivery-driver: principal,
    vehicle-capacity: uint,
    delivery-day: (string-ascii 20),
    estimated-duration: uint, ;; minutes
    route-status: (string-ascii 20),
    households-served: uint
  }
)

;; Affordability and subsidy programs
(define-map affordability-programs
  { program-id: uint }
  {
    program-name: (string-ascii 100),
    eligibility-criteria: (string-ascii 200),
    subsidy-percentage: uint, ;; 0-100
    max-monthly-benefit: uint, ;; micro-STX
    funding-source: (string-ascii 100),
    active-participants: uint,
    program-status: (string-ascii 20),
    expiration-date: uint
  }
)

;; Household enrollment and access tracking
(define-map household-access
  { household-id: principal }
  {
    household-size: uint,
    income-level: (string-ascii 50),
    dietary-restrictions: (string-ascii 150),
    preferred-access-point: uint,
    enrolled-programs: (string-ascii 100), ;; program IDs
    total-orders: uint,
    monthly-savings: uint,
    access-start-date: uint,
    active-member: bool
  }
)

;; Impact metrics and reporting
(define-map impact-metrics
  { metric-period: uint } ;; block height representing period
  {
    total-produce-distributed: uint, ;; pounds
    households-served: uint,
    total-cost-savings: uint, ;; micro-STX
    average-price-per-pound: uint,
    food-waste-prevented: uint, ;; pounds
    community-participation: uint,
    nutritional-access-score: uint
  }
)

;; Public Functions

;; Register distribution hub
(define-public (register-distribution-hub (hub-name (string-ascii 100))
                                        (location (string-ascii 150))
                                        (service-radius uint)
                                        (storage-capacity uint)
                                        (refrigeration-available bool)
                                        (operating-hours (string-ascii 100))
                                        (contact-info (string-ascii 100)))
  (let (
    (new-hub-id (+ (var-get distribution-hub-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Validate inputs
    (asserts! (> (len hub-name) u0) (err err-invalid-input))
    (asserts! (> service-radius u0) (err err-invalid-input))
    (asserts! (> storage-capacity u0) (err err-invalid-input))
    ;; Register hub
    (map-set distribution-hubs { hub-id: new-hub-id }
      {
        hub-name: hub-name,
        location: location,
        coordinator: tx-sender,
        service-radius: service-radius,
        storage-capacity: storage-capacity,
        refrigeration-available: refrigeration-available,
        operating-hours: operating-hours,
        contact-info: contact-info,
        active-status: true
      }
    )
    ;; Update counter
    (var-set distribution-hub-counter new-hub-id)
    (ok new-hub-id)
  )
)

;; Add produce to inventory
(define-public (add-produce-inventory (produce-name (string-ascii 100))
                                    (produce-type (string-ascii 50))
                                    (source-garden uint)
                                    (quantity-available uint)
                                    (price-per-pound uint)
                                    (quality-grade (string-ascii 20))
                                    (harvest-date uint)
                                    (expiration-estimate uint)
                                    (organic-certified bool))
  (let (
    (new-item-id (+ (var-get produce-item-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Validate produce addition
    (asserts! (> (len produce-name) u0) (err err-invalid-input))
    (asserts! (> quantity-available u0) (err err-invalid-input))
    (asserts! (> price-per-pound u0) (err err-invalid-input))
    (asserts! (> expiration-estimate current-block) (err err-invalid-input))
    ;; Add to inventory
    (map-set produce-inventory { item-id: new-item-id }
      {
        produce-name: produce-name,
        produce-type: produce-type,
        source-garden: source-garden,
        quantity-available: quantity-available,
        price-per-pound: price-per-pound,
        quality-grade: quality-grade,
        harvest-date: harvest-date,
        expiration-estimate: expiration-estimate,
        nutritional-info: "High in vitamins and minerals", ;; default
        organic-certified: organic-certified
      }
    )
    ;; Update counter
    (var-set produce-item-counter new-item-id)
    (ok new-item-id)
  )
)

;; Establish community access point
(define-public (create-access-point (point-name (string-ascii 100))
                                  (location-address (string-ascii 150))
                                  (point-type (string-ascii 50))
                                  (serving-hub uint)
                                  (capacity uint)
                                  (accessibility-features (string-ascii 150))
                                  (schedule (string-ascii 150))
                                  (coordinator-contact (string-ascii 100)))
  (let (
    (new-point-id (+ (var-get access-point-counter) u1))
    (hub (unwrap! (map-get? distribution-hubs { hub-id: serving-hub }) (err err-not-found)))
  )
    ;; Validate access point creation
    (asserts! (> (len point-name) u0) (err err-invalid-input))
    (asserts! (> capacity u0) (err err-invalid-input))
    (asserts! (get active-status hub) (err err-not-found))
    ;; Create access point
    (map-set access-points { point-id: new-point-id }
      {
        point-name: point-name,
        location-address: location-address,
        point-type: point-type,
        serving-hub: serving-hub,
        capacity: capacity,
        accessibility-features: accessibility-features,
        schedule: schedule,
        coordinator-contact: coordinator-contact,
        active: true
      }
    )
    ;; Update counter
    (var-set access-point-counter new-point-id)
    (ok new-point-id)
  )
)

;; Place community bulk order
(define-public (place-community-order (ordering-community (string-ascii 100))
                                    (access-point uint)
                                    (total-households uint)
                                    (order-items (string-ascii 300))
                                    (delivery-date uint)
                                    (special-requests (string-ascii 200)))
  (let (
    (new-order-id (+ (var-get community-order-counter) u1))
    (current-block stacks-block-height)
    (access-point-info (unwrap! (map-get? access-points { point-id: access-point }) (err err-not-found)))
  )
    ;; Validate order placement
    (asserts! (> (len ordering-community) u0) (err err-invalid-input))
    (asserts! (> total-households u0) (err err-invalid-input))
    (asserts! (> delivery-date current-block) (err err-invalid-input))
    (asserts! (get active access-point-info) (err err-location-not-served))
    ;; Create order
    (map-set community-orders { order-id: new-order-id }
      {
        ordering-community: ordering-community,
        access-point: access-point,
        order-coordinator: tx-sender,
        total-households: total-households,
        order-items: order-items,
        total-amount: (* total-households u50000), ;; estimated 50k micro-STX per household
        subsidy-applied: u0,
        order-status: "placed",
        order-date: current-block,
        delivery-date: delivery-date,
        special-requests: special-requests
      }
    )
    ;; Update counter
    (var-set community-order-counter new-order-id)
    (ok new-order-id)
  )
)

;; Create delivery route
(define-public (create-delivery-route (route-name (string-ascii 100))
                                    (origin-hub uint)
                                    (access-points-list (string-ascii 200))
                                    (vehicle-capacity uint)
                                    (delivery-day (string-ascii 20))
                                    (estimated-duration uint))
  (let (
    (new-route-id (+ (var-get delivery-route-counter) u1))
    (hub (unwrap! (map-get? distribution-hubs { hub-id: origin-hub }) (err err-not-found)))
  )
    ;; Validate route creation
    (asserts! (> (len route-name) u0) (err err-invalid-input))
    (asserts! (> vehicle-capacity u0) (err err-invalid-input))
    (asserts! (> estimated-duration u0) (err err-invalid-input))
    (asserts! (get active-status hub) (err err-not-found))
    ;; Create route
    (map-set delivery-routes { route-id: new-route-id }
      {
        route-name: route-name,
        origin-hub: origin-hub,
        access-points: access-points-list,
        delivery-driver: tx-sender,
        vehicle-capacity: vehicle-capacity,
        delivery-day: delivery-day,
        estimated-duration: estimated-duration,
        route-status: "active",
        households-served: u0
      }
    )
    ;; Update counter
    (var-set delivery-route-counter new-route-id)
    (ok new-route-id)
  )
)

;; Enroll household in access program
(define-public (enroll-household (household-size uint)
                                (income-level (string-ascii 50))
                                (dietary-restrictions (string-ascii 150))
                                (preferred-access-point uint))
  (let (
    (current-block stacks-block-height)
    (access-point-info (unwrap! (map-get? access-points { point-id: preferred-access-point }) (err err-not-found)))
  )
    ;; Validate enrollment
    (asserts! (> household-size u0) (err err-invalid-input))
    (asserts! (get active access-point-info) (err err-location-not-served))
    ;; Enroll household
    (map-set household-access { household-id: tx-sender }
      {
        household-size: household-size,
        income-level: income-level,
        dietary-restrictions: dietary-restrictions,
        preferred-access-point: preferred-access-point,
        enrolled-programs: "", ;; to be updated when joining programs
        total-orders: u0,
        monthly-savings: u0,
        access-start-date: current-block,
        active-member: true
      }
    )
    ;; Update counter
    (var-set total-served-households (+ (var-get total-served-households) u1))
    (ok true)
  )
)

;; Update delivery status
(define-public (update-delivery-status (order-id uint) (new-status (string-ascii 20)) (households-served uint))
  (let (
    (order (unwrap! (map-get? community-orders { order-id: order-id }) (err err-not-found)))
  )
    ;; Only order coordinator or contract owner can update status
    (asserts! (or (is-eq tx-sender (get order-coordinator order)) (is-eq tx-sender contract-owner)) (err err-unauthorized))
    ;; Update order status
    (map-set community-orders { order-id: order-id }
      (merge order { order-status: new-status })
    )
    ;; Update delivery counter if delivered
    (if (is-eq new-status "delivered")
      (begin
        (var-set total-deliveries (+ (var-get total-deliveries) u1))
        ;; Record impact metrics
        (record-delivery-impact order-id households-served)
      )
      true
    )
    (ok true)
  )
)

;; Apply subsidy to order
(define-public (apply-subsidy (order-id uint) (subsidy-amount uint))
  (let (
    (order (unwrap! (map-get? community-orders { order-id: order-id }) (err err-not-found)))
  )
    ;; Only contract owner can apply subsidies
    (asserts! (is-eq tx-sender contract-owner) (err err-unauthorized))
    (asserts! (<= subsidy-amount (get total-amount order)) (err err-invalid-input))
    ;; Apply subsidy
    (map-set community-orders { order-id: order-id }
      (merge order {
        subsidy-applied: subsidy-amount,
        total-amount: (- (get total-amount order) subsidy-amount)
      })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get distribution hub details
(define-read-only (get-distribution-hub (hub-id uint))
  (map-get? distribution-hubs { hub-id: hub-id })
)

;; Get produce inventory item
(define-read-only (get-produce-item (item-id uint))
  (map-get? produce-inventory { item-id: item-id })
)

;; Get access point information
(define-read-only (get-access-point (point-id uint))
  (map-get? access-points { point-id: point-id })
)

;; Get community order details
(define-read-only (get-community-order (order-id uint))
  (map-get? community-orders { order-id: order-id })
)

;; Get delivery route information
(define-read-only (get-delivery-route (route-id uint))
  (map-get? delivery-routes { route-id: route-id })
)

;; Get household access information
(define-read-only (get-household-access (household-id principal))
  (map-get? household-access { household-id: household-id })
)

;; Get system-wide statistics
(define-read-only (get-delivery-stats)
  {
    total-hubs: (var-get distribution-hub-counter),
    total-access-points: (var-get access-point-counter),
    total-deliveries: (var-get total-deliveries),
    total-households: (var-get total-served-households),
    total-orders: (var-get community-order-counter),
    total-produce-items: (var-get produce-item-counter)
  }
)

;; Check access point capacity
(define-read-only (check-access-capacity (point-id uint))
  (match (map-get? access-points { point-id: point-id })
    point (get capacity point)
    u0
  )
)

;; Get available produce in area
(define-read-only (get-available-produce-count)
  (var-get produce-item-counter)
)

;; Private Functions

;; Record delivery impact for metrics
(define-private (record-delivery-impact (order-id uint) (households-served uint))
  (let (
    (current-period stacks-block-height)
  )
    ;; Simplified impact recording - would calculate detailed metrics in full implementation
    (map-set impact-metrics { metric-period: current-period }
      {
        total-produce-distributed: u1000, ;; estimated pounds
        households-served: households-served,
        total-cost-savings: u25000, ;; estimated savings
        average-price-per-pound: u5000, ;; micro-STX
        food-waste-prevented: u50, ;; pounds
        community-participation: u85, ;; percentage
        nutritional-access-score: u80 ;; score out of 100
      }
    )
    true
  )
)

;; Calculate delivery route efficiency
(define-private (calculate-route-efficiency (route-id uint))
  ;; Simplified efficiency calculation
  u80
)

;; Determine subsidy eligibility
(define-private (check-subsidy-eligibility (household-id principal))
  (match (map-get? household-access { household-id: household-id })
    household 
      ;; Simplified check - would evaluate income and other factors
      (if (is-eq (get income-level household) "low") u50 u0)
    u0
  )
)
