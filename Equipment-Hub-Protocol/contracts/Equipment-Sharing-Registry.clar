;; Peer-to-Peer Equipment Lease Platform Smart Contract
;; A decentralized marketplace enabling direct equipment leasing between parties with automated
;; payment processing, NFT-based lease rights, maintenance tracking, and transparent governance.
;; Built on Stacks blockchain for secure, trustless equipment sharing economy.

;; Error constants for transaction failures and validation
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-LEASE-EXPIRED (err u105))
(define-constant ERR-LEASE-INACTIVE (err u106))
(define-constant ERR-INVALID-DURATION (err u107))
(define-constant ERR-EQUIPMENT-UNAVAILABLE (err u108))
(define-constant ERR-PAYMENT-FAILED (err u109))
(define-constant ERR-INVALID-PRINCIPAL (err u110))
(define-constant ERR-MAINTENANCE-REQUIRED (err u111))
(define-constant ERR-INVALID-INPUT (err u112))

;; Equipment classification categories for marketplace organization
(define-constant equipment-category-construction "construction")
(define-constant equipment-category-medical "medical")
(define-constant equipment-category-industrial "industrial")
(define-constant equipment-category-technology "technology")
(define-constant equipment-category-automotive "automotive")

;; Equipment condition rating system for transparency
(define-constant equipment-condition-new "new")
(define-constant equipment-condition-excellent "excellent")
(define-constant equipment-condition-good "good")
(define-constant equipment-condition-fair "fair")

;; Payment transaction type identifiers
(define-constant transaction-type-monthly "monthly")
(define-constant transaction-type-deposit "deposit")
(define-constant transaction-type-penalty "penalty")
(define-constant transaction-type-maintenance "maintenance")

;; Blockchain timing constants for lease duration calculations
(define-constant blocks-per-month u4320)
(define-constant blocks-per-quarter u8640)

;; Platform fee constraints (basis points, 1000 = 10% maximum)
(define-constant maximum-platform-fee u1000)
(define-constant basis-points-divisor u10000)

;; Administrative control variables
(define-data-var platform-administrator principal tx-sender)
(define-data-var current-platform-fee-rate uint u250)
(define-data-var marketplace-paused bool false)

;; Global identifier counters for unique entity tracking
(define-data-var total-equipment-registered uint u0)
(define-data-var total-leases-created uint u0)
(define-data-var total-payments-processed uint u0)
(define-data-var total-maintenance-records uint u0)

;; Comprehensive equipment data structure storing all asset details
(define-map registered-equipment-database
  { equipment-identifier: uint }
  {
    equipment-name: (string-ascii 256),
    equipment-description: (string-ascii 512),
    equipment-owner: principal,
    estimated-value: uint,
    equipment-category: (string-ascii 64),
    current-condition: (string-ascii 32),
    available-for-lease: bool,
    next-maintenance-block: uint,
    registration-block-height: uint
  }
)

;; Complete lease agreement data structure with all contractual terms
(define-map active-lease-agreements
  { lease-identifier: uint }
  {
    leased-equipment-id: uint,
    equipment-owner: principal,
    equipment-renter: principal,
    lease-start-block: uint,
    lease-expiration-block: uint,
    monthly-payment-amount: uint,
    security-deposit-amount: uint,
    lease-currently-active: bool,
    cumulative-payments-received: uint,
    next-payment-due-block: uint,
    agreement-creation-block: uint
  }
)

;; Non-fungible token representing transferable lease ownership rights
(define-non-fungible-token lease-ownership-token uint)

;; Comprehensive payment transaction ledger for financial transparency
(define-map payment-transaction-ledger
  { lease-identifier: uint, transaction-identifier: uint }
  {
    transaction-amount: uint,
    transaction-block-height: uint,
    transaction-category: (string-ascii 32),
    payment-sender: principal
  }
)

;; Equipment maintenance history for lifecycle tracking and accountability
(define-map equipment-maintenance-records
  { equipment-identifier: uint, maintenance-record-id: uint }
  {
    maintenance-service-type: (string-ascii 64),
    maintenance-cost: uint,
    service-provider: principal,
    service-completion-block: uint,
    maintenance-notes: (string-ascii 256)
  }
)

