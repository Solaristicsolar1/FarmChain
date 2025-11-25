;; FarmChain - A comprehensive blockchain for tracking farm produce
;; This contract allows farmers to record crop batches on the blockchain
;; with advanced features for supply chain management

;; Define the block structure for storing crop information
(define-map blocks
  { block-id: uint }
  {
    farmer-name: (string-ascii 32),
    crop-type: (string-ascii 32),
    quantity: uint,
    price-per-unit: uint,
    timestamp: uint,
    prev-hash: (optional (buff 32)),
    quality-grade: (string-ascii 10),
    harvest-location: (string-ascii 50),
    organic-certified: bool,
    expiry-date: uint,
    batch-notes: (string-ascii 100)
  }
)

;; Track registered farmers
(define-map farmers
  { farmer-id: (string-ascii 32) }
  {
    farmer-name: (string-ascii 32),
    registration-date: uint,
    total-blocks: uint,
    reputation-score: uint,
    contact-info: (string-ascii 100),
    verified: bool
  }
)

;; Track crop types and their metadata
(define-map crop-types
  { crop-name: (string-ascii 32) }
  {
    category: (string-ascii 20),
    typical-shelf-life: uint,
    seasonal-availability: (string-ascii 50),
    nutritional-info: (string-ascii 100),
    storage-requirements: (string-ascii 100)
  }
)

;; Track supply chain transfers
(define-map transfers
  { transfer-id: uint }
  {
    block-id: uint,
    from-farmer: (string-ascii 32),
    to-entity: (string-ascii 32),
    transfer-date: uint,
    quantity-transferred: uint,
    transfer-price: uint,
    transport-method: (string-ascii 30),
    quality-at-transfer: (string-ascii 10)
  }
)

;; Track quality inspections
(define-map inspections
  { inspection-id: uint }
  {
    block-id: uint,
    inspector-name: (string-ascii 32),
    inspection-date: uint,
    quality-score: uint,
    safety-compliance: bool,
    inspection-notes: (string-ascii 150),
    certification-level: (string-ascii 20)
  }
)

;; Data variables for counters
(define-data-var block-count uint u0)
(define-data-var transfer-count uint u0)
(define-data-var inspection-count uint u0)
(define-data-var contract-owner principal tx-sender)

;; Error constants
(define-constant ERR-BLOCK-NOT-FOUND (err u404))
(define-constant ERR-INVALID-INPUT (err u400))
(define-constant ERR-FARMER-NOT-FOUND (err u401))
(define-constant ERR-UNAUTHORIZED (err u403))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-TRANSFER-NOT-FOUND (err u405))
(define-constant ERR-INSPECTION-NOT-FOUND (err u406))
(define-constant ERR-INSUFFICIENT-QUANTITY (err u407))

;; Comprehensive input validation for add-block function
;; @param farmer-id: Farmer ID to validate
;; @param crop-type: Crop type to validate
;; @param quantity: Quantity to validate
;; @param price-per-unit: Price to validate
;; @param quality-grade: Quality grade to validate
;; @param expiry-days: Expiry days to validate
;; @returns: True if all inputs valid, error otherwise
(define-private (validate-block-inputs (farmer-id (string-ascii 32))
                                      (crop-type (string-ascii 32))
                                      (quantity uint)
                                      (price-per-unit uint)
                                      (quality-grade (string-ascii 10))
                                      (expiry-days uint))
  (begin
    (asserts! (> (len farmer-id) u0) ERR-INVALID-INPUT)
    (asserts! (> (len crop-type) u0) ERR-INVALID-INPUT)
    (asserts! (> quantity u0) ERR-INVALID-INPUT)
    (asserts! (> price-per-unit u0) ERR-INVALID-INPUT)
    (asserts! (> expiry-days u0) ERR-INVALID-INPUT)
    (asserts! (or (is-eq quality-grade GRADE-A)
                  (is-eq quality-grade GRADE-B)
                  (is-eq quality-grade GRADE-C)
                  (is-eq quality-grade GRADE-PREMIUM)
                  (is-eq quality-grade GRADE-ORGANIC)) ERR-INVALID-INPUT)
    (ok true)))

