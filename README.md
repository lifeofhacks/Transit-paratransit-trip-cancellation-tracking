# Transit Paratransit Trip Cancellation Tracking

## Overview

An accessible transportation platform designed to monitor cancellation patterns, implement policies, and optimize service efficiency for paratransit operations. This smart contract system tracks trip cancellations, monitors late cancellations, implements penalty policies, and helps improve service reliability.

## Purpose

The Transit Paratransit Trip Cancellation Tracking system provides:

- **Cancellation Pattern Tracking**: Monitor and analyze rider cancellation behaviors
- **Late Cancellation Monitoring**: Track cancellations made within restricted timeframes
- **Penalty Policy Implementation**: Enforce policies to reduce no-shows and late cancellations
- **Service Optimization**: Use data to improve scheduling and resource allocation
- **Reliability Improvement**: Enhance overall service quality and efficiency

## Features

### Trip Management
- Register scheduled trips with passenger and pickup details
- Cancel trips with timestamp and reason tracking
- Monitor cancellation timing relative to scheduled pickup

### Policy Enforcement
- Track late cancellation violations (e.g., cancellations within 2 hours of pickup)
- Implement escalating penalty system
- Issue warnings and temporary service suspensions
- Maintain violation history for each rider

### Analytics & Reporting
- Calculate cancellation rates by rider
- Identify patterns and frequent violators
- Support data-driven policy decisions
- Generate compliance reports

### Administrative Controls
- Authorize transit operators and administrators
- Reset violation counts when appropriate
- Update penalty thresholds
- Manage rider eligibility status

## Smart Contract Architecture

### Core Contract: `trip-cancellation-tracker`

**Key Data Structures:**
- Trip records with scheduling and status information
- Rider cancellation history and violation counts
- Penalty status and suspension tracking
- Authorized operator registry

**Main Functions:**
- `register-trip`: Schedule new paratransit trips
- `cancel-trip`: Process trip cancellations with policy checks
- `record-late-cancellation`: Document policy violations
- `apply-penalty`: Enforce penalty policies
- `check-eligibility`: Verify rider service eligibility
- `get-rider-statistics`: Retrieve cancellation metrics

## Use Cases

### For Transit Operators
- Reduce service disruption from late cancellations
- Optimize vehicle and driver scheduling
- Improve resource utilization
- Enforce fair use policies

### For Riders
- Clear visibility into cancellation policies
- Track personal cancellation history
- Understand penalty implications
- Plan trips responsibly

### For Administrators
- Monitor system-wide cancellation trends
- Adjust policies based on data
- Identify areas for service improvement
- Ensure equitable policy enforcement

## Technical Stack

- **Language**: Clarity (Stacks blockchain)
- **Framework**: Clarinet
- **Testing**: Vitest with Clarinet SDK
- **Deployment**: Stacks blockchain mainnet/testnet

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm for testing
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/lifeofhacks/Transit-paratransit-trip-cancellation-tracking.git

# Navigate to project directory
cd Transit-paratransit-trip-cancellation-tracking

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local development environment
clarinet integrate
```

### Deployment

```bash
# Deploy to testnet
clarinet deployments apply -p deployments/testnet.yaml

# Deploy to mainnet
clarinet deployments apply -p deployments/mainnet.yaml
```

## Contract Interface

### Public Functions

#### `register-trip`
```clarity
(register-trip (trip-id uint) (rider principal) (pickup-time uint) (route (string-ascii 50)))
```
Schedule a new paratransit trip.

#### `cancel-trip`
```clarity
(cancel-trip (trip-id uint) (reason (string-ascii 100)))
```
Cancel a scheduled trip with reason.

#### `check-eligibility`
```clarity
(check-eligibility (rider principal))
```
Check if a rider is eligible for service based on violation history.

### Read-Only Functions

#### `get-trip-details`
```clarity
(get-trip-details (trip-id uint))
```
Retrieve complete trip information.

#### `get-rider-statistics`
```clarity
(get-rider-statistics (rider principal))
```
Get cancellation statistics for a specific rider.

## Configuration

### Policy Parameters
- **Late cancellation window**: 2 hours before scheduled pickup
- **Warning threshold**: 3 late cancellations
- **Suspension threshold**: 5 late cancellations
- **Suspension duration**: 30 days

These parameters can be adjusted by contract administrators.

## Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or feature requests, please open an issue on GitHub.

## Acknowledgments

Built for accessible transportation providers committed to efficient, reliable paratransit service.