;; Validates equipment category against predefined classification system
(define-private (validate-equipment-category (category (string-ascii 64)))
  (or (is-eq category equipment-category-construction)
      (is-eq category equipment-category-medical)
      (is-eq category equipment-category-industrial)
      (is-eq category equipment-category-technology)
      (is-eq category equipment-category-automotive))
)

;; Validates equipment condition rating against standard scale
(define-private (validate-equipment-condition (condition (string-ascii 32)))
  (or (is-eq condition equipment-condition-new)
      (is-eq condition equipment-condition-excellent)
      (is-eq condition equipment-condition-good)
      (is-eq condition equipment-condition-fair))
)

;; Validates payment transaction type for proper categorization
(define-private (validate-transaction-type (transaction-type (string-ascii 32)))
  (or (is-eq transaction-type transaction-type-monthly)
      (is-eq transaction-type transaction-type-deposit)
      (is-eq transaction-type transaction-type-penalty)
      (is-eq transaction-type transaction-type-maintenance))
)

;; Verifies equipment identifier exists within valid range
(define-private (validate-equipment-identifier (equipment-id uint))
  (and (> equipment-id u0) 
       (<= equipment-id (var-get total-equipment-registered)))
)

;; Verifies lease identifier exists within valid range
(define-private (validate-lease-identifier (lease-id uint))
  (and (> lease-id u0) 
       (<= lease-id (var-get total-leases-created)))
)

;; Ensures standard string input is non-empty
(define-private (validate-string-not-empty (input (string-ascii 256)))
  (> (len input) u0)
)

;; Ensures extended string input is non-empty
(define-private (validate-long-string-not-empty (input (string-ascii 512)))
  (> (len input) u0)
)

;; Ensures medium-length string input is non-empty
(define-private (validate-medium-string-not-empty (input (string-ascii 64)))
  (> (len input) u0)
)

;; Verifies transaction sender has administrative privileges
(define-private (verify-administrator-access)
  (is-eq tx-sender (var-get platform-administrator))
)

;; Checks marketplace operational status
(define-private (verify-marketplace-operational)
  (not (var-get marketplace-paused))
)

;; Registers new equipment to the marketplace with comprehensive validation
;; Returns unique equipment identifier upon successful registration
(define-public (register-new-equipment 
    (name (string-ascii 256)) 
    (description (string-ascii 512))
    (value uint)
    (category (string-ascii 64))
    (condition (string-ascii 32)))
  (let ((next-equipment-id (+ (var-get total-equipment-registered) u1)))
    (asserts! (verify-marketplace-operational) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> value u0) ERR-INVALID-AMOUNT)
    (asserts! (validate-string-not-empty name) ERR-INVALID-INPUT)
    (asserts! (validate-long-string-not-empty description) ERR-INVALID-INPUT)
    (asserts! (validate-equipment-category category) ERR-INVALID-INPUT)
    (asserts! (validate-equipment-condition condition) ERR-INVALID-INPUT)
    
    (map-set registered-equipment-database
      { equipment-identifier: next-equipment-id }
      {
        equipment-name: name,
        equipment-description: description,
        equipment-owner: tx-sender,
        estimated-value: value,
        equipment-category: category,
        current-condition: condition,
        available-for-lease: true,
        next-maintenance-block: (+ block-height blocks-per-quarter),
        registration-block-height: block-height
      }
    )
    
    (var-set total-equipment-registered next-equipment-id)
    (ok next-equipment-id)
  )
)

;; Updates equipment availability status for lease marketplace
;; Only equipment owner can modify availability
(define-public (update-equipment-availability (equipment-id uint) (is-available bool))
  (let ((equipment-data (unwrap! (map-get? registered-equipment-database { equipment-identifier: equipment-id }) ERR-NOT-FOUND)))
    (asserts! (verify-marketplace-operational) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-equipment-identifier equipment-id) ERR-INVALID-INPUT)
    (asserts! (is-eq tx-sender (get equipment-owner equipment-data)) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set registered-equipment-database
      { equipment-identifier: equipment-id }
      (merge equipment-data { available-for-lease: is-available })
    )
    (ok true)
  )
)

