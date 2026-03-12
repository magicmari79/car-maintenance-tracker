## Overview

The Car Maintenance Tracker smart contract provides an immutable ledger for vehicle maintenance records. Vehicle owners can register their cars, record service events, track mileage progression, and maintain verifiable repair histories that enhance resale value through transparency.

## Core Features

### Vehicle Registration
- Register vehicles with unique VIN identifiers
- Link vehicles to owner wallet addresses
- Record initial mileage and registration timestamps
- Track vehicle metadata including make, model, and year

### Maintenance Recording
- Log individual maintenance events with detailed information
- Associate service records with specific vehicles
- Record service dates, mileage at service, service types, and costs
- Maintain chronological service history for each vehicle

### Mileage Verification
- Enforce increasing mileage validation to prevent odometer fraud
- Track complete mileage history across all service events
- Calculate total service expenditure per vehicle
- Provide verifiable mileage progression for potential buyers

### Ownership Transfer
- Transfer vehicle ownership to new wallet addresses
- Maintain complete maintenance history through ownership changes
- Enable pre-sale verification of maintenance records
- Support transparent resale process with historical data

## Technical Architecture

### Data Structures

**Vehicles Map**
- Stores vehicle registration data indexed by VIN
- Tracks current owner, make, model, year, initial mileage
- Records registration timestamp and active status

**Maintenance Records Map**
- Indexed by unique record IDs
- Contains VIN, service date, mileage, service type, description, cost
- Links to performing technician/service center

**Vehicle Maintenance History**
- Maps VINs to lists of maintenance record IDs
- Provides ordered access to complete service history

### Security Model

- Only vehicle owners can add maintenance records
- Mileage validation prevents fraudulent entries
- Immutable historical records ensure data integrity
- Ownership transfer requires current owner authorization

## Usage Scenarios

### For Vehicle Owners
1. Register vehicle with initial details
2. Record each maintenance event as it occurs
3. Build verifiable service history
4. Transfer ownership with complete records

### For Potential Buyers
1. Query vehicle registration status
2. Retrieve complete maintenance history
3. Verify mileage progression authenticity
4. Calculate total historical maintenance investment

### For Service Centers
1. Record performed maintenance on behalf of owners
2. Add detailed service descriptions and costs
3. Contribute to vehicle's permanent service record

## Benefits

- **Transparency**: Complete, immutable service histories
- **Trust**: Cryptographically verifiable maintenance records
- **Value**: Enhanced resale value through documented care
- **Prevention**: Mileage verification prevents odometer fraud
- **Portability**: Records persist across ownership changes

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Setup
```bash
clarinet check
clarinet test
```

### Contract Deployment
Deploy to Stacks blockchain testnet or mainnet following standard Clarinet deployment procedures.

## License

MIT License - Open source for transparent vehicle history tracking.
