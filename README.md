# Medical Equipment Sharing Network

A blockchain-based system for rural hospitals to share medical equipment, coordinate maintenance, and manage costs efficiently.

## Overview

This system enables rural hospitals to:
- Track equipment availability and make reservations
- Coordinate maintenance schedules and share costs
- Manage training certifications for equipment operators
- Deploy equipment during emergency situations
- Allocate and track costs among participating hospitals

## Smart Contracts

### 1. Equipment Registry (`equipment-registry.clar`)
- Manages equipment inventory across all participating hospitals
- Tracks equipment specifications, location, and availability status
- Handles equipment registration and updates

### 2. Reservation System (`reservation-system.clar`)
- Manages equipment reservations and scheduling
- Handles reservation conflicts and priority systems
- Tracks usage history and patterns

### 3. Maintenance Coordination (`maintenance-coordination.clar`)
- Schedules maintenance activities
- Coordinates cost sharing for maintenance
- Tracks maintenance history and compliance

### 4. Training Certification (`training-certification.clar`)
- Manages operator certifications for equipment
- Tracks training requirements and expiration dates
- Validates operator permissions for equipment usage

### 5. Cost Allocation (`cost-allocation.clar`)
- Handles billing and cost distribution
- Manages payment tracking between hospitals
- Calculates usage-based cost sharing

## Key Features

- **Decentralized Governance**: No single point of control
- **Transparent Cost Sharing**: All costs and allocations are recorded on-chain
- **Emergency Priority**: Special handling for crisis situations
- **Compliance Tracking**: Maintains audit trails for regulatory requirements
- **Multi-Hospital Network**: Supports unlimited participating hospitals

## Data Structures

### Equipment
- Equipment ID, type, model, specifications
- Current location and availability status
- Maintenance schedule and history
- Required operator certifications

### Reservations
- Reservation ID, equipment, hospital, time slots
- Priority level (normal, urgent, emergency)
- Status tracking and history

### Maintenance
- Scheduled maintenance windows
- Cost sharing agreements
- Compliance records

### Certifications
- Operator credentials and training records
- Equipment-specific certifications
- Expiration tracking

### Cost Allocation
- Usage-based billing calculations
- Payment tracking and settlements
- Shared maintenance costs

## Installation

\`\`\`bash
npm install
clarinet check
clarinet test
\`\`\`

## Testing

Run the comprehensive test suite:

\`\`\`bash
npm test
\`\`\`

## Deployment

Deploy to testnet:

\`\`\`bash
clarinet deploy --testnet
\`\`\`

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests
5. Submit a pull request

## License

MIT License - see LICENSE file for details