;; Creates new lease agreement between equipment owner and renter
;; Mints NFT representing lease rights to the renter
;; Returns unique lease identifier upon success
(define-public (initiate-lease-agreement 
    (equipment-id uint)
    (renter principal)
    (lease-duration uint)
    (monthly-rate uint)
    (security-deposit uint))
  (let (
    (equipment-data (unwrap! (map-get? registered-equipment-database { equipment-identifier: equipment-id }) ERR-NOT-FOUND))
    (next-lease-id (+ (var-get total-leases-created) u1))
  )
    (asserts! (verify-marketplace-operational) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-equipment-identifier equipment-id) ERR-INVALID-INPUT)
    (asserts! (is-eq tx-sender (get equipment-owner equipment-data)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (get available-for-lease equipment-data) ERR-EQUIPMENT-UNAVAILABLE)
    (asserts! (> lease-duration u0) ERR-INVALID-DURATION)
    (asserts! (> monthly-rate u0) ERR-INVALID-AMOUNT)
    (asserts! (>= security-deposit u0) ERR-INVALID-AMOUNT)
    (asserts! (is-standard renter) ERR-INVALID-PRINCIPAL)
    
    (map-set active-lease-agreements
      { lease-identifier: next-lease-id }
      {
        leased-equipment-id: equipment-id,
        equipment-owner: tx-sender,
        equipment-renter: renter,
        lease-start-block: block-height,
        lease-expiration-block: (+ block-height lease-duration),
        monthly-payment-amount: monthly-rate,
        security-deposit-amount: security-deposit,
        lease-currently-active: false,
        cumulative-payments-received: u0,
        next-payment-due-block: (+ block-height blocks-per-month),
        agreement-creation-block: block-height
      }
    )
    
    (map-set registered-equipment-database
      { equipment-identifier: equipment-id }
      (merge equipment-data { available-for-lease: false })
    )
    
    (try! (nft-mint? lease-ownership-token next-lease-id renter))
    
    (var-set total-leases-created next-lease-id)
    (ok next-lease-id)
  )
)

;; Processes payment for active lease with automatic fee distribution
;; Transfers payment to equipment owner and platform fee to administrator
;; Returns payment transaction identifier
(define-public (process-lease-payment (lease-id uint) (payment-category (string-ascii 32)))
  (let (
    (lease-data (unwrap! (map-get? active-lease-agreements { lease-identifier: lease-id }) ERR-NOT-FOUND))
    (next-payment-id (+ (var-get total-payments-processed) u1))
    (calculated-payment-amount (if (is-eq payment-category transaction-type-deposit)
                        (get security-deposit-amount lease-data)
                        (get monthly-payment-amount lease-data)))
    (calculated-platform-fee (/ (* calculated-payment-amount (var-get current-platform-fee-rate)) basis-points-divisor))
    (owner-payment-amount (- calculated-payment-amount calculated-platform-fee))
  )
    (asserts! (verify-marketplace-operational) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-lease-identifier lease-id) ERR-INVALID-INPUT)
    (asserts! (validate-transaction-type payment-category) ERR-INVALID-INPUT)
    (asserts! (or (is-eq tx-sender (get equipment-renter lease-data)) 
                  (is-eq tx-sender (get equipment-owner lease-data))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= block-height (get lease-expiration-block lease-data)) ERR-LEASE-EXPIRED)
    
    (try! (stx-transfer? owner-payment-amount tx-sender (get equipment-owner lease-data)))
    
    (if (> calculated-platform-fee u0)
      (try! (stx-transfer? calculated-platform-fee tx-sender (var-get platform-administrator)))
      true
    )
    
    (map-set payment-transaction-ledger
      { lease-identifier: lease-id, transaction-identifier: next-payment-id }
      {
        transaction-amount: calculated-payment-amount,
        transaction-block-height: block-height,
        transaction-category: payment-category,
        payment-sender: tx-sender
      }
    )
    
    (let ((updated-lease-data (merge lease-data {
      lease-currently-active: true,
      cumulative-payments-received: (+ (get cumulative-payments-received lease-data) calculated-payment-amount),
      next-payment-due-block: (if (is-eq payment-category transaction-type-monthly)
                             (+ block-height blocks-per-month)
                             (get next-payment-due-block lease-data))
    })))
      (map-set active-lease-agreements { lease-identifier: lease-id } updated-lease-data)
    )
    
    (var-set total-payments-processed next-payment-id)
    (ok next-payment-id)
  )
)

