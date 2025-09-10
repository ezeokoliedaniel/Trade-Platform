;; Decentralized Commerce Hub - Smart Contract for Peer-to-Peer Marketplace
;;
;; A fully-featured decentralized marketplace enabling direct peer-to-peer commerce with 
;; automated escrow payments, comprehensive inventory tracking, built-in dispute resolution,
;; customer review system, and transparent fee distribution mechanism for platform sustainability

;; Platform Configuration Constants
(define-constant platform-administrator tx-sender)
(define-constant maximum-inventory-items-per-vendor u100)
(define-constant maximum-purchase-history-per-customer u500)
(define-constant platform-fee-ceiling-basis-points u1000)
(define-constant customer-refund-period-in-blocks u100)
(define-constant review-rating-minimum-value u1)
(define-constant review-rating-maximum-value u5)
(define-constant fee-calculation-denominator u10000)

;; System Error Definitions
(define-constant ERR-PLATFORM-ADMINISTRATOR-REQUIRED (err u100))
(define-constant ERR-INVALID-ITEM-PRICING (err u101))
(define-constant ERR-INVALID-PURCHASE-QUANTITY (err u102))
(define-constant ERR-MARKETPLACE-ITEM-NOT-EXISTS (err u103))
(define-constant ERR-PURCHASE-ORDER-NOT-EXISTS (err u104))
(define-constant ERR-INSUFFICIENT-CUSTOMER-BALANCE (err u105))
(define-constant ERR-INSUFFICIENT-INVENTORY-STOCK (err u106))
(define-constant ERR-PURCHASE-ORDER-ALREADY-COMPLETED (err u107))
(define-constant ERR-PURCHASE-ORDER-ALREADY-TERMINATED (err u108))
(define-constant ERR-ACCESS-PERMISSION-DENIED (err u109))
(define-constant ERR-INVALID-PURCHASE-ORDER-STATE (err u110))
(define-constant ERR-MARKETPLACE-ITEM-DUPLICATE-EXISTS (err u111))
(define-constant ERR-INVALID-DELIVERY-ADDRESS-FORMAT (err u112))
(define-constant ERR-CUSTOMER-REFUND-PROCESSING-FAILED (err u113))
(define-constant ERR-INVALID-CUSTOMER-REVIEW-RATING (err u114))
(define-constant ERR-MARKETPLACE-PLATFORM-SUSPENDED (err u115))
(define-constant ERR-INVALID-PLATFORM-FEE-PERCENTAGE (err u116))
(define-constant ERR-MAXIMUM-COLLECTION-SIZE-EXCEEDED (err u117))
(define-constant ERR-NO-PLATFORM-FEES-AVAILABLE-FOR-WITHDRAWAL (err u118))
(define-constant ERR-INVALID-FUNCTION-PARAMETERS (err u119))
(define-constant ERR-MARKETPLACE-ITEM-CURRENTLY-INACTIVE (err u120))
(define-constant ERR-CUSTOMER-REFUND-TIME-WINDOW-EXPIRED (err u121))

;; Platform State Management Variables
(define-data-var next-marketplace-item-identifier uint u1)
(define-data-var next-purchase-order-identifier uint u1)
(define-data-var current-platform-fee-basis-points uint u250)
(define-data-var total-collected-platform-fees uint u0)
(define-data-var is-marketplace-platform-suspended bool false)

;; Core Marketplace Data Structures
(define-map marketplace-inventory-catalog
    uint
    {
        item-display-name: (string-ascii 50),
        item-detailed-description: (string-ascii 200),
        item-price-per-unit: uint,
        current-available-stock: uint,
        vendor-wallet-address: principal,
        item-availability-status: bool,
        cumulative-units-sold: uint,
        item-listing-timestamp: uint
    }
)

(define-map purchase-order-registry
    uint
    {
        purchased-marketplace-item-id: uint,
        customer-wallet-address: principal,
        purchase-quantity-requested: uint,
        total-purchase-amount: uint,
        current-order-status: (string-ascii 20),
        order-creation-timestamp: uint,
        order-completion-timestamp: (optional uint),
        customer-shipping-address: (string-ascii 100),
        platform-service-fee-amount: uint
    }
)

