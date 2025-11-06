# Peer-to-Peer Equipment Lease Platform Smart Contract

## Overview

A decentralized marketplace smart contract built on the Stacks blockchain that enables direct equipment leasing between parties. The platform features automated payment processing, NFT-based lease rights, maintenance tracking, and transparent governance for a secure, trustless equipment sharing economy.

## Core Features

### Equipment Management
- Register equipment with detailed specifications including name, description, estimated value, category, and condition
- Update equipment availability status for marketplace listing
- Track equipment maintenance schedules and service history
- Support for multiple equipment categories: construction, medical, industrial, technology, and automotive
- Condition rating system: new, excellent, good, fair

### Lease Agreements
- Create comprehensive lease agreements between equipment owners and renters
- NFT-based lease ownership tokens for transferable lease rights
- Automated lease duration tracking using blockchain height
- Security deposit and monthly payment structures
- Active lease status monitoring and management

### Payment Processing
- Automated payment distribution with platform fee deduction
- Support for multiple payment types: monthly, deposit, penalty, maintenance
- Comprehensive payment transaction ledger for financial transparency
- Configurable platform fees with maximum cap protection
- STX token-based payment processing

### Maintenance Tracking
- Record maintenance services with detailed notes and costs
- Automatic scheduling of next maintenance dates
- Service provider tracking and accountability
- Complete maintenance history for equipment lifecycle management

### Governance and Security
- Administrative controls for platform management
- Emergency pause functionality for critical situations
- Secure fund withdrawal mechanisms
- Platform fee rate management with constraints
- Administrator transfer capabilities

## Technical Specifications

### Constants

**Error Codes:**
- ERR-UNAUTHORIZED-ACCESS (100): Caller lacks required permissions
- ERR-NOT-FOUND (101): Requested entity does not exist
- ERR-ALREADY-EXISTS (102): Entity already registered
- ERR-INVALID-AMOUNT (103): Invalid payment or value amount
- ERR-INSUFFICIENT-FUNDS (104): Insufficient balance for transaction
- ERR-LEASE-EXPIRED (105): Lease term has ended
- ERR-LEASE-INACTIVE (106): Lease is not currently active
- ERR-INVALID-DURATION (107): Invalid lease duration specified
- ERR-EQUIPMENT-UNAVAILABLE (108): Equipment not available for lease
- ERR-PAYMENT-FAILED (109): Payment transaction failed
- ERR-INVALID-PRINCIPAL (110): Invalid principal address
- ERR-MAINTENANCE-REQUIRED (111): Maintenance service required
- ERR-INVALID-INPUT (112): Invalid input parameters

**Timing Constants:**
- blocks-per-month: 4,320 blocks
- blocks-per-quarter: 8,640 blocks

**Fee Constraints:**
- maximum-platform-fee: 1,000 basis points (10%)
- basis-points-divisor: 10,000

## Data Structures

### Equipment Registry
Stores comprehensive equipment information including:
- Equipment identifier (unique ID)
- Name and description
- Owner principal
- Estimated value
- Category and condition
- Availability status
- Maintenance schedule
- Registration block height

### Lease Agreements
Contains complete lease contract details:
- Lease identifier (unique ID)
- Equipment ID reference
- Owner and renter principals
- Start and expiration blocks
- Payment terms (monthly rate, security deposit)
- Active status
- Payment tracking
- Agreement creation block

### Payment Ledger
Records all payment transactions with:
- Lease and transaction identifiers
- Transaction amount
- Block height
- Payment category
- Sender principal

### Maintenance Records
Tracks maintenance history including:
- Equipment and maintenance record IDs
- Service type and cost
- Service provider
- Completion block
- Detailed notes

## Public Functions

### Equipment Operations

**register-new-equipment**
```clarity
(register-new-equipment (name (string-ascii 256)) (description (string-ascii 512)) 
                        (value uint) (category (string-ascii 64)) 
                        (condition (string-ascii 32)))
```
Registers new equipment to the marketplace. Returns unique equipment identifier.

**update-equipment-availability**
```clarity
(update-equipment-availability (equipment-id uint) (is-available bool))
```
Updates equipment availability status. Only equipment owner can modify.

### Lease Management

**initiate-lease-agreement**
```clarity
(initiate-lease-agreement (equipment-id uint) (renter principal) 
                          (lease-duration uint) (monthly-rate uint) 
                          (security-deposit uint))
```
Creates new lease agreement and mints lease NFT to renter. Returns lease identifier.

**process-lease-payment**
```clarity
(process-lease-payment (lease-id uint) (payment-category (string-ascii 32)))
```
Processes payment for active lease with automatic fee distribution. Returns payment transaction ID.

**terminate-lease-agreement**
```clarity
(terminate-lease-agreement (lease-id uint))
```
Terminates active lease, burns NFT, and releases equipment. Can be called by owner or renter.

**transfer-lease-ownership**
```clarity
(transfer-lease-ownership (lease-id uint) (new-renter principal))
```
Transfers lease ownership rights via NFT transfer. Only current lease holder can execute.

### Maintenance Operations

**record-maintenance-service**
```clarity
(record-maintenance-service (equipment-id uint) (service-type (string-ascii 64)) 
                            (service-cost uint) (service-notes (string-ascii 256)))
```
Records maintenance service and updates next maintenance schedule. Only equipment owner can log.

### Administrative Functions

**transfer-platform-administration**
```clarity
(transfer-platform-administration (new-administrator principal))
```
Transfers administrative control to new address. Administrator only.

**update-platform-fee-rate**
```clarity
(update-platform-fee-rate (new-fee-rate uint))
```
Updates platform fee rate within maximum cap. Administrator only.

**toggle-marketplace-pause-state**
```clarity
(toggle-marketplace-pause-state)
```
Toggles marketplace pause state for emergencies. Administrator only.

**emergency-fund-withdrawal**
```clarity
(emergency-fund-withdrawal (withdrawal-amount uint))
```
Emergency fund extraction when marketplace is paused. Administrator only.

## Read-Only Functions

**get-equipment-details**
```clarity
(get-equipment-details (equipment-id uint))
```
Retrieves complete equipment information from registry.

**get-lease-details**
```clarity
(get-lease-details (lease-id uint))
```
Retrieves complete lease agreement information.

**get-payment-transaction-details**
```clarity
(get-payment-transaction-details (lease-id uint) (payment-id uint))
```
Retrieves specific payment transaction details.

**get-maintenance-record-details**
```clarity
(get-maintenance-record-details (equipment-id uint) (maintenance-id uint))
```
Retrieves specific maintenance service record.

**check-payment-overdue-status**
```clarity
(check-payment-overdue-status (lease-id uint))
```
Checks if lease payment is past due date.

**check-maintenance-due-status**
```clarity
(check-maintenance-due-status (equipment-id uint))
```
Checks if equipment maintenance is due or overdue.

**get-lease-token-holder**
```clarity
(get-lease-token-holder (lease-id uint))
```
Returns current owner of lease ownership NFT.

**get-total-equipment-count**
```clarity
(get-total-equipment-count)
```
Returns total count of registered equipment.

**get-total-lease-count**
```clarity
(get-total-lease-count)
```
Returns total count of lease agreements created.

## Usage Examples

### Registering Equipment
```clarity
(contract-call? .equipment-lease register-new-equipment 
  "Industrial Excavator" 
  "Heavy-duty excavator suitable for construction projects"
  u50000000000
  "construction"
  "excellent")
```

### Creating a Lease
```clarity
(contract-call? .equipment-lease initiate-lease-agreement 
  u1                    ;; equipment-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; renter
  u129600               ;; 30 days in blocks
  u1000000              ;; monthly rate in microSTX
  u3000000)             ;; security deposit
```

### Processing Payment
```clarity
(contract-call? .equipment-lease process-lease-payment 
  u1                    ;; lease-id
  "monthly")            ;; payment category
```

### Recording Maintenance
```clarity
(contract-call? .equipment-lease record-maintenance-service 
  u1                    ;; equipment-id
  "Oil change and inspection"
  u500000               ;; service cost
  "Routine maintenance completed successfully")
```

## Security Considerations

### Access Control
- Equipment owners have exclusive control over their registered equipment
- Lease participants (owner and renter) can manage lease-specific operations
- Administrator has elevated privileges for platform management
- NFT ownership determines lease rights and transfer capabilities

### Validation
- Comprehensive input validation for all public functions
- Principal validation to ensure valid Stacks addresses
- Amount validation to prevent zero or negative values
- Status checks to ensure operations are performed on valid, active entities

### Emergency Protocols
- Marketplace pause functionality for critical situations
- Emergency fund withdrawal available only when paused
- Administrative transfer for platform continuity
- Fee cap protection against excessive charges

## Platform Economics

### Fee Structure
- Platform fees calculated in basis points (1 basis point = 0.01%)
- Default platform fee: 250 basis points (2.5%)
- Maximum platform fee: 1,000 basis points (10%)
- Fees automatically deducted during payment processing
- Owner receives payment minus platform fee

### Payment Flow
1. Renter initiates payment transaction
2. Platform fee calculated based on current rate
3. Net amount transferred to equipment owner
4. Platform fee transferred to administrator
5. Payment recorded in transaction ledger
6. Lease status and next payment date updated