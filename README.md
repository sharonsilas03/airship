
AirShip is a decentralized air freight registry system built on the Stacks blockchain using Clarity smart contracts. It provides a transparent and immutable ledger for certifying and tracking cargo movements by air, ensuring accountability and traceability throughout the logistics chain.

## Features

- **Cargo Registration**: Register air freight shipments with detailed manifest information
- **Flight Assignment**: Associate cargo with specific flights and routes
- **Status Tracking**: Monitor cargo through various stages (registered, loaded, in-transit, delivered, cancelled)
- **Certificate Issuance**: Generate verifiable certificates for cargo movements
- **Authority Management**: Maintain a registry of authorized freight operators and certifiers
- **Audit Trail**: Immutable history of all cargo movements and status changes
- **Verification System**: Verify authenticity of cargo certificates and registrations

## Use Cases

- International air freight logistics
- Customs and border control verification
- Supply chain transparency for high-value goods
- Compliance documentation for regulated cargo (pharmaceuticals, perishables)
- Insurance claim verification
- Multi-party logistics coordination

## Smart Contract Structure

The AirShip contract manages:
- Cargo registrations with unique identifiers
- Flight information and routing data
- Certificate generation and verification
- Authority and permission management
- Status updates and event logging

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
npm install
```

### Check Contract Syntax

```bash
clarinet check
```

### Run Tests

```bash
npm test
```

## Contract Functions

### Public Functions

- `register-cargo`: Register a new cargo shipment
- `assign-flight`: Assign cargo to a flight
- `update-cargo-status`: Update the status of cargo
- `issue-certificate`: Issue a movement certificate
- `add-authority`: Add an authorized operator
- `remove-authority`: Remove an authorized operator
- `verify-certificate`: Verify a cargo certificate

### Read-Only Functions

- `get-cargo-info`: Retrieve cargo details
- `get-certificate`: Get certificate information
- `is-authority`: Check if an address is authorized
- `get-cargo-status`: Get current status of cargo
- `get-flight-cargo`: List all cargo on a specific flight

## Data Structures

- **Cargo**: Shipment details including origin, destination, weight, and contents
- **Flight**: Flight information with route and schedule
- **Certificate**: Verifiable movement certificate with timestamps
- **Authority**: Authorized operators with permission levels

## Security Features

- Principal-based access control
- Authority verification for critical operations
- Immutable audit trail
- Certificate verification mechanism

## License

MIT

## Contact

For questions and support, please open an issue in the repository.
