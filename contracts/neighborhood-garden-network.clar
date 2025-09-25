;; Neighborhood Garden Network Contract
;; Coordinated urban farming spaces and crop-sharing infrastructure
;; Facilitates community garden management, crop planning, and resource sharing

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only u100)
(define-constant err-unauthorized u101)
(define-constant err-not-found u102)
(define-constant err-already-exists u103)
(define-constant err-invalid-input u104)
(define-constant err-garden-full u105)
(define-constant err-plot-occupied u106)
(define-constant err-insufficient-harvest u107)
(define-constant err-season-locked u108)

;; Data Variables
(define-data-var garden-id-counter uint u0)
(define-data-var plot-id-counter uint u0)
(define-data-var harvest-id-counter uint u0)
(define-data-var resource-id-counter uint u0)
(define-data-var total-gardens uint u0)
(define-data-var total-plots uint u0)
(define-data-var total-volunteers uint u0)

;; Data Maps
;; Community gardens registry
(define-map gardens
  { garden-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 150),
    coordinator: principal,
    total-plots: uint,
    available-plots: uint,
    established-date: uint,
    garden-type: (string-ascii 50),
    water-access: bool,
    tool-storage: bool,
    community-rules: (string-ascii 300),
    active: bool
  }
)

;; Individual garden plots
(define-map garden-plots
  { plot-id: uint }
  {
    garden-id: uint,
    plot-number: uint,
    assigned-gardener: (optional principal),
    plot-size: uint, ;; square feet
    soil-condition: (string-ascii 50),
    current-crop: (string-ascii 100),
    planting-date: uint,
    expected-harvest: uint,
    plot-status: (string-ascii 20),
    maintenance-notes: (string-ascii 200)
  }
)

;; Harvest tracking and distribution
(define-map harvests
  { harvest-id: uint }
  {
    plot-id: uint,
    gardener: principal,
    crop-type: (string-ascii 100),
    quantity-harvested: uint, ;; in pounds
    harvest-date: uint,
    quality-grade: (string-ascii 20),
    shared-amount: uint, ;; amount shared with community
    distribution-method: (string-ascii 50),
    harvest-notes: (string-ascii 200)
  }
)

;; Resource sharing (tools, seeds, knowledge)
(define-map shared-resources
  { resource-id: uint }
  {
    resource-name: (string-ascii 100),
    resource-type: (string-ascii 50),
    owner: principal,
    garden-location: uint,
    availability-schedule: (string-ascii 100),
    condition: (string-ascii 50),
    usage-instructions: (string-ascii 200),
    currently-borrowed: bool,
    borrower: (optional principal),
    return-date: uint
  }
)

;; Volunteer coordination
(define-map garden-volunteers
  { garden-id: uint, volunteer: principal }
  {
    volunteer-role: (string-ascii 50),
    skills: (string-ascii 150),
    availability: (string-ascii 100),
    hours-contributed: uint,
    joined-date: uint,
    active-status: bool
  }
)

;; Seasonal crop planning
(define-map crop-planning
  { garden-id: uint, season: (string-ascii 20) }
  {
    planned-crops: (string-ascii 200),
    planting-schedule: (string-ascii 200),
    resource-requirements: (string-ascii 200),
    expected-yield: uint,
    community-allocation: uint,
    planning-status: (string-ascii 20)
  }
)

;; Knowledge sharing and best practices
(define-map garden-knowledge
  { garden-id: uint, topic: (string-ascii 50) }
  {
    contributor: principal,
    knowledge-type: (string-ascii 50),
    content: (string-ascii 300),
    effectiveness-rating: uint,
    date-shared: uint,
    usage-count: uint
  }
)

;; Public Functions