;; Helper function for input validation
;; @param condition: Boolean condition to check
;; @param error: Error to return if condition fails
;; @returns: True if valid, error otherwise
(define-private (validate-input (condition bool) (error (response bool uint)))
  (if condition
    (ok true)
    error))

;; Quality grade constants
(define-constant GRADE-A "A")
(define-constant GRADE-B "B")
(define-constant GRADE-C "C")
(define-constant GRADE-PREMIUM "Premium")
(define-constant GRADE-ORGANIC "Organic")

;; Time constants
(define-constant SECONDS-PER-DAY u86400)
(define-constant MAX-REPUTATION-SCORE u100)
(define-constant DEFAULT-REPUTATION u100)

;; Register a new farmer in the system
;; @param farmer-id: Unique identifier for the farmer
;; @param farmer-name: Display name of the farmer
;; @param contact-info: Contact information
;; @returns: Success confirmation or error
(define-public (register-farmer (farmer-id (string-ascii 32))
                               (farmer-name (string-ascii 32))
                               (contact-info (string-ascii 100)))
  (let ((current-timestamp (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))))
    
    ;; Validate inputs
    (asserts! (and (> (len farmer-id) u0)
                   (> (len farmer-name) u0)) ERR-INVALID-INPUT)
    
    ;; Check if farmer already exists
    (asserts! (is-none (map-get? farmers { farmer-id: farmer-id })) ERR-ALREADY-EXISTS)
    
    ;; Register the farmer
    (map-set farmers
      { farmer-id: farmer-id }
      {
        farmer-name: farmer-name,
        registration-date: current-timestamp,
        total-blocks: u0,
        reputation-score: DEFAULT-REPUTATION,
        contact-info: contact-info,
        verified: false
      })
    
    (ok true)))

;; Register a new crop type with metadata
;; @param crop-name: Name of the crop
;; @param category: Category (vegetable, fruit, grain, etc.)
;; @param shelf-life: Typical shelf life in days
;; @param seasonal-info: Seasonal availability information
;; @param nutrition-info: Nutritional information
;; @param storage-req: Storage requirements
;; @returns: Success confirmation or error
(define-public (register-crop-type (crop-name (string-ascii 32))
                                  (category (string-ascii 20))
                                  (shelf-life uint)
                                  (seasonal-info (string-ascii 50))
                                  (nutrition-info (string-ascii 100))
                                  (storage-req (string-ascii 100)))
  (begin
    ;; Only contract owner can register crop types
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
    
    ;; Validate inputs
    (asserts! (and (> (len crop-name) u0)
                   (> (len category) u0)
                   (> shelf-life u0)) ERR-INVALID-INPUT)
    
    ;; Check if crop type already exists
    (asserts! (is-none (map-get? crop-types { crop-name: crop-name })) ERR-ALREADY-EXISTS)
    
    ;; Register the crop type
    (map-set crop-types
      { crop-name: crop-name }
      {
        category: category,
        typical-shelf-life: shelf-life,
        seasonal-availability: seasonal-info,
        nutritional-info: nutrition-info,
        storage-requirements: storage-req
      })
    
    (ok true)))

;; Add a new crop batch block to the chain with enhanced metadata
;; @param farmer-id: ID of the registered farmer
;; @param crop-type: Type of crop
;; @param quantity: Amount of crop
;; @param price-per-unit: Price per unit in micro-STX
;; @param quality-grade: Quality grade (A, B, C, Premium, Organic)
;; @param harvest-location: Location where crop was harvested
;; @param organic-cert: Whether the crop is organic certified
;; @param expiry-days: Days until expiry from harvest
;; @param notes: Additional notes about the batch
;; @returns: Block ID of the newly created block
(define-public (add-block (farmer-id (string-ascii 32))
                         (crop-type (string-ascii 32))
                         (quantity uint)
                         (price-per-unit uint)
                         (quality-grade (string-ascii 10))
                         (harvest-location (string-ascii 50))
                         (organic-cert bool)
                         (expiry-days uint)
                         (notes (string-ascii 100)))
  (let ((new-block-id (+ (var-get block-count) u1))
        (current-timestamp (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
        (expiry-timestamp (+ current-timestamp (* expiry-days SECONDS-PER-DAY))) ;; Convert days to seconds
        (farmer-data (unwrap! (map-get? farmers { farmer-id: farmer-id }) ERR-FARMER-NOT-FOUND))
        (prev-hash (if (> (var-get block-count) u0)
                      (some (keccak256 (unwrap-panic (get farmer-name (map-get? blocks { block-id: (var-get block-count) })))))
                      none)))
    
    ;; Validate all inputs using helper function
    (try! (validate-block-inputs farmer-id crop-type quantity price-per-unit quality-grade expiry-days))
    
    ;; Store the new block
    (map-set blocks
      { block-id: new-block-id }
      {
        farmer-name: (get farmer-name farmer-data),
        crop-type: crop-type,
        quantity: quantity,
        price-per-unit: price-per-unit,
        timestamp: current-timestamp,
        prev-hash: prev-hash,
        quality-grade: quality-grade,
        harvest-location: harvest-location,
        organic-certified: organic-cert,
        expiry-date: expiry-timestamp,
        batch-notes: notes
      })
    
    ;; Update farmer's total blocks
    (map-set farmers
      { farmer-id: farmer-id }
      (merge farmer-data { total-blocks: (+ (get total-blocks farmer-data) u1) }))
    
    ;; Update block count
    (var-set block-count new-block-id)
    
    ;; Return the new block ID
    (ok new-block-id)))

;; Record a supply chain transfer
;; @param block-id: ID of the block being transferred
;; @param from-farmer: Farmer transferring the produce
;; @param to-entity: Entity receiving the produce
;; @param quantity: Quantity being transferred
;; @param transfer-price: Price for the transfer
;; @param transport: Transportation method
;; @param quality: Quality at time of transfer
;; @returns: Transfer ID or error
(define-public (record-transfer (block-id uint)
                               (from-farmer (string-ascii 32))
                               (to-entity (string-ascii 32))
                               (quantity uint)
                               (transfer-price uint)
                               (transport (string-ascii 30))
                               (quality (string-ascii 10)))
  (let ((new-transfer-id (+ (var-get transfer-count) u1))
        (current-timestamp (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
        (block-data (unwrap! (map-get? blocks { block-id: block-id }) ERR-BLOCK-NOT-FOUND)))
    
    ;; Validate inputs
    (asserts! (and (> quantity u0)
                   (> (len from-farmer) u0)
                   (> (len to-entity) u0)) ERR-INVALID-INPUT)
    
    ;; Check if sufficient quantity available
    (asserts! (<= quantity (get quantity block-data)) ERR-INSUFFICIENT-QUANTITY)
    
    ;; Record the transfer
    (map-set transfers
      { transfer-id: new-transfer-id }
      {
        block-id: block-id,
        from-farmer: from-farmer,
        to-entity: to-entity,
        transfer-date: current-timestamp,
        quantity-transferred: quantity,
        transfer-price: transfer-price,
        transport-method: transport,
        quality-at-transfer: quality
      })
    
    ;; Update transfer count
    (var-set transfer-count new-transfer-id)
    
    (ok new-transfer-id)))

;; Record a quality inspection
;; @param block-id: ID of the block being inspected
;; @param inspector: Name of the inspector
;; @param quality-score: Quality score (0-100)
;; @param safety-ok: Safety compliance status
;; @param notes: Inspection notes
;; @param cert-level: Certification level
;; @returns: Inspection ID or error
(define-public (record-inspection (block-id uint)
                                 (inspector (string-ascii 32))
                                 (quality-score uint)
                                 (safety-ok bool)
                                 (notes (string-ascii 150))
                                 (cert-level (string-ascii 20)))
  (let ((new-inspection-id (+ (var-get inspection-count) u1))
        (current-timestamp (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
        (block-exists (is-some (map-get? blocks { block-id: block-id }))))
    
    ;; Validate inputs
    (asserts! (and block-exists
                   (> (len inspector) u0)
                   (<= quality-score MAX-REPUTATION-SCORE)) ERR-INVALID-INPUT)
    
    ;; Record the inspection
    (map-set inspections
      { inspection-id: new-inspection-id }
      {
        block-id: block-id,
        inspector-name: inspector,
        inspection-date: current-timestamp,
        quality-score: quality-score,
        safety-compliance: safety-ok,
        inspection-notes: notes,
        certification-level: cert-level
      })
    
    ;; Update inspection count
    (var-set inspection-count new-inspection-id)
    
    (ok new-inspection-id)))

;; Retrieve a block by its ID
;; @param block-id: The ID of the block to retrieve
;; @returns: Block data or error if not found
(define-read-only (get-block (block-id uint))
  (match (map-get? blocks { block-id: block-id })
    block-data (ok block-data)
    ERR-BLOCK-NOT-FOUND))

;; Get farmer information
;; @param farmer-id: The farmer ID to look up
;; @returns: Farmer data or error if not found
(define-read-only (get-farmer (farmer-id (string-ascii 32)))
  (match (map-get? farmers { farmer-id: farmer-id })
    farmer-data (ok farmer-data)
    ERR-FARMER-NOT-FOUND))

;; Get crop type information
;; @param crop-name: The crop name to look up
;; @returns: Crop type data or error if not found
(define-read-only (get-crop-type (crop-name (string-ascii 32)))
  (match (map-get? crop-types { crop-name: crop-name })
    crop-data (ok crop-data)
    ERR-BLOCK-NOT-FOUND))

;; Get transfer information
;; @param transfer-id: The transfer ID to look up
;; @returns: Transfer data or error if not found
(define-read-only (get-transfer (transfer-id uint))
  (match (map-get? transfers { transfer-id: transfer-id })
    transfer-data (ok transfer-data)
    ERR-TRANSFER-NOT-FOUND))

;; Get inspection information
;; @param inspection-id: The inspection ID to look up
;; @returns: Inspection data or error if not found
(define-read-only (get-inspection (inspection-id uint))
  (match (map-get? inspections { inspection-id: inspection-id })
    inspection-data (ok inspection-data)
    ERR-INSPECTION-NOT-FOUND))

;; Get the total number of blocks in the chain
;; @returns: Current block count
(define-read-only (get-chain-length)
  (ok (var-get block-count)))

;; Get total number of transfers
;; @returns: Current transfer count
(define-read-only (get-transfer-count)
  (ok (var-get transfer-count)))

;; Get total number of inspections
;; @returns: Current inspection count
(define-read-only (get-inspection-count)
  (ok (var-get inspection-count)))

;; Calculate total value of a block (quantity * price-per-unit)
;; @param block-id: The ID of the block
;; @returns: Total value or error if block not found
(define-read-only (get-block-value (block-id uint))
  (match (map-get? blocks { block-id: block-id })
    block-data (ok (* (get quantity block-data) (get price-per-unit block-data)))
    ERR-BLOCK-NOT-FOUND))

;; Check if a block has expired
;; @param block-id: The ID of the block to check
;; @returns: True if expired, false if still fresh, error if block not found
(define-read-only (is-block-expired (block-id uint))
  (let ((current-timestamp (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))))
    (match (map-get? blocks { block-id: block-id })
      block-data (ok (> current-timestamp (get expiry-date block-data)))
      ERR-BLOCK-NOT-FOUND)))

;; Verify farmer status
;; @param farmer-id: The farmer ID to verify
;; @returns: Success or error
(define-public (verify-farmer (farmer-id (string-ascii 32)))
  (let ((farmer-data (unwrap! (map-get? farmers { farmer-id: farmer-id }) ERR-FARMER-NOT-FOUND)))
    
    ;; Only contract owner can verify farmers
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
    
    ;; Update farmer verification status
    (map-set farmers
      { farmer-id: farmer-id }
      (merge farmer-data { verified: true }))
    
    (ok true)))

;; Update farmer reputation score
;; @param farmer-id: The farmer ID
;; @param new-score: New reputation score (0-100)
;; @returns: Success or error
(define-public (update-reputation (farmer-id (string-ascii 32)) (new-score uint))
  (let ((farmer-data (unwrap! (map-get? farmers { farmer-id: farmer-id }) ERR-FARMER-NOT-FOUND)))
    
    ;; Only contract owner can update reputation
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
    (asserts! (<= new-score MAX-REPUTATION-SCORE) ERR-INVALID-INPUT)
    
    ;; Update farmer reputation
    (map-set farmers
      { farmer-id: farmer-id }
      (merge farmer-data { reputation-score: new-score }))
    
    (ok true)))
