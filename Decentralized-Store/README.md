# Decentralized Commerce Hub

A fully-featured decentralized marketplace smart contract built on the Stacks blockchain, enabling direct peer-to-peer commerce with automated escrow payments, comprehensive inventory tracking, built-in dispute resolution, customer review system, and transparent fee distribution mechanism for platform sustainability.

## Overview

This smart contract implements a complete marketplace ecosystem where vendors can list items, customers can purchase them through an escrow system, and the platform maintains transparency while collecting minimal fees for sustainability.

## Key Features

### Core Marketplace Functions
- **Vendor Item Management**: Register, modify, and manage marketplace listings
- **Automated Escrow System**: Secure payment handling with automatic fund release
- **Inventory Tracking**: Real-time stock management and sales analytics
- **Customer Purchase Orders**: Complete order lifecycle management
- **Review System**: Customer feedback and rating mechanism
- **Platform Administration**: Configurable fees and emergency controls

### Security Features
- **Access Control**: Role-based permissions for vendors, customers, and administrators
- **Fund Safety**: Escrow-based payments with refund capabilities
- **Platform Controls**: Emergency intervention and platform suspension capabilities
- **Input Validation**: Comprehensive parameter checking and error handling

## Contract Constants

### Platform Configuration
- **Maximum Items Per Vendor**: 100 items
- **Maximum Purchase History Per Customer**: 500 orders
- **Platform Fee Ceiling**: 10% (1000 basis points)
- **Customer Refund Period**: 100 blocks
- **Review Rating Range**: 1-5 stars

### Default Settings
- **Initial Platform Fee**: 2.5% (250 basis points)
- **Platform Administrator**: Contract deployer

## Data Structures

### Marketplace Item
```
{
    item-display-name: string (50 chars max)
    item-detailed-description: string (200 chars max)
    item-price-per-unit: uint (in microSTX)
    current-available-stock: uint
    vendor-wallet-address: principal
    item-availability-status: bool
    cumulative-units-sold: uint
    item-listing-timestamp: uint
}
```

### Purchase Order
```
{
    purchased-marketplace-item-id: uint
    customer-wallet-address: principal
    purchase-quantity-requested: uint
    total-purchase-amount: uint (in microSTX)
    current-order-status: string ("pending", "fulfilled", "cancelled", "refunded")
    order-creation-timestamp: uint
    order-completion-timestamp: optional uint
    customer-shipping-address: string (100 chars max)
    platform-service-fee-amount: uint
}
```

### Customer Review
```
{
    assigned-customer-rating: uint (1-5)
    written-customer-feedback: string (200 chars max)
    feedback-submission-timestamp: uint
}
```

## Public Functions

### Vendor Operations

#### `register-new-marketplace-item`
Register a new item for sale in the marketplace.
- **Parameters**: 
  - `item-display-name`: Item name (max 50 characters)
  - `item-detailed-description`: Item description (max 200 characters)
  - `item-price-per-unit`: Price per unit in microSTX
  - `initial-available-stock`: Initial inventory quantity
- **Returns**: Item identifier (uint)
- **Access**: Any user can become a vendor

#### `modify-marketplace-item-inventory-levels`
Update the available stock for an existing item.
- **Parameters**: 
  - `item-identifier`: Target item ID
  - `updated-stock-quantity`: New stock quantity
- **Access**: Item owner only

#### `adjust-marketplace-item-unit-pricing`
Modify the price of an existing item.
- **Parameters**: 
  - `item-identifier`: Target item ID
  - `updated-price-per-unit`: New price in microSTX
- **Access**: Item owner only

#### `suspend-marketplace-item-availability` / `restore-marketplace-item-availability`
Toggle item availability status.
- **Parameters**: `item-identifier`: Target item ID
- **Access**: Item owner only

### Customer Operations

#### `initiate-customer-purchase-order`
Create a new purchase order with escrow payment.
- **Parameters**: 
  - `target-marketplace-item-id`: Item to purchase
  - `requested-purchase-quantity`: Quantity to buy
  - `customer-shipping-address`: Delivery address (max 100 characters)
- **Returns**: Order identifier (uint)
- **Payment**: Automatically deducted from customer balance

#### `terminate-customer-purchase-order`
Cancel a pending order and receive full refund.
- **Parameters**: `order-identifier`: Order ID to cancel
- **Access**: Order owner only
- **Status**: Order must be "pending"

#### `process-customer-purchase-refund`
Request refund for a completed order within the refund window.
- **Parameters**: `order-identifier`: Completed order ID
- **Access**: Order owner only
- **Time Limit**: Within 100 blocks of completion

#### `submit-marketplace-item-customer-review`
Submit a review and rating for a purchased item.
- **Parameters**: 
  - `marketplace-item-id`: Item to review
  - `assigned-customer-rating`: Rating (1-5)
  - `written-customer-feedback`: Review text (max 200 characters)

### Vendor Fulfillment

#### `complete-customer-purchase-order`
Mark an order as fulfilled and release payment to vendor.
- **Parameters**: `order-identifier`: Order ID to fulfill
- **Access**: Item vendor only
- **Effect**: Transfers net payment (minus platform fee) to vendor

### Platform Administration

#### `configure-platform-service-fee-rate`
Adjust the platform service fee percentage.
- **Parameters**: `updated-fee-basis-points`: New fee rate (max 1000 = 10%)
- **Access**: Platform administrator only

#### `withdraw-collected-platform-service-fees`
Withdraw accumulated platform fees.
- **Returns**: Amount withdrawn
- **Access**: Platform administrator only

#### `suspend-marketplace-platform-operations` / `resume-marketplace-platform-operations`
Emergency platform controls.
- **Access**: Platform administrator only

#### `emergency-terminate-purchase-order`
Administrative order cancellation with full customer refund.
- **Parameters**: `order-identifier`: Order to terminate
- **Access**: Platform administrator only

## Read-Only Functions

### Information Retrieval
- `retrieve-marketplace-item-information(item-identifier)`
- `retrieve-purchase-order-information(order-identifier)`
- `retrieve-customer-transaction-history(customer-address)`
- `retrieve-vendor-item-listings(vendor-address)`
- `retrieve-marketplace-item-customer-review(item-identifier, customer-address)`

### Platform Status
- `retrieve-current-platform-service-fee-rate()`
- `retrieve-total-platform-collected-fees()`
- `check-marketplace-platform-suspension-status()`
- `retrieve-next-available-item-identifier()`
- `retrieve-next-available-order-identifier()`

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 100 | ERR-PLATFORM-ADMINISTRATOR-REQUIRED | Admin privileges required |
| 101 | ERR-INVALID-ITEM-PRICING | Item price must be greater than 0 |
| 102 | ERR-INVALID-PURCHASE-QUANTITY | Quantity must be greater than 0 |
| 103 | ERR-MARKETPLACE-ITEM-NOT-EXISTS | Item not found |
| 104 | ERR-PURCHASE-ORDER-NOT-EXISTS | Order not found |
| 105 | ERR-INSUFFICIENT-CUSTOMER-BALANCE | Insufficient STX balance |
| 106 | ERR-INSUFFICIENT-INVENTORY-STOCK | Not enough items in stock |
| 107 | ERR-PURCHASE-ORDER-ALREADY-COMPLETED | Order already fulfilled |
| 108 | ERR-PURCHASE-ORDER-ALREADY-TERMINATED | Order already cancelled |
| 109 | ERR-ACCESS-PERMISSION-DENIED | Unauthorized access |
| 110 | ERR-INVALID-PURCHASE-ORDER-STATE | Invalid order status |
| 111 | ERR-MARKETPLACE-ITEM-DUPLICATE-EXISTS | Item already exists |
| 112 | ERR-INVALID-DELIVERY-ADDRESS-FORMAT | Invalid shipping address |
| 113 | ERR-CUSTOMER-REFUND-PROCESSING-FAILED | Refund processing error |
| 114 | ERR-INVALID-CUSTOMER-REVIEW-RATING | Rating must be 1-5 |
| 115 | ERR-MARKETPLACE-PLATFORM-SUSPENDED | Platform is suspended |
| 116 | ERR-INVALID-PLATFORM-FEE-PERCENTAGE | Fee exceeds maximum |
| 117 | ERR-MAXIMUM-COLLECTION-SIZE-EXCEEDED | Collection size limit reached |
| 118 | ERR-NO-PLATFORM-FEES-AVAILABLE-FOR-WITHDRAWAL | No fees to withdraw |
| 119 | ERR-INVALID-FUNCTION-PARAMETERS | Invalid input parameters |
| 120 | ERR-MARKETPLACE-ITEM-CURRENTLY-INACTIVE | Item is not available |
| 121 | ERR-CUSTOMER-REFUND-TIME-WINDOW-EXPIRED | Refund period expired |

## Usage Examples

### Vendor Workflow

1. **List an Item**:
   ```clarity
   (contract-call? .marketplace register-new-marketplace-item 
     "Vintage T-Shirt" 
     "High-quality vintage cotton t-shirt in excellent condition"
     u50000000  ;; 50 STX in microSTX
     u10)       ;; 10 items in stock
   ```

2. **Update Inventory**:
   ```clarity
   (contract-call? .marketplace modify-marketplace-item-inventory-levels u1 u15)
   ```

3. **Fulfill Order**:
   ```clarity
   (contract-call? .marketplace complete-customer-purchase-order u1)
   ```

### Customer Workflow

1. **Place Order**:
   ```clarity
   (contract-call? .marketplace initiate-customer-purchase-order 
     u1 
     u2 
     "123 Main St, City, State 12345")
   ```

2. **Leave Review**:
   ```clarity
   (contract-call? .marketplace submit-marketplace-item-customer-review 
     u1 
     u5 
     "Great product, fast shipping, highly recommended!")
   ```

## Deployment Requirements

- Stacks blockchain network access
- Sufficient STX for contract deployment
- Contract deployer becomes platform administrator

## Security Considerations

- All payments are held in escrow until order fulfillment
- Platform fees are collected automatically and held separately
- Emergency controls allow administrator intervention when necessary
- Input validation prevents malicious data entry
- Access controls ensure only authorized parties can perform sensitive operations