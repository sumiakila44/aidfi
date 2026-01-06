
## Overview

AidFi is a peer-to-peer emergency assistance platform built on the Stacks blockchain using Clarity smart contracts. The system enables individuals to create personal aid wallets, request emergency financial help from their network, and contribute to others in times of need. Unlike traditional crowdfunding platforms, AidFi operates with transparency, immutability, and zero intermediaries.

## Core Functionality

### Aid Wallet Management
- Create personal aid wallets with configurable parameters
- Set maximum aid limits and request frequencies
- Track wallet balance and aid history
- Freeze or unfreeze wallets based on activity

### Emergency Aid Requests
- Submit emergency aid requests with verification details
- Set funding goals and time windows
- Track request status and fulfillment progress
- Automatic completion when goals are met

### Peer Contributions
- Contribute directly to specific aid requests
- Transparent tracking of all contributions
- Immutable record of who helped whom
- Automated fund distribution

### Verification & Reputation
- Track user reliability scores based on fulfillment
- Monitor request patterns to prevent abuse
- Community-driven validation through contribution patterns
- Historical transparency for all participants

## Smart Contract Features

- **Wallet Registration**: Initialize personalized aid wallets with custom thresholds
- **Request Creation**: Submit emergency aid requests with detailed parameters
- **Contribution Processing**: Send micro-donations directly to requests
- **Status Management**: Track request lifecycle from active to fulfilled
- **Balance Tracking**: Monitor wallet and request balances in real-time
- **Historical Records**: Maintain complete transaction and request history
- **Access Control**: Ensure only wallet owners can make requests
- **Safety Checks**: Prevent duplicate requests and ensure sufficient balances

## Use Cases

1. **Medical Emergencies**: Quick access to funds for unexpected healthcare costs
2. **Natural Disasters**: Rapid peer-to-peer assistance for affected individuals
3. **Personal Crises**: Bridge gaps during unemployment or unexpected expenses
4. **Educational Support**: Help with sudden educational fees or materials
5. **Community Mutual Aid**: Build resilient local support networks

## Technical Architecture

The AidFi smart contract implements a fully on-chain solution with:
- Persistent storage using Clarity maps for wallets, requests, and contributions
- Atomic transactions ensuring consistency
- Event-driven architecture for transparency
- STX token integration for native blockchain value transfer
- Comprehensive error handling and validation

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity and Stacks blockchain

### Installation

```bash
cd aidfi
clarinet check
```

### Testing

```bash
clarinet test
```

## Security Considerations

- All funds are held in the smart contract until request completion
- Only wallet owners can create requests for their wallets
- Contribution amounts must be positive and within bounds
- Request amounts cannot exceed wallet maximum limits
- Time-based controls prevent rapid successive requests

## Future Enhancements

- Multi-signature approval for large requests
- Reputation-weighted contribution matching
- Integration with decentralized identity systems
- Mobile wallet support
- Geographic-based aid networks

## License

MIT License

## Contributing

Contributions are welcome. Please ensure all changes pass `clarinet check` before submitting.
