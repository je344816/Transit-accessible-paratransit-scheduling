# Transit-Accessible Paratransit Scheduling

A blockchain-based disability transportation platform that coordinates door-to-door accessible service for riders unable to use fixed-route public transit.

## Overview

This smart contract system provides a decentralized solution for managing paratransit services, ensuring ADA compliance, and optimizing accessible transportation for individuals with disabilities. The platform enables ride scheduling, eligibility verification, route optimization, and service coordination while maintaining transparency and accountability through blockchain technology.

## Core Features

### Ride Scheduling & Management
- Request and schedule accessible door-to-door transportation
- Support for multiple service types (wheelchair accessible, ambulatory, medical transport)
- Real-time ride status tracking and updates
- Automated pickup time coordination

### Eligibility Verification
- ADA compliance verification system
- Digital eligibility certification management
- Medical documentation tracking
- Periodic recertification workflows

### Route Optimization
- Intelligent route planning for multiple passengers
- Time window management for pickup and drop-off
- Vehicle capacity and accessibility matching
- Service area boundary enforcement

### Service Provider Coordination
- Vehicle registration and certification tracking
- Driver qualification verification
- Service availability management
- Performance metrics and compliance monitoring

## Smart Contracts

### paratransit-scheduler
The core contract handles:
- Ride request submission and approval
- Eligibility status verification
- Vehicle assignment and routing
- Service provider management
- ADA compliance enforcement
- Ride history and audit trails

## Technical Architecture

### Data Structures
- **Riders**: Eligibility status, accessibility needs, service history
- **Rides**: Request details, route information, status tracking
- **Vehicles**: Accessibility features, capacity, certification status
- **Service Providers**: Registration, qualifications, availability

### Key Functions
- `request-ride`: Submit accessible transportation request
- `verify-eligibility`: Check and update rider eligibility status
- `assign-vehicle`: Match accessible vehicle to ride request
- `update-ride-status`: Track ride progress through completion
- `register-provider`: Onboard new service providers
- `optimize-route`: Calculate efficient multi-passenger routes

## ADA Compliance

The system ensures compliance with the Americans with Disabilities Act by:
- Mandating wheelchair-accessible vehicle availability
- Enforcing service area coverage requirements
- Maintaining response time standards
- Tracking accommodation requests and fulfillment
- Providing equal access to transportation services

## Benefits

### For Riders
- Reliable, accessible transportation service
- Transparent eligibility and scheduling process
- Real-time ride tracking and updates
- Documented service history

### For Service Providers
- Streamlined coordination and dispatch
- Automated compliance tracking
- Efficient route optimization
- Performance documentation

### For Transit Agencies
- Enhanced service accountability
- Data-driven resource allocation
- Regulatory compliance verification
- Improved operational efficiency

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks blockchain wallet
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone https://github.com/je344816/Transit-accessible-paratransit-scheduling.git

# Navigate to project directory
cd Transit-accessible-paratransit-scheduling

# Install dependencies
npm install

# Run contract checks
clarinet check
```

### Development

```bash
# Run tests
clarinet test

# Open Clarinet console
clarinet console

# Deploy to testnet
clarinet deploy --testnet
```

## Usage Examples

### Request a Ride
```clarity
(contract-call? .paratransit-scheduler request-ride
  pickup-location
  dropoff-location
  pickup-time
  accessibility-requirements)
```

### Verify Eligibility
```clarity
(contract-call? .paratransit-scheduler verify-eligibility
  rider-id
  medical-documentation)
```

### Register Service Provider
```clarity
(contract-call? .paratransit-scheduler register-provider
  provider-name
  vehicle-list
  service-area)
```

## Security Considerations

- Eligibility verification requires proper authorization
- Ride cancellation and modification restrictions
- Service provider certification validation
- Privacy protection for medical information
- Access control for administrative functions

## Roadmap

- [ ] Multi-language support for accessibility
- [ ] Integration with real-time GPS tracking
- [ ] Automated billing and payment processing
- [ ] Mobile application interface
- [ ] Predictive demand modeling
- [ ] Inter-agency coordination features

## Contributing

Contributions are welcome! Please read our contributing guidelines and submit pull requests for any enhancements.

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or feature requests, please open an issue on GitHub or contact the development team.

## Acknowledgments

This project supports accessible transportation for individuals with disabilities and aims to improve the efficiency and reliability of paratransit services through blockchain technology.