;; Terminates active lease agreement and releases equipment
;; Burns lease NFT and marks equipment as available
;; Can be called by either equipment owner or renter
(define-public (terminate-lease-agreement (lease-id uint))
  (let ((lease-data (unwrap! (map-get? active-lease-agreements { lease-identifier: lease-id }) ERR-NOT-FOUND)))
    (asserts! (verify-marketplace-operational) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-lease-identifier lease-id) ERR-INVALID-INPUT)
    (asserts! (or (is-eq tx-sender (get equipment-owner lease-data))
                  (is-eq tx-sender (get equipment-renter lease-data))) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (get lease-currently-active lease-data) ERR-LEASE-INACTIVE)
    
    (map-set active-lease-agreements
      { lease-identifier: lease-id }
      (merge lease-data { lease-currently-active: false })
    )
    
    (let ((equipment-data (unwrap! (map-get? registered-equipment-database { equipment-identifier: (get leased-equipment-id lease-data) }) ERR-NOT-FOUND)))
      (map-set registered-equipment-database
        { equipment-identifier: (get leased-equipment-id lease-data) }
        (merge equipment-data { available-for-lease: true })
      )
    )
    
    (try! (nft-burn? lease-ownership-token lease-id (get equipment-renter lease-data)))
    
    (ok true)
  )
)

;; Records maintenance service performed on equipment
;; Updates next maintenance due date automatically
;; Only equipment owner can log maintenance
(define-public (record-maintenance-service 
    (equipment-id uint)
    (service-type (string-ascii 64))
    (service-cost uint)
    (service-notes (string-ascii 256)))
  (let (
    (equipment-data (unwrap! (map-get? registered-equipment-database { equipment-identifier: equipment-id }) ERR-NOT-FOUND))
    (next-maintenance-id (+ (var-get total-maintenance-records) u1))
  )
    (asserts! (verify-marketplace-operational) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-equipment-identifier equipment-id) ERR-INVALID-INPUT)
    (asserts! (validate-medium-string-not-empty service-type) ERR-INVALID-INPUT)
    (asserts! (>= service-cost u0) ERR-INVALID-AMOUNT)
    (asserts! (validate-string-not-empty service-notes) ERR-INVALID-INPUT)
    (asserts! (is-eq tx-sender (get equipment-owner equipment-data)) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set equipment-maintenance-records
      { equipment-identifier: equipment-id, maintenance-record-id: next-maintenance-id }
      {
        maintenance-service-type: service-type,
        maintenance-cost: service-cost,
        service-provider: tx-sender,
        service-completion-block: block-height,
        maintenance-notes: service-notes
      }
    )
    
    (map-set registered-equipment-database
      { equipment-identifier: equipment-id }
      (merge equipment-data { next-maintenance-block: (+ block-height blocks-per-quarter) })
    )
    
    (var-set total-maintenance-records next-maintenance-id)
    (ok next-maintenance-id)
  )
)

