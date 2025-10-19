# Green Multiplier

A Clarity smart contract for the Stacks blockchain that applies multipliers to carbon credits based on project impact and verification standards. This contract enables transparent tracking and valuation of carbon credit projects with configurable multipliers based on standardized verification methodologies.

## Overview

The Green Multiplier contract manages carbon credit projects by assigning multipliers to base carbon credits according to verification standards. This allows for differentiated valuation of carbon credits based on the quality, impact, and verification methodology of the underlying projects.

## Features

- **Verification Standard Management**: Define and manage multiple verification standards with associated multipliers
- **Project Registration**: Register carbon credit projects with base credit amounts and verification standards
- **Dynamic Multipliers**: Support for both standard-based and custom project-specific multipliers
- **Effective Credit Calculation**: Automatic calculation of effective credits by applying multipliers to base credits
- **Access Control**: Role-based permissions for contract owner and project owners
- **Project Lifecycle Management**: Activate and deactivate projects as needed
- **Ownership Tracking**: Transparent tracking of project ownership and authorization

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Multiplier Range**: 0.50x to 3.00x (50-300 basis points)
- **Multiplier Format**: Basis points (100 = 1.00x, 150 = 1.50x, 300 = 3.00x)

### Data Structures

The contract uses three primary data maps:

1. **verification-standards**: Stores verification standard definitions with names, multipliers, and active status
2. **carbon-projects**: Stores project details including owner, credits, verification standard, and custom multipliers
3. **project-owners**: Maps project ownership for efficient authorization checks

### Error Codes

- `u100`: ERR-NOT-AUTHORIZED - Caller lacks required permissions
- `u101`: ERR-PROJECT-NOT-FOUND - Project ID does not exist
- `u102`: ERR-PROJECT-ALREADY-EXISTS - Project ID already registered
- `u103`: ERR-INVALID-MULTIPLIER - Multiplier outside allowed range
- `u104`: ERR-INVALID-CREDITS - Invalid credit amount (must be > 0)
- `u105`: ERR-VERIFICATION-NOT-FOUND - Verification standard does not exist

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed on your system
- Node.js and npm (for testing and deployment scripts)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd green-multiplier
```

2. Navigate to the contract directory:
```bash
cd green-multiplier_contract
```

3. Verify the installation:
```bash
clarinet --version
```

4. Run contract checks:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### 1. Creating Verification Standards

Only the contract owner can create verification standards:

```clarity
;; Create a Gold Standard verification with 1.50x multiplier
(contract-call? .green-multiplier create-verification-standard u1 "Gold Standard" u150)

;; Create a Verra VCS verification with 1.20x multiplier
(contract-call? .green-multiplier create-verification-standard u2 "Verra VCS" u120)

;; Create a Plan Vivo verification with 1.80x multiplier
(contract-call? .green-multiplier create-verification-standard u3 "Plan Vivo" u180)
```

### 2. Registering a Carbon Credit Project

Any principal can register a new project:

```clarity
;; Register a reforestation project with 10,000 base credits using Gold Standard
(contract-call? .green-multiplier register-project
    "Amazon Reforestation Initiative"
    u10000
    u1)
;; Returns: (ok u1) - project ID 1
```

### 3. Querying Effective Credits

Calculate the effective credits for a project:

```clarity
;; Get effective credits for project ID 1
(contract-call? .green-multiplier get-effective-credits u1)
;; Returns: (ok { base-credits: u10000, multiplier: u150, effective-credits: u15000 })
```

### 4. Updating Project Credits

Project owners can update their base credit amounts:

```clarity
;; Update project credits to 12,000
(contract-call? .green-multiplier update-project-credits u1 u12000)
```

### 5. Setting Custom Multipliers

Contract owner can set custom multipliers for specific projects:

```clarity
;; Set a custom 2.50x multiplier for high-impact project
(contract-call? .green-multiplier set-custom-multiplier u1 u250)
```

### 6. Managing Project Status

Project owners can activate/deactivate their projects:

```clarity
;; Deactivate a project
(contract-call? .green-multiplier deactivate-project u1)

;; Reactivate a project
(contract-call? .green-multiplier reactivate-project u1)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions (Contract Owner Only)

**create-verification-standard**
```clarity
(define-public (create-verification-standard
    (standard-id uint)
    (name (string-ascii 50))
    (multiplier uint)))
```
Creates a new verification standard with an associated multiplier.
- Parameters:
  - `standard-id`: Unique identifier for the standard
  - `name`: Name of the verification standard (max 50 characters)
  - `multiplier`: Multiplier in basis points (50-300)
- Returns: `(ok true)` on success
- Authorization: Contract owner only

**update-verification-multiplier**
```clarity
(define-public (update-verification-multiplier
    (standard-id uint)
    (new-multiplier uint)))
```
Updates the multiplier for an existing verification standard.
- Parameters:
  - `standard-id`: ID of the standard to update
  - `new-multiplier`: New multiplier value in basis points (50-300)
- Returns: `(ok true)` on success
- Authorization: Contract owner only

**set-custom-multiplier**
```clarity
(define-public (set-custom-multiplier
    (project-id uint)
    (multiplier uint)))
```
Sets a custom multiplier for a specific project, overriding the standard multiplier.
- Parameters:
  - `project-id`: ID of the project
  - `multiplier`: Custom multiplier in basis points (50-300)
- Returns: `(ok true)` on success
- Authorization: Contract owner only

**remove-custom-multiplier**
```clarity
(define-public (remove-custom-multiplier
    (project-id uint)))
```
Removes the custom multiplier from a project, reverting to the standard multiplier.
- Parameters:
  - `project-id`: ID of the project
- Returns: `(ok true)` on success
- Authorization: Contract owner only

#### Project Management Functions

**register-project**
```clarity
(define-public (register-project
    (name (string-ascii 100))
    (base-credits uint)
    (verification-standard uint)))
```
Registers a new carbon credit project.
- Parameters:
  - `name`: Project name (max 100 characters)
  - `base-credits`: Initial base credit amount (must be > 0)
  - `verification-standard`: ID of the verification standard to use
- Returns: `(ok project-id)` with the new project ID
- Authorization: Any principal

**update-project-credits**
```clarity
(define-public (update-project-credits
    (project-id uint)
    (new-credits uint)))
```
Updates the base credit amount for a project.
- Parameters:
  - `project-id`: ID of the project to update
  - `new-credits`: New base credit amount (must be > 0)
- Returns: `(ok true)` on success
- Authorization: Project owner only

**deactivate-project**
```clarity
(define-public (deactivate-project
    (project-id uint)))
```
Deactivates a project.
- Parameters:
  - `project-id`: ID of the project to deactivate
- Returns: `(ok true)` on success
- Authorization: Project owner only

**reactivate-project**
```clarity
(define-public (reactivate-project
    (project-id uint)))
```
Reactivates a previously deactivated project.
- Parameters:
  - `project-id`: ID of the project to reactivate
- Returns: `(ok true)` on success
- Authorization: Project owner only

### Read-Only Functions

**get-verification-standard**
```clarity
(define-read-only (get-verification-standard
    (standard-id uint)))
```
Retrieves details of a verification standard.
- Parameters:
  - `standard-id`: ID of the standard
- Returns: `(ok { name: string, multiplier: uint, active: bool })`

**get-project**
```clarity
(define-read-only (get-project
    (project-id uint)))
```
Retrieves complete details of a project.
- Parameters:
  - `project-id`: ID of the project
- Returns: `(ok { name: string, owner: principal, base-credits: uint, verification-standard: uint, custom-multiplier: (optional uint), active: bool })`

**get-effective-credits**
```clarity
(define-read-only (get-effective-credits
    (project-id uint)))
```
Calculates and returns the effective credits for a project.
- Parameters:
  - `project-id`: ID of the project
- Returns: `(ok { base-credits: uint, multiplier: uint, effective-credits: uint })`

**get-project-count**
```clarity
(define-read-only (get-project-count))
```
Returns the total number of registered projects.
- Returns: `(ok uint)` - total project count

**is-project-owner**
```clarity
(define-read-only (is-project-owner
    (owner principal)
    (project-id uint)))
```
Checks if a principal owns a specific project.
- Parameters:
  - `owner`: Principal address to check
  - `project-id`: ID of the project
- Returns: `bool` - true if owner, false otherwise

## Deployment Guide

### Local Development (Devnet)

1. Start a local Clarinet console:
```bash
clarinet console
```

2. Deploy the contract and initialize verification standards:
```clarity
(contract-call? .green-multiplier create-verification-standard u1 "Gold Standard" u150)
(contract-call? .green-multiplier create-verification-standard u2 "Verra VCS" u120)
(contract-call? .green-multiplier create-verification-standard u3 "Plan Vivo" u180)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/testnet.devnet-plan.yaml
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production configuration

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the generated deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/mainnet.devnet-plan.yaml
```

5. Initialize verification standards immediately after deployment

## Security Notes

### Access Control

- **Contract Owner**: The contract owner (deployer) has exclusive rights to:
  - Create and update verification standards
  - Set and remove custom multipliers for any project
  - The contract owner is set at deployment and cannot be changed

- **Project Owners**: Each project owner can:
  - Update their own project's base credits
  - Activate and deactivate their own projects
  - Cannot modify verification standards or other projects

### Data Validation

- All multipliers are constrained between 50 and 300 basis points (0.50x to 3.00x)
- Base credits must be greater than zero
- Verification standards must exist before projects can reference them
- Projects are automatically assigned sequential IDs to prevent conflicts

### Best Practices

1. **Verification Standard Setup**: Initialize all verification standards immediately after contract deployment
2. **Multiplier Range**: The 0.50x-3.00x range prevents extreme valuations while allowing meaningful differentiation
3. **Custom Multipliers**: Use custom multipliers sparingly for exceptional projects only
4. **Project Deactivation**: Deactivate rather than delete projects to maintain historical records
5. **Regular Audits**: Periodically review active projects and multiplier assignments
6. **Authorization Checks**: Always verify the caller's authorization before state-modifying operations

### Known Limitations

- Contract owner address is immutable once deployed
- Project IDs are sequential and cannot be reused
- Multipliers are applied uniformly to all credits in a project
- No built-in mechanism for transferring project ownership
- Historical multiplier changes are not tracked

## License

This project is provided as-is for carbon credit management on the Stacks blockchain.

## Support

For issues, questions, or contributions, please refer to the project repository or contact the contract maintainers.
