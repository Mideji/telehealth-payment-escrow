# Telehealth Payment Escrow System

## Overview
This PR introduces two comprehensive smart contracts for secure telehealth payment management, implementing escrow mechanisms and automatic provider settlements on the Stacks blockchain.

## Changes

### New Contracts

#### consult-escrow.clar (403 lines)
Secure escrow system for locking consultation payments featuring:
- Escrow creation with patient deposits and provider assignments
- Multi-status workflow (pending, completed, cancelled, disputed, released)
- Consultation completion tracking with timestamps
- Payment release mechanisms with authorization checks
- Cancellation support with automatic refunds
- Dispute raising and resolution system
- Comprehensive refund history tracking

**Key Functions:**
- `create-escrow` - Create new escrow for consultation payments
- `complete-consultation` - Mark consultation as completed
- `release-payment` - Release escrowed funds to provider
- `cancel-escrow` - Cancel escrow and process refund
- `raise-dispute` - Raise dispute on escrow
- `resolve-dispute` - Resolve disputes (authorized resolvers only)

#### provider-settlement.clar (450 lines)
Automatic settlement processing and provider account management featuring:
- Provider registration with profiles (name, specialty, license)
- Automated settlement processing from completed escrows
- Provider balance management (available and pending balances)
- Withdrawal functionality for providers
- Monthly revenue tracking and analytics
- Settlement and withdrawal history
- Provider status management

**Key Functions:**
- `register-provider` - Register healthcare provider
- `process-settlement` - Process payment settlement to provider
- `withdraw-funds` - Provider withdraws available balance
- `add-pending-balance` - Add funds to pending balance
- `clear-pending-balance` - Move pending to available balance
- `update-provider-status` - Update provider account status

## Technical Details

### Data Structures
- Escrow records with patient/provider mapping
- Provider profiles with licensing information
- Settlement and withdrawal records
- Balance tracking (available/pending)
- Monthly revenue statistics
- Refund history tracking

### Security Features
- Role-based authorization (contract owner, dispute resolvers, settlement processors)
- Escrow status validation for all state transitions
- Balance validation before withdrawals
- Input validation on all public functions
- Immutable audit trails for all transactions

### Error Handling
- Comprehensive error codes (300-308 for escrow, 400-407 for settlement)
- Clear error messages for authorization failures
- Status validation errors
- Amount validation errors

### Workflow
1. Patient creates escrow with consultation fee
2. Consultation takes place
3. Provider/patient marks as completed
4. Patient releases payment
5. Settlement automatically processes to provider account
6. Provider withdraws funds when ready

## Testing
Both contracts pass `clarinet check` with proper syntax validation. Ready for comprehensive unit testing.

## Contract Statistics
- **consult-escrow**: 403 lines, 9 public functions, 11 maps
- **provider-settlement**: 450 lines, 9 public functions, 10 maps
- **Total**: 853 lines of production Clarity code

## Benefits
- Trustless payment system protecting both parties
- Automated settlement eliminates manual processing
- Transparent transaction history
- Dispute resolution mechanisms
- Provider earnings tracking
- Regulatory compliance through immutable records