;; Customer and Vendor Relationship Tracking
(define-map customer-purchase-transaction-history principal (list 500 uint))
(define-map vendor-marketplace-item-collection principal (list 100 uint))
(define-map marketplace-item-customer-feedback-registry
    {marketplace-item-reviewed: uint, customer-reviewer-address: principal}
    {
        assigned-customer-rating: uint,
        written-customer-feedback: (string-ascii 200),
        feedback-submission-timestamp: uint
    }
)

;; Public Read-Only Information Access Functions
(define-read-only (retrieve-marketplace-item-information (item-identifier uint))
    (map-get? marketplace-inventory-catalog item-identifier)
)

(define-read-only (retrieve-purchase-order-information (order-identifier uint))
    (map-get? purchase-order-registry order-identifier)
)

(define-read-only (retrieve-customer-transaction-history (customer-address principal))
    (default-to (list) (map-get? customer-purchase-transaction-history customer-address))
)

(define-read-only (retrieve-vendor-item-listings (vendor-address principal))
    (default-to (list) (map-get? vendor-marketplace-item-collection vendor-address))
)

(define-read-only (retrieve-current-platform-service-fee-rate)
    (var-get current-platform-fee-basis-points)
)

(define-read-only (retrieve-total-platform-collected-fees)
    (var-get total-collected-platform-fees)
)

(define-read-only (check-marketplace-platform-suspension-status)
    (var-get is-marketplace-platform-suspended)
)

(define-read-only (retrieve-marketplace-item-customer-review (item-identifier uint) (customer-reviewer-address principal))
    (map-get? marketplace-item-customer-feedback-registry {marketplace-item-reviewed: item-identifier, customer-reviewer-address: customer-reviewer-address})
)

(define-read-only (retrieve-next-available-item-identifier)
    (var-get next-marketplace-item-identifier)
)

(define-read-only (retrieve-next-available-order-identifier)
    (var-get next-purchase-order-identifier)
)

;; Access Control and Authorization Verification Functions
(define-private (verify-platform-administrator-privileges)
    (is-eq tx-sender platform-administrator)
)

(define-private (verify-marketplace-item-vendor-ownership (item-identifier uint))
    (match (retrieve-marketplace-item-information item-identifier)
        marketplace-item-data (is-eq tx-sender (get vendor-wallet-address marketplace-item-data))
        false
    )
)

(define-private (verify-purchase-order-customer-ownership (order-identifier uint))
    (match (retrieve-purchase-order-information order-identifier)
        purchase-order-data (is-eq tx-sender (get customer-wallet-address purchase-order-data))
        false
    )
)

;; Fee Calculation and Financial Processing Functions
(define-private (calculate-platform-service-fee-amount (total-purchase-amount uint))
    (/ (* total-purchase-amount (var-get current-platform-fee-basis-points)) fee-calculation-denominator)
)

(define-private (calculate-vendor-net-payout-amount (total-purchase-amount uint))
    (- total-purchase-amount (calculate-platform-service-fee-amount total-purchase-amount))
)

;; Collection Management and Tracking Functions
(define-private (append-order-to-customer-history (customer-address principal) (order-identifier uint))
    (let ((existing-customer-order-list (retrieve-customer-transaction-history customer-address)))
        (map-set customer-purchase-transaction-history customer-address
            (unwrap! (as-max-len? (append existing-customer-order-list order-identifier) u500)
                     ERR-MAXIMUM-COLLECTION-SIZE-EXCEEDED)
        )
        (ok true)
    )
)

(define-private (append-item-to-vendor-catalog (vendor-address principal) (item-identifier uint))
    (let ((existing-vendor-item-list (retrieve-vendor-item-listings vendor-address)))
        (map-set vendor-marketplace-item-collection vendor-address
            (unwrap! (as-max-len? (append existing-vendor-item-list item-identifier) u100)
                     ERR-MAXIMUM-COLLECTION-SIZE-EXCEEDED)
        )
        (ok true)
    )
)

;; Input Data Validation Functions
(define-private (validate-item-name-contains-content (item-name (string-ascii 50)))
    (> (len item-name) u0)
)

(define-private (validate-item-description-contains-content (item-description (string-ascii 200)))
    (> (len item-description) u0)
)

(define-private (validate-shipping-address-contains-content (shipping-address (string-ascii 100)))
    (> (len shipping-address) u0)
)

(define-private (validate-customer-feedback-contains-content (customer-feedback (string-ascii 200)))
    (> (len customer-feedback) u0)
)

(define-private (validate-marketplace-item-exists-in-system (item-identifier uint))
    (and (>= item-identifier u1) (< item-identifier (var-get next-marketplace-item-identifier)))
)

(define-private (validate-customer-rating-within-acceptable-range (customer-rating uint))
    (and (>= customer-rating review-rating-minimum-value) (<= customer-rating review-rating-maximum-value))
)

;; Platform Status and Availability Validation
(define-private (ensure-marketplace-platform-operational-status)
    (begin
        (asserts! (not (var-get is-marketplace-platform-suspended)) ERR-MARKETPLACE-PLATFORM-SUSPENDED)
        (ok true)
    )
)

;; Marketplace Item Management and Vendor Operations
(define-public (register-new-marketplace-item
    (item-display-name (string-ascii 50))
    (item-detailed-description (string-ascii 200))
    (item-price-per-unit uint)
    (initial-available-stock uint))
    (let
        (
            (assigned-item-identifier (var-get next-marketplace-item-identifier))
        )
        (try! (ensure-marketplace-platform-operational-status))
        (asserts! (> item-price-per-unit u0) ERR-INVALID-ITEM-PRICING)
        (asserts! (> initial-available-stock u0) ERR-INVALID-PURCHASE-QUANTITY)
        (asserts! (validate-item-name-contains-content item-display-name) ERR-INVALID-FUNCTION-PARAMETERS)
        (asserts! (validate-item-description-contains-content item-detailed-description) ERR-INVALID-FUNCTION-PARAMETERS)

        (map-set marketplace-inventory-catalog assigned-item-identifier {
            item-display-name: item-display-name,
            item-detailed-description: item-detailed-description,
            item-price-per-unit: item-price-per-unit,
            current-available-stock: initial-available-stock,
            vendor-wallet-address: tx-sender,
            item-availability-status: true,
            cumulative-units-sold: u0,
            item-listing-timestamp: stacks-block-height
        })

        (try! (append-item-to-vendor-catalog tx-sender assigned-item-identifier))
        (var-set next-marketplace-item-identifier (+ assigned-item-identifier u1))
        (ok assigned-item-identifier)
    )
)

(define-public (modify-marketplace-item-inventory-levels (item-identifier uint) (updated-stock-quantity uint))
    (let
        (
            (current-marketplace-item (unwrap! (retrieve-marketplace-item-information item-identifier) ERR-MARKETPLACE-ITEM-NOT-EXISTS))
        )
        (asserts! (verify-marketplace-item-vendor-ownership item-identifier) ERR-ACCESS-PERMISSION-DENIED)
        (try! (ensure-marketplace-platform-operational-status))

        (map-set marketplace-inventory-catalog item-identifier
            (merge current-marketplace-item {current-available-stock: updated-stock-quantity})
        )
        (ok true)
    )
)

(define-public (adjust-marketplace-item-unit-pricing (item-identifier uint) (updated-price-per-unit uint))
    (let
        (
            (current-marketplace-item (unwrap! (retrieve-marketplace-item-information item-identifier) ERR-MARKETPLACE-ITEM-NOT-EXISTS))
        )
        (asserts! (verify-marketplace-item-vendor-ownership item-identifier) ERR-ACCESS-PERMISSION-DENIED)
        (asserts! (> updated-price-per-unit u0) ERR-INVALID-ITEM-PRICING)
        (try! (ensure-marketplace-platform-operational-status))

        (map-set marketplace-inventory-catalog item-identifier
            (merge current-marketplace-item {item-price-per-unit: updated-price-per-unit})
        )
        (ok true)
    )
)

(define-public (suspend-marketplace-item-availability (item-identifier uint))
    (let
        (
            (current-marketplace-item (unwrap! (retrieve-marketplace-item-information item-identifier) ERR-MARKETPLACE-ITEM-NOT-EXISTS))
        )
        (asserts! (verify-marketplace-item-vendor-ownership item-identifier) ERR-ACCESS-PERMISSION-DENIED)

        (map-set marketplace-inventory-catalog item-identifier
            (merge current-marketplace-item {item-availability-status: false})
        )
        (ok true)
    )
)

(define-public (restore-marketplace-item-availability (item-identifier uint))
    (let
        (
            (current-marketplace-item (unwrap! (retrieve-marketplace-item-information item-identifier) ERR-MARKETPLACE-ITEM-NOT-EXISTS))
        )
        (asserts! (verify-marketplace-item-vendor-ownership item-identifier) ERR-ACCESS-PERMISSION-DENIED)

        (map-set marketplace-inventory-catalog item-identifier
            (merge current-marketplace-item {item-availability-status: true})
        )
        (ok true)
    )
)

;; Customer Purchase Order Processing and Management
(define-public (initiate-customer-purchase-order
    (target-marketplace-item-id uint)
    (requested-purchase-quantity uint)
    (customer-shipping-address (string-ascii 100)))
    (let
        (
            (selected-marketplace-item (unwrap! (retrieve-marketplace-item-information target-marketplace-item-id) ERR-MARKETPLACE-ITEM-NOT-EXISTS))
            (calculated-total-purchase-amount (* (get item-price-per-unit selected-marketplace-item) requested-purchase-quantity))
            (calculated-platform-service-fee (calculate-platform-service-fee-amount calculated-total-purchase-amount))
            (calculated-vendor-payout (calculate-vendor-net-payout-amount calculated-total-purchase-amount))
            (assigned-order-identifier (var-get next-purchase-order-identifier))
        )
        (try! (ensure-marketplace-platform-operational-status))
        (asserts! (get item-availability-status selected-marketplace-item) ERR-MARKETPLACE-ITEM-CURRENTLY-INACTIVE)
        (asserts! (> requested-purchase-quantity u0) ERR-INVALID-PURCHASE-QUANTITY)
        (asserts! (<= requested-purchase-quantity (get current-available-stock selected-marketplace-item)) ERR-INSUFFICIENT-INVENTORY-STOCK)
        (asserts! (>= (stx-get-balance tx-sender) calculated-total-purchase-amount) ERR-INSUFFICIENT-CUSTOMER-BALANCE)
        (asserts! (validate-marketplace-item-exists-in-system target-marketplace-item-id) ERR-INVALID-FUNCTION-PARAMETERS)
        (asserts! (validate-shipping-address-contains-content customer-shipping-address) ERR-INVALID-FUNCTION-PARAMETERS)

        (try! (stx-transfer? calculated-total-purchase-amount tx-sender (as-contract tx-sender)))

        (map-set purchase-order-registry assigned-order-identifier {
            purchased-marketplace-item-id: target-marketplace-item-id,
            customer-wallet-address: tx-sender,
            purchase-quantity-requested: requested-purchase-quantity,
            total-purchase-amount: calculated-total-purchase-amount,
            current-order-status: "pending",
            order-creation-timestamp: stacks-block-height,
            order-completion-timestamp: none,
            customer-shipping-address: customer-shipping-address,
            platform-service-fee-amount: calculated-platform-service-fee
        })

        (map-set marketplace-inventory-catalog target-marketplace-item-id
            (merge selected-marketplace-item {
                current-available-stock: (- (get current-available-stock selected-marketplace-item) requested-purchase-quantity),
                cumulative-units-sold: (+ (get cumulative-units-sold selected-marketplace-item) requested-purchase-quantity)
            })
        )

        (try! (append-order-to-customer-history tx-sender assigned-order-identifier))
        (var-set next-purchase-order-identifier (+ assigned-order-identifier u1))
        (var-set total-collected-platform-fees (+ (var-get total-collected-platform-fees) calculated-platform-service-fee))
        (ok assigned-order-identifier)
    )
)