;; Register a new community garden
(define-public (register-garden (name (string-ascii 100))
                               (location (string-ascii 150))
                               (plot-count uint)
                               (garden-type (string-ascii 50))
                               (water-access bool)
                               (tool-storage bool)
                               (community-rules (string-ascii 300)))
  (let (
    (new-garden-id (+ (var-get garden-id-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Validate inputs
    (asserts! (> (len name) u0) (err err-invalid-input))
    (asserts! (> plot-count u0) (err err-invalid-input))
    ;; Register garden
    (map-set gardens { garden-id: new-garden-id }
      {
        name: name,
        location: location,
        coordinator: tx-sender,
        total-plots: plot-count,
        available-plots: plot-count,
        established-date: current-block,
        garden-type: garden-type,
        water-access: water-access,
        tool-storage: tool-storage,
        community-rules: community-rules,
        active: true
      }
    )
    ;; Update counters
    (var-set garden-id-counter new-garden-id)
    (var-set total-gardens (+ (var-get total-gardens) u1))
    (ok new-garden-id)
  )
)

;; Assign a plot to a gardener
(define-public (assign-plot (garden-id uint) (plot-number uint) (gardener principal))
  (let (
    (garden (unwrap! (map-get? gardens { garden-id: garden-id }) (err err-not-found)))
    (new-plot-id (+ (var-get plot-id-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Validate assignment
    (asserts! (get active garden) (err err-not-found))
    (asserts! (> (get available-plots garden) u0) (err err-garden-full))
    (asserts! (<= plot-number (get total-plots garden)) (err err-invalid-input))
    ;; Only garden coordinator can assign plots
    (asserts! (is-eq tx-sender (get coordinator garden)) (err err-unauthorized))
    ;; Create plot assignment
    (map-set garden-plots { plot-id: new-plot-id }
      {
        garden-id: garden-id,
        plot-number: plot-number,
        assigned-gardener: (some gardener),
        plot-size: u100, ;; default 100 sq ft
        soil-condition: "good",
        current-crop: "unplanted",
        planting-date: u0,
        expected-harvest: u0,
        plot-status: "assigned",
        maintenance-notes: ""
      }
    )
    ;; Update garden availability
    (map-set gardens { garden-id: garden-id }
      (merge garden { available-plots: (- (get available-plots garden) u1) })
    )
    ;; Update counters
    (var-set plot-id-counter new-plot-id)
    (var-set total-plots (+ (var-get total-plots) u1))
    (ok new-plot-id)
  )
)

;; Plant crops in assigned plot
(define-public (plant-crop (plot-id uint) (crop-type (string-ascii 100)) (expected-harvest-date uint))
  (let (
    (plot (unwrap! (map-get? garden-plots { plot-id: plot-id }) (err err-not-found)))
    (current-block stacks-block-height)
  )
    ;; Validate planting
    (asserts! (match (get assigned-gardener plot) gardener (is-eq gardener tx-sender) false) (err err-unauthorized))
    (asserts! (is-eq (get plot-status plot) "assigned") (err err-invalid-input))
    (asserts! (> expected-harvest-date current-block) (err err-invalid-input))
    ;; Update plot with crop information
    (map-set garden-plots { plot-id: plot-id }
      (merge plot {
        current-crop: crop-type,
        planting-date: current-block,
        expected-harvest: expected-harvest-date,
        plot-status: "planted"
      })
    )
    (ok true)
  )
)

;; Record harvest from plot
(define-public (record-harvest (plot-id uint)
                             (crop-type (string-ascii 100))
                             (quantity-harvested uint)
                             (quality-grade (string-ascii 20))
                             (shared-amount uint)
                             (distribution-method (string-ascii 50)))
  (let (
    (plot (unwrap! (map-get? garden-plots { plot-id: plot-id }) (err err-not-found)))
    (new-harvest-id (+ (var-get harvest-id-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Validate harvest recording
    (asserts! (match (get assigned-gardener plot) gardener (is-eq gardener tx-sender) false) (err err-unauthorized))
    (asserts! (is-eq (get plot-status plot) "planted") (err err-invalid-input))
    (asserts! (> quantity-harvested u0) (err err-invalid-input))
    (asserts! (<= shared-amount quantity-harvested) (err err-invalid-input))
    ;; Record harvest
    (map-set harvests { harvest-id: new-harvest-id }
      {
        plot-id: plot-id,
        gardener: tx-sender,
        crop-type: crop-type,
        quantity-harvested: quantity-harvested,
        harvest-date: current-block,
        quality-grade: quality-grade,
        shared-amount: shared-amount,
        distribution-method: distribution-method,
        harvest-notes: ""
      }
    )
    ;; Update plot status
    (map-set garden-plots { plot-id: plot-id }
      (merge plot {
        plot-status: "harvested",
        maintenance-notes: "Ready for next planting cycle"
      })
    )
    ;; Update counter
    (var-set harvest-id-counter new-harvest-id)
    (ok new-harvest-id)
  )
)

;; Add shared resource to garden
(define-public (add-shared-resource (garden-id uint)
                                  (resource-name (string-ascii 100))
                                  (resource-type (string-ascii 50))
                                  (availability-schedule (string-ascii 100))
                                  (condition (string-ascii 50))
                                  (usage-instructions (string-ascii 200)))
  (let (
    (garden (unwrap! (map-get? gardens { garden-id: garden-id }) (err err-not-found)))
    (new-resource-id (+ (var-get resource-id-counter) u1))
    (current-block stacks-block-height)
  )
    ;; Validate resource addition
    (asserts! (get active garden) (err err-not-found))
    (asserts! (> (len resource-name) u0) (err err-invalid-input))
    ;; Add resource
    (map-set shared-resources { resource-id: new-resource-id }
      {
        resource-name: resource-name,
        resource-type: resource-type,
        owner: tx-sender,
        garden-location: garden-id,
        availability-schedule: availability-schedule,
        condition: condition,
        usage-instructions: usage-instructions,
        currently-borrowed: false,
        borrower: none,
        return-date: u0
      }
    )
    ;; Update counter
    (var-set resource-id-counter new-resource-id)
    (ok new-resource-id)
  )
)

;; Borrow shared resource
(define-public (borrow-resource (resource-id uint) (return-date uint))
  (let (
    (resource (unwrap! (map-get? shared-resources { resource-id: resource-id }) (err err-not-found)))
    (current-block stacks-block-height)
  )
    ;; Validate borrowing
    (asserts! (not (get currently-borrowed resource)) (err err-plot-occupied))
    (asserts! (> return-date current-block) (err err-invalid-input))
    ;; Update resource status
    (map-set shared-resources { resource-id: resource-id }
      (merge resource {
        currently-borrowed: true,
        borrower: (some tx-sender),
        return-date: return-date
      })
    )
    (ok true)
  )
)

;; Join garden as volunteer
(define-public (join-as-volunteer (garden-id uint)
                                (volunteer-role (string-ascii 50))
                                (skills (string-ascii 150))
                                (availability (string-ascii 100)))
  (let (
    (garden (unwrap! (map-get? gardens { garden-id: garden-id }) (err err-not-found)))
    (current-block stacks-block-height)
  )
    ;; Validate volunteer registration
    (asserts! (get active garden) (err err-not-found))
    (asserts! (> (len skills) u0) (err err-invalid-input))
    ;; Register volunteer
    (map-set garden-volunteers { garden-id: garden-id, volunteer: tx-sender }
      {
        volunteer-role: volunteer-role,
        skills: skills,
        availability: availability,
        hours-contributed: u0,
        joined-date: current-block,
        active-status: true
      }
    )
    ;; Update counter
    (var-set total-volunteers (+ (var-get total-volunteers) u1))
    (ok true)
  )
)

;; Share knowledge or best practices
(define-public (share-knowledge (garden-id uint)
                              (topic (string-ascii 50))
                              (knowledge-type (string-ascii 50))
                              (content (string-ascii 300)))
  (let (
    (garden (unwrap! (map-get? gardens { garden-id: garden-id }) (err err-not-found)))
    (current-block stacks-block-height)
  )
    ;; Validate knowledge sharing
    (asserts! (get active garden) (err err-not-found))
    (asserts! (> (len content) u0) (err err-invalid-input))
    ;; Record knowledge
    (map-set garden-knowledge { garden-id: garden-id, topic: topic }
      {
        contributor: tx-sender,
        knowledge-type: knowledge-type,
        content: content,
        effectiveness-rating: u3, ;; default neutral rating
        date-shared: current-block,
        usage-count: u0
      }
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get garden details
(define-read-only (get-garden (garden-id uint))
  (map-get? gardens { garden-id: garden-id })
)

;; Get plot information
(define-read-only (get-plot (plot-id uint))
  (map-get? garden-plots { plot-id: plot-id })
)

;; Get harvest record
(define-read-only (get-harvest (harvest-id uint))
  (map-get? harvests { harvest-id: harvest-id })
)

;; Get shared resource
(define-read-only (get-shared-resource (resource-id uint))
  (map-get? shared-resources { resource-id: resource-id })
)

;; Get volunteer information
(define-read-only (get-volunteer (garden-id uint) (volunteer principal))
  (map-get? garden-volunteers { garden-id: garden-id, volunteer: volunteer })
)

;; Get network statistics
(define-read-only (get-network-stats)
  {
    total-gardens: (var-get total-gardens),
    total-plots: (var-get total-plots),
    total-volunteers: (var-get total-volunteers),
    total-harvests: (var-get harvest-id-counter),
    total-shared-resources: (var-get resource-id-counter)
  }
)

;; Check plot availability in garden
(define-read-only (check-garden-availability (garden-id uint))
  (match (map-get? gardens { garden-id: garden-id })
    garden (get available-plots garden)
    u0
  )
)

;; Get seasonal crop plan
(define-read-only (get-crop-plan (garden-id uint) (season (string-ascii 20)))
  (map-get? crop-planning { garden-id: garden-id, season: season })
)

;; Private Functions

;; Calculate harvest efficiency for a garden
(define-private (calculate-harvest-efficiency (garden-id uint))
  ;; Simplified calculation - would analyze harvest data in full implementation
  u75
)

;; Determine optimal planting schedule
(define-private (get-optimal-planting-date (crop-type (string-ascii 100)) (current-date uint))
  ;; Simplified scheduling - would consider crop-specific timing in full implementation
  (+ current-date u720) ;; 10 days from now
)

;; Check resource availability
(define-private (is-resource-available (resource-id uint))
  (match (map-get? shared-resources { resource-id: resource-id })
    resource (not (get currently-borrowed resource))
    false
  )
)