;; Transfers lease ownership rights to new renter via NFT transfer
;; Updates lease agreement with new renter principal
;; Only current lease holder can initiate transfer
(define-public (transfer-lease-ownership (lease-id uint) (new-renter principal))
  (let ((lease-data (unwrap! (map-get? active-lease-agreements { lease-identifier: lease-id }) ERR-NOT-FOUND)))
    (asserts! (verify-marketplace-operational) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-lease-identifier lease-id) ERR-INVALID-INPUT)
    (asserts! (is-eq tx-sender (get equipment-renter lease-data)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (get lease-currently-active lease-data) ERR-LEASE-INACTIVE)
    (asserts! (is-standard new-renter) ERR-INVALID-PRINCIPAL)
    
    (try! (nft-transfer? lease-ownership-token lease-id tx-sender new-renter))
    
    (map-set active-lease-agreements
      { lease-identifier: lease-id }
      (merge lease-data { equipment-renter: new-renter })
    )
    
    (ok true)
  )
)

;; Retrieves complete equipment information from registry
(define-read-only (get-equipment-details (equipment-id uint))
  (map-get? registered-equipment-database { equipment-identifier: equipment-id })
)

;; Retrieves complete lease agreement information
(define-read-only (get-lease-details (lease-id uint))
  (map-get? active-lease-agreements { lease-identifier: lease-id })
)

;; Retrieves specific payment transaction details from ledger
(define-read-only (get-payment-transaction-details (lease-id uint) (payment-id uint))
  (map-get? payment-transaction-ledger { lease-identifier: lease-id, transaction-identifier: payment-id })
)

;; Retrieves specific maintenance service record
(define-read-only (get-maintenance-record-details (equipment-id uint) (maintenance-id uint))
  (map-get? equipment-maintenance-records { equipment-identifier: equipment-id, maintenance-record-id: maintenance-id })
)

;; Checks if lease payment is past due date
(define-read-only (check-payment-overdue-status (lease-id uint))
  (match (map-get? active-lease-agreements { lease-identifier: lease-id })
    lease-data (and (get lease-currently-active lease-data) (> block-height (get next-payment-due-block lease-data)))
    false
  )
)

;; Checks if equipment maintenance is due or overdue
(define-read-only (check-maintenance-due-status (equipment-id uint))
  (match (map-get? registered-equipment-database { equipment-identifier: equipment-id })
    equipment-data (>= block-height (get next-maintenance-block equipment-data))
    false
  )
)

;; Returns current owner of lease ownership NFT
(define-read-only (get-lease-token-holder (lease-id uint))
  (nft-get-owner? lease-ownership-token lease-id)
)

;; Returns total count of registered equipment on platform
(define-read-only (get-total-equipment-count)
  (var-get total-equipment-registered)
)

;; Returns total count of lease agreements created
(define-read-only (get-total-lease-count)
  (var-get total-leases-created)
)

;; Transfers platform administrative control to new address
;; Only current administrator can execute transfer
(define-public (transfer-platform-administration (new-administrator principal))
  (begin
    (asserts! (verify-administrator-access) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-standard new-administrator) ERR-INVALID-PRINCIPAL)
    (var-set platform-administrator new-administrator)
    (ok true)
  )
)

;; Updates platform fee rate with maximum cap enforcement
;; Only administrator can modify fee structure
(define-public (update-platform-fee-rate (new-fee-rate uint))
  (begin
    (asserts! (verify-administrator-access) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= new-fee-rate maximum-platform-fee) ERR-INVALID-AMOUNT)
    (var-set current-platform-fee-rate new-fee-rate)
    (ok true)
  )
)

;; Toggles marketplace pause state for emergency situations
;; Only administrator can pause or resume marketplace
(define-public (toggle-marketplace-pause-state)
  (begin
    (asserts! (verify-administrator-access) ERR-UNAUTHORIZED-ACCESS)
    (var-set marketplace-paused (not (var-get marketplace-paused)))
    (ok (var-get marketplace-paused))
  )
)

;; Emergency fund extraction for contract balance recovery
;; Only available when marketplace is paused and requires administrator
(define-public (emergency-fund-withdrawal (withdrawal-amount uint))
  (begin
    (asserts! (verify-administrator-access) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (var-get marketplace-paused) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> withdrawal-amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? withdrawal-amount (as-contract tx-sender) (var-get platform-administrator)))
    (ok true)
  )
)