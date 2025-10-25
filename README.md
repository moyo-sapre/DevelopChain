# DevelopChain

A Clarity smart contract for managing land use coordination and development permitting on the Stacks blockchain. DevelopChain provides a decentralized framework for land parcel registration, ownership management, and permit application workflows with role-based access control.

## Overview

DevelopChain enables transparent and efficient land use coordination through blockchain technology. The contract manages land parcels with zoning classifications, permit applications with multi-status workflows, and role-based authorization for administrators and inspectors.

## Features

### Land Parcel Management
- Register land parcels with location, area, and zoning information
- Transfer ownership between principals
- Track parcel ownership history on-chain
- Support for multiple parcels per owner (up to 100)
- Immutable registration timestamps

### Zoning System
- Five zoning classifications:
  - Residential (Zone 1)
  - Commercial (Zone 2)
  - Industrial (Zone 3)
  - Agricultural (Zone 4)
  - Mixed-Use (Zone 5)
- Administrative control over zoning updates
- Validation of zoning types on parcel registration

### Permit Management
- Apply for development permits tied to specific parcels
- Comprehensive permit lifecycle with five status states:
  - Pending (Status 1)
  - Under Review (Status 2)
  - Approved (Status 3)
  - Rejected (Status 4)
  - Revoked (Status 5)
- Permit expiry mechanism based on block height
- Track up to 50 permits per parcel
- Complete audit trail with timestamps and reviewer information

### Role-Based Access Control
- Contract Owner: Full system control
- Administrators: Manage inspectors and update zoning
- Inspectors: Review and approve/reject permits
- Parcel Owners: Apply for permits on their parcels

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Epoch**: Latest
- **Maximum Parcels per Owner**: 100
- **Maximum Permits per Parcel**: 50

### Data Structures

#### Parcel
```clarity
{
    owner: principal,
    location: (string-ascii 256),
    area-sqm: uint,
    zoning: uint,
    registered-at: uint
}
```

#### Permit
```clarity
{
    parcel-id: uint,
    applicant: principal,
    permit-type: (string-ascii 64),
    description: (string-ascii 512),
    status: uint,
    applied-at: uint,
    reviewed-by: (optional principal),
    reviewed-at: (optional uint),
    expiry-block: (optional uint)
}
```

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing utilities)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/DevelopChain.git
cd DevelopChain
```

2. Navigate to the contract directory:
```bash
cd DevelopChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register a Land Parcel

```clarity
;; Register a residential parcel at "123 Main Street" with 500 square meters
(contract-call? .DevelopChain register-parcel
    "123 Main Street, City, State"
    u500
    u1)  ;; u1 = ZONE-RESIDENTIAL

;; Returns: (ok u1)  ;; Parcel ID
```

### Transfer Parcel Ownership

```clarity
;; Transfer parcel ID 1 to a new owner
(contract-call? .DevelopChain transfer-parcel
    u1
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Returns: (ok true)
```

### Apply for a Development Permit

```clarity
;; Apply for a building permit on parcel ID 1
(contract-call? .DevelopChain apply-for-permit
    u1
    "Building Permit"
    "Construction of 2-story residential building with 4 units")

;; Returns: (ok u1)  ;; Permit ID
```

### Review a Permit (As Administrator/Inspector)

```clarity
;; Approve permit ID 1 with 52560 blocks expiry (~1 year)
(contract-call? .DevelopChain review-permit
    u1
    u3  ;; STATUS-APPROVED
    (some u52560))

;; Returns: (ok true)
```

### Query Parcel Information

```clarity
;; Get details for parcel ID 1
(contract-call? .DevelopChain get-parcel u1)

;; Returns parcel data or none
```

### Query Owner's Parcels

```clarity
;; Get all parcels owned by an address
(contract-call? .DevelopChain get-parcels-by-owner
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Returns: (some (list u1 u2 u5))
```

## Contract Functions Documentation

### Administrative Functions

#### `add-administrator`
Adds a new administrator to the system.
- **Access**: Contract owner only
- **Parameters**: `admin` (principal)
- **Returns**: `(ok true)` or error
- **Error**: ERR-NOT-AUTHORIZED (u100)

#### `remove-administrator`
Removes an administrator from the system.
- **Access**: Contract owner only
- **Parameters**: `admin` (principal)
- **Returns**: `(ok true)` or error
- **Error**: ERR-NOT-AUTHORIZED (u100)

#### `add-inspector`
Adds a new inspector to the system.
- **Access**: Contract owner or administrator
- **Parameters**: `inspector` (principal)
- **Returns**: `(ok true)` or error
- **Error**: ERR-NOT-AUTHORIZED (u100)

#### `remove-inspector`
Removes an inspector from the system.
- **Access**: Contract owner or administrator
- **Parameters**: `inspector` (principal)
- **Returns**: `(ok true)` or error
- **Error**: ERR-NOT-AUTHORIZED (u100)

### Parcel Management Functions

#### `register-parcel`
Registers a new land parcel.
- **Access**: Any principal
- **Parameters**:
  - `location` (string-ascii 256)
  - `area-sqm` (uint)
  - `zoning` (uint)
- **Returns**: `(ok parcel-id)` or error
- **Errors**: ERR-INVALID-ZONE (u107)

#### `transfer-parcel`
Transfers parcel ownership to a new owner.
- **Access**: Current parcel owner only
- **Parameters**:
  - `parcel-id` (uint)
  - `new-owner` (principal)
- **Returns**: `(ok true)` or error
- **Errors**: ERR-PARCEL-NOT-FOUND (u101), ERR-NOT-PARCEL-OWNER (u105)

#### `update-parcel-zoning`
Updates the zoning classification of a parcel.
- **Access**: Contract owner or administrator
- **Parameters**:
  - `parcel-id` (uint)
  - `new-zoning` (uint)
- **Returns**: `(ok true)` or error
- **Errors**: ERR-NOT-AUTHORIZED (u100), ERR-PARCEL-NOT-FOUND (u101), ERR-INVALID-ZONE (u107)

### Permit Management Functions

#### `apply-for-permit`
Submits a permit application for a parcel.
- **Access**: Parcel owner only
- **Parameters**:
  - `parcel-id` (uint)
  - `permit-type` (string-ascii 64)
  - `description` (string-ascii 512)
- **Returns**: `(ok permit-id)` or error
- **Errors**: ERR-PARCEL-NOT-FOUND (u101), ERR-NOT-PARCEL-OWNER (u105)

#### `review-permit`
Reviews and updates the status of a permit application.
- **Access**: Contract owner, administrator, or inspector
- **Parameters**:
  - `permit-id` (uint)
  - `new-status` (uint)
  - `expiry-blocks` (optional uint)
- **Returns**: `(ok true)` or error
- **Errors**: ERR-NOT-AUTHORIZED (u100), ERR-PERMIT-NOT-FOUND (u103), ERR-INVALID-STATUS (u104)

#### `revoke-permit`
Revokes an existing permit.
- **Access**: Contract owner, administrator, or inspector
- **Parameters**: `permit-id` (uint)
- **Returns**: `(ok true)` or error
- **Errors**: ERR-NOT-AUTHORIZED (u100), ERR-PERMIT-NOT-FOUND (u103)

### Read-Only Functions

#### `get-parcel`
Retrieves parcel details by ID.
- **Parameters**: `parcel-id` (uint)
- **Returns**: `(some parcel-data)` or `none`

#### `get-parcels-by-owner`
Retrieves all parcel IDs owned by a principal.
- **Parameters**: `owner` (principal)
- **Returns**: `(some (list parcel-ids))` or `none`

#### `get-permit`
Retrieves permit details by ID.
- **Parameters**: `permit-id` (uint)
- **Returns**: `(some permit-data)` or `none`

#### `get-parcel-permits`
Retrieves all permit IDs for a parcel.
- **Parameters**: `parcel-id` (uint)
- **Returns**: `(some (list permit-ids))` or `none`

#### `is-admin`
Checks if an address has administrator privileges.
- **Parameters**: `address` (principal)
- **Returns**: `true` or `false`

#### `is-inspector-role`
Checks if an address has inspector privileges.
- **Parameters**: `address` (principal)
- **Returns**: `true` or `false`

#### `get-parcel-nonce`
Returns the current parcel ID counter.
- **Returns**: `uint`

#### `get-permit-nonce`
Returns the current permit ID counter.
- **Returns**: `uint`

## Deployment Guide

### Devnet Deployment

1. Start a local devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` configuration

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify the contract deployment on a Stacks explorer

### Post-Deployment Steps

1. **Add Administrators**: Call `add-administrator` with trusted principal addresses
2. **Add Inspectors**: Call `add-inspector` to designate permit reviewers
3. **Document Contract Address**: Record the deployed contract address for frontend integration
4. **Test Core Workflows**: Verify parcel registration and permit application flows

## Security Notes

### Access Control
- Contract owner is set at deployment and cannot be changed
- Only the contract owner can add or remove administrators
- Administrators and contract owner can manage inspectors
- Parcel owners must be the transaction sender to transfer ownership or apply for permits
- Only authorized reviewers (owner, administrators, inspectors) can review or revoke permits

### Data Validation
- Zoning types are validated against defined constants (1-5)
- Permit status values are validated against defined constants (1-5)
- All parcel and permit lookups validate existence before operations
- String fields have maximum length constraints to prevent bloat

### Limitations
- Maximum 100 parcels per owner due to list size constraints
- Maximum 50 permits per parcel due to list size constraints
- Parcel ownership transfer does not update owner-parcels index (consider tracking carefully)
- No built-in mechanism to prevent duplicate parcel registrations at the same location
- Permit expiry is passive and requires off-chain checking

### Best Practices
- Verify parcel ownership before initiating transfers
- Always check permit status and expiry before relying on permit validity
- Implement additional off-chain validation for location uniqueness
- Use descriptive permit types and descriptions for audit trail clarity
- Monitor permit expirations and renewal workflows
- Maintain off-chain backups of parcel and permit metadata

### Recommendations
- Conduct a professional smart contract audit before mainnet deployment
- Implement comprehensive integration tests for all workflows
- Create monitoring tools for permit expiration tracking
- Consider implementing events/logging for better off-chain indexing
- Document administrative procedures for role management
- Establish governance processes for zoning updates

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-PARCEL-NOT-FOUND | Specified parcel ID does not exist |
| u102 | ERR-PARCEL-ALREADY-EXISTS | Reserved for future use |
| u103 | ERR-PERMIT-NOT-FOUND | Specified permit ID does not exist |
| u104 | ERR-INVALID-STATUS | Invalid permit status value |
| u105 | ERR-NOT-PARCEL-OWNER | Caller is not the parcel owner |
| u106 | ERR-PERMIT-ALREADY-EXISTS | Reserved for future use |
| u107 | ERR-INVALID-ZONE | Invalid zoning type value |

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

This project is licensed under the MIT License. See LICENSE file for details.

## Support

For questions, issues, or feature requests, please open an issue on the GitHub repository.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for land use coordination and development permitting.