(define-public (complete-customer-purchase-order (order-identifier uint))
    (let
        (
            (selected-purchase-order (unwrap! (retrieve-purchase-order-information order-identifier) ERR-PURCHASE-ORDER-NOT-EXISTS))
            (associated-marketplace-item (unwrap! (retrieve-marketplace-item-information (get purchased-marketplace-item-id selected-purchase-order)) ERR-MARKETPLACE-ITEM-NOT-EXISTS))
            (calculated-vendor-payout (calculate-vendor-net-payout-amount (get total-purchase-amount selected-purchase-order)))
        )
        (asserts! (is-eq tx-sender (get vendor-wallet-address associated-marketplace-item)) ERR-ACCESS-PERMISSION-DENIED)
        (asserts! (is-eq (get current-order-status selected-purchase-order) "pending") ERR-INVALID-PURCHASE-ORDER-STATE)

        (try! (as-contract (stx-transfer? calculated-vendor-payout tx-sender (get vendor-wallet-address associated-marketplace-item))))

        (map-set purchase-order-registry order-identifier
            (merge selected-purchase-order {
                current-order-status: "fulfilled",
                order-completion-timestamp: (some stacks-block-height)
            })
        )
        (ok true)
    )
)

(define-public (terminate-customer-purchase-order (order-identifier uint))
    (let
        (
            (selected-purchase-order (unwrap! (retrieve-purchase-order-information order-identifier) ERR-PURCHASE-ORDER-NOT-EXISTS))
            (associated-marketplace-item (unwrap! (retrieve-marketplace-item-information (get purchased-marketplace-item-id selected-purchase-order)) ERR-MARKETPLACE-ITEM-NOT-EXISTS))
        )
        (asserts! (verify-purchase-order-customer-ownership order-identifier) ERR-ACCESS-PERMISSION-DENIED)
        (asserts! (is-eq (get current-order-status selected-purchase-order) "pending") ERR-INVALID-PURCHASE-ORDER-STATE)

        (try! (as-contract (stx-transfer? (get total-purchase-amount selected-purchase-order) tx-sender (get customer-wallet-address selected-purchase-order))))

        (map-set marketplace-inventory-catalog (get purchased-marketplace-item-id selected-purchase-order)
            (merge associated-marketplace-item {
                current-available-stock: (+ (get current-available-stock associated-marketplace-item) (get purchase-quantity-requested selected-purchase-order)),
                cumulative-units-sold: (- (get cumulative-units-sold associated-marketplace-item) (get purchase-quantity-requested selected-purchase-order))
            })
        )

        (map-set purchase-order-registry order-identifier
            (merge selected-purchase-order {current-order-status: "cancelled"})
        )

        (var-set total-collected-platform-fees (- (var-get total-collected-platform-fees) (get platform-service-fee-amount selected-purchase-order)))
        (ok true)
    )
)

(define-public (process-customer-purchase-refund (order-identifier uint))
    (let
        (
            (selected-purchase-order (unwrap! (retrieve-purchase-order-information order-identifier) ERR-PURCHASE-ORDER-NOT-EXISTS))
            (associated-marketplace-item (unwrap! (retrieve-marketplace-item-information (get purchased-marketplace-item-id selected-purchase-order)) ERR-MARKETPLACE-ITEM-NOT-EXISTS))
            (order-completion-time (unwrap! (get order-completion-timestamp selected-purchase-order) ERR-INVALID-PURCHASE-ORDER-STATE))
        )
        (asserts! (verify-purchase-order-customer-ownership order-identifier) ERR-ACCESS-PERMISSION-DENIED)
        (asserts! (is-eq (get current-order-status selected-purchase-order) "fulfilled") ERR-INVALID-PURCHASE-ORDER-STATE)
        (asserts! (< (- stacks-block-height order-completion-time) customer-refund-period-in-blocks) ERR-CUSTOMER-REFUND-TIME-WINDOW-EXPIRED)

        (try! (as-contract (stx-transfer? (get total-purchase-amount selected-purchase-order) tx-sender (get customer-wallet-address selected-purchase-order))))

        (map-set purchase-order-registry order-identifier
            (merge selected-purchase-order {current-order-status: "refunded"})
        )
        (ok true)
    )
)

;; Customer Feedback and Review System Management
(define-public (submit-marketplace-item-customer-review
    (marketplace-item-id uint)
    (assigned-customer-rating uint)
    (written-customer-feedback (string-ascii 200)))
    (let
        (
            (target-marketplace-item (unwrap! (retrieve-marketplace-item-information marketplace-item-id) ERR-MARKETPLACE-ITEM-NOT-EXISTS))
        )
        (asserts! (validate-customer-rating-within-acceptable-range assigned-customer-rating) ERR-INVALID-CUSTOMER-REVIEW-RATING)
        (asserts! (validate-marketplace-item-exists-in-system marketplace-item-id) ERR-INVALID-FUNCTION-PARAMETERS)
        (asserts! (validate-customer-feedback-contains-content written-customer-feedback) ERR-INVALID-FUNCTION-PARAMETERS)

        (map-set marketplace-item-customer-feedback-registry
            {marketplace-item-reviewed: marketplace-item-id, customer-reviewer-address: tx-sender}
            {
                assigned-customer-rating: assigned-customer-rating,
                written-customer-feedback: written-customer-feedback,
                feedback-submission-timestamp: stacks-block-height
            }
        )
        (ok true)
    )
)

;; Platform Administration and Configuration Management
(define-public (configure-platform-service-fee-rate (updated-fee-basis-points uint))
    (begin
        (asserts! (verify-platform-administrator-privileges) ERR-PLATFORM-ADMINISTRATOR-REQUIRED)
        (asserts! (<= updated-fee-basis-points platform-fee-ceiling-basis-points) ERR-INVALID-PLATFORM-FEE-PERCENTAGE)
        (var-set current-platform-fee-basis-points updated-fee-basis-points)
        (ok true)
    )
)

(define-public (suspend-marketplace-platform-operations)
    (begin
        (asserts! (verify-platform-administrator-privileges) ERR-PLATFORM-ADMINISTRATOR-REQUIRED)
        (var-set is-marketplace-platform-suspended true)
        (ok true)
    )
)

(define-public (resume-marketplace-platform-operations)
    (begin
        (asserts! (verify-platform-administrator-privileges) ERR-PLATFORM-ADMINISTRATOR-REQUIRED)
        (var-set is-marketplace-platform-suspended false)
        (ok true)
    )
)

(define-public (withdraw-collected-platform-service-fees)
    (let
        (
            (available-platform-fees (var-get total-collected-platform-fees))
        )
        (asserts! (verify-platform-administrator-privileges) ERR-PLATFORM-ADMINISTRATOR-REQUIRED)
        (asserts! (> available-platform-fees u0) ERR-NO-PLATFORM-FEES-AVAILABLE-FOR-WITHDRAWAL)

        (try! (as-contract (stx-transfer? available-platform-fees tx-sender platform-administrator)))
        (var-set total-collected-platform-fees u0)
        (ok available-platform-fees)
    )
)

;; Emergency Administrative Intervention Functions
(define-public (emergency-terminate-purchase-order (order-identifier uint))
    (let
        (
            (selected-purchase-order (unwrap! (retrieve-purchase-order-information order-identifier) ERR-PURCHASE-ORDER-NOT-EXISTS))
            (associated-marketplace-item (unwrap! (retrieve-marketplace-item-information (get purchased-marketplace-item-id selected-purchase-order)) ERR-MARKETPLACE-ITEM-NOT-EXISTS))
        )
        (asserts! (verify-platform-administrator-privileges) ERR-PLATFORM-ADMINISTRATOR-REQUIRED)
        (asserts! (is-eq (get current-order-status selected-purchase-order) "pending") ERR-INVALID-PURCHASE-ORDER-STATE)

        (try! (as-contract (stx-transfer? (get total-purchase-amount selected-purchase-order) tx-sender (get customer-wallet-address selected-purchase-order))))

        (map-set marketplace-inventory-catalog (get purchased-marketplace-item-id selected-purchase-order)
            (merge associated-marketplace-item {
                current-available-stock: (+ (get current-available-stock associated-marketplace-item) (get purchase-quantity-requested selected-purchase-order)),
                cumulative-units-sold: (- (get cumulative-units-sold associated-marketplace-item) (get purchase-quantity-requested selected-purchase-order))
            })
        )

        (map-set purchase-order-registry order-identifier
            (merge selected-purchase-order {current-order-status: "cancelled"})
        )

        (var-set total-collected-platform-fees (- (var-get total-collected-platform-fees) (get platform-service-fee-amount selected-purchase-order)))
        (ok true)
    )
)