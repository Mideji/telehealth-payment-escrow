# Telehealth Payment Escrow

A secure smart-escrow payment system for telehealth consultations built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Telehealth Payment Escrow system provides a trustless payment solution for virtual healthcare consultations. By utilizing blockchain-based escrow mechanisms, patients and healthcare providers can engage in telehealth services with confidence, knowing that payments are secured and automatically released upon consultation completion.

## Features

### Consult Escrow
- Secure payment locking until consultation is completed
- Patient protection through escrow mechanism
- Automated release conditions
- Dispute resolution support
- Refund capabilities for cancelled consultations

### Provider Settlement
- Automatic fund transfers to healthcare providers
- Transparent settlement tracking
- Flexible withdrawal system
- Multi-provider support
- Revenue tracking and analytics

## Smart Contracts

### 1. consult-escrow.clar
Locks payments until consultation is completed. This contract handles:
- Escrow creation with patient deposits
- Consultation status tracking
- Payment release upon completion
- Refund processing for cancellations
- Dispute management

### 2. provider-settlement.clar
Automatically transfers funds to healthcare providers. This contract manages:
- Provider registration and profiles
- Automatic settlement processing
- Withdrawal mechanisms
- Revenue tracking per provider
- Settlement history

## Benefits

- **Trust**: Escrow mechanism protects both patients and providers
- **Automation**: Smart contracts eliminate manual payment processing
- **Transparency**: All transactions are recorded on the blockchain
- **Security**: Cryptographic guarantees for all payments
- **Efficiency**: Instant settlement upon consultation completion
- **Compliance**: Immutable records for regulatory requirements

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet

## Getting Started

### Prerequisites
- Clarinet installed ([Installation Guide](https://docs.hiro.so/clarinet/installation))
- Node.js (for running tests)

### Installation

1. Clone the repository:
```bash
git clone https://github.com/giftiejah/telehealth-payment-escrow.git
cd telehealth-payment-escrow
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
clarinet test
```

## Usage

### Creating an Escrow
Patients create escrow for consultations by:
- Specifying provider address
- Setting consultation fee
- Providing consultation details
- Depositing funds into escrow

### Completing Consultation
After consultation completion:
- Provider marks consultation as completed
- Escrow automatically releases payment
- Funds are transferred to provider settlement contract
- Patient receives confirmation

### Provider Withdrawal
Healthcare providers can:
- View their available balance
- Withdraw funds at any time
- Track settlement history
- View revenue analytics

## Contract Architecture

The system uses two independent contracts:
- **consult-escrow**: Manages patient deposits and escrow logic
- **provider-settlement**: Handles provider payments and withdrawals

Both contracts operate independently without cross-contract calls, ensuring simplicity and security.

## Security Considerations

- Escrow funds are locked until proper authorization
- Only patients can create escrows for their consultations
- Providers can only withdraw their earned funds
- Dispute resolution mechanisms protect both parties
- All transactions are immutable and auditable

## Use Cases

- Virtual doctor consultations
- Mental health therapy sessions
- Specialist consultations
- Follow-up appointments
- Second opinion services
- Remote patient monitoring consultations

## Future Enhancements

- Integration with telehealth platforms
- Insurance claim processing
- Subscription-based consultation packages
- Multi-party consultations
- Reputation system for providers
- Automated scheduling integration

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is open source and available under the MIT License.

## Support

For questions or support, please open an issue on GitHub.

## Acknowledgments

Built with Clarinet and the Stacks blockchain platform.
