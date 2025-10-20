# Educational Credential Registry Smart Contract

## Overview

The Educational Credential Registry is a blockchain-based smart contract system built on the Stacks blockchain using Clarity. It provides a decentralized platform for managing verifiable educational credentials and skill endorsements, enabling learners to build portable, immutable records of their learning achievements while maintaining full ownership and control over their educational data.

## Key Features

- **Credential Issuance**: Authorized institutions can issue verifiable educational credentials to learners
- **Learner Portfolios**: Individual learners can organize and manage all their credentials in personal portfolios
- **Skill Registry**: Standardized skill definitions ensure consistency across the platform
- **Peer Endorsements**: Support for peer-to-peer skill validation and endorsements
- **Access Control**: Robust authorization system for credential issuers
- **Privacy Controls**: Learners can control the visibility of their portfolios
- **Verification System**: Cryptographic verification of credential authenticity

## Architecture

### Data Structures

#### Educational Credentials
Stores complete credential information including:
- Credential owner and issuing institution
- Title, description, and category
- Completion date and creation timestamp
- Verification signature
- Associated skills list
- Verification status

#### Learner Credential Portfolios
Manages individual learner records containing:
- List of credential identifiers
- Public visibility settings
- Portfolio creation and update timestamps
- Total credential count

#### Verified Credential Issuers
Registry of authorized institutions with:
- Institution name
- Active status
- Authorization timestamp
- Count of credentials issued

#### Standardized Skills Registry
Maintains skill definitions with:
- Skill category and description
- Registration timestamp

#### Peer Skill Endorsements
Records peer validations including:
- Proficiency level rating
- Endorsement comments
- Endorsement timestamp

## Public Functions

### For Credential Issuers

#### register-credential-issuer
```clarity
(register-credential-issuer (institution-name (string-ascii 100)))
```
Registers a new institution as an authorized credential issuer.

**Parameters:**
- `institution-name`: Name of the institution (3-100 characters)

**Returns:** `(ok true)` on success

#### issue-educational-credential
```clarity
(issue-educational-credential 
    (recipient-learner principal)
    (credential-title (string-ascii 100))
    (credential-description (string-ascii 500))
    (completion-timestamp uint)
    (verification-signature (buff 32))
    (skill-list (list 20 (string-ascii 50)))
    (credential-category (string-ascii 50)))
```
Issues a new educational credential to a learner.

**Parameters:**
- `recipient-learner`: Principal address of the credential recipient
- `credential-title`: Title of the credential (3-100 characters)
- `credential-description`: Detailed description (10-500 characters)
- `completion-timestamp`: Block height when credential was completed
- `verification-signature`: 32-byte cryptographic signature
- `skill-list`: List of associated skills (max 20)
- `credential-category`: Category classification

**Returns:** `(ok credential-id)` with the new credential ID

### For Learners

#### initialize-learner-portfolio
```clarity
(initialize-learner-portfolio (should-be-public bool))
```
Creates a new portfolio for the learner.

**Parameters:**
- `should-be-public`: Whether the portfolio should be publicly visible

**Returns:** `(ok true)` on success

#### modify-portfolio-visibility
```clarity
(modify-portfolio-visibility (should-be-public bool))
```
Updates the visibility settings of an existing portfolio.

**Parameters:**
- `should-be-public`: New visibility setting

**Returns:** `(ok true)` on success

### For Skill Management

#### add-skill-to-registry
```clarity
(add-skill-to-registry 
    (skill-identifier (string-ascii 50))
    (skill-category (string-ascii 30))
    (skill-description (string-ascii 200)))
```
Adds a new skill to the standardized registry.

**Parameters:**
- `skill-identifier`: Unique skill identifier (2-50 characters)
- `skill-category`: Skill category (2-30 characters)
- `skill-description`: Detailed description (5-200 characters)

**Returns:** `(ok true)` on success

#### create-skill-endorsement
```clarity
(create-skill-endorsement 
    (learner-to-endorse principal)
    (skill-name (string-ascii 50))
    (proficiency-rating uint)
    (endorsement-comment (string-ascii 200)))
```
Creates a peer endorsement for a learner's skill.

**Parameters:**
- `learner-to-endorse`: Principal address of the learner being endorsed
- `skill-name`: Name of the skill (must be registered)
- `proficiency-rating`: Rating from 1-10
- `endorsement-comment`: Optional comment (max 200 characters)

**Returns:** `(ok true)` on success

**Restrictions:**
- Cannot endorse yourself
- Skill must be registered in the standardized registry
- Cannot create duplicate endorsements

### For Verification

#### verify-credential-authenticity
```clarity
(verify-credential-authenticity (credential-id uint) (provided-signature (buff 32)))
```
Verifies a credential using its cryptographic signature.

**Parameters:**
- `credential-id`: ID of the credential to verify
- `provided-signature`: Signature to verify against

**Returns:** Object containing verification details

## Read-Only Functions

#### fetch-credential-details
```clarity
(fetch-credential-details (credential-id uint))
```
Retrieves complete information about a specific credential.

#### fetch-learner-portfolio
```clarity
(fetch-learner-portfolio (learner-address principal))
```
Retrieves a learner's complete portfolio.

#### fetch-issuer-details
```clarity
(fetch-issuer-details (issuer-address principal))
```
Retrieves information about a credential issuer.

#### fetch-skill-details
```clarity
(fetch-skill-details (skill-identifier (string-ascii 50)))
```
Retrieves skill definition from the registry.

#### fetch-skill-endorsement
```clarity
(fetch-skill-endorsement (learner-address principal) (skill-identifier (string-ascii 50)) (endorser-address principal))
```
Retrieves a specific skill endorsement.

#### check-portfolio-visibility
```clarity
(check-portfolio-visibility (learner-address principal))
```
Checks if a portfolio is publicly visible.

#### fetch-platform-statistics
```clarity
(fetch-platform-statistics)
```
Retrieves overall platform statistics including total credentials, portfolios, and registered skills.

## Administrative Functions

#### deactivate-credential-issuer
```clarity
(deactivate-credential-issuer (issuer-to-deactivate principal))
```
Deactivates an authorized issuer (admin only).

**Parameters:**
- `issuer-to-deactivate`: Principal address of the issuer to deactivate

**Returns:** `(ok true)` on success

**Restrictions:** Only callable by contract administrator

## Error Codes

- `u100` - ERR-UNAUTHORIZED-ACCESS: Unauthorized access attempt
- `u101` - ERR-CREDENTIAL-NOT-FOUND: Credential does not exist
- `u102` - ERR-ISSUER-INVALID: Invalid or inactive issuer
- `u103` - ERR-CREDENTIAL-ALREADY-EXISTS: Duplicate credential or portfolio
- `u104` - ERR-INVALID-INPUT-DATA: Input validation failed
- `u105` - ERR-PERMISSION-DENIED: Permission denied
- `u106` - ERR-VERIFICATION-MISMATCH: Signature verification failed
- `u107` - ERR-PORTFOLIO-MISSING: Portfolio does not exist
- `u108` - ERR-ENDORSEMENT-DUPLICATE: Duplicate endorsement
- `u109` - ERR-SKILL-UNREGISTERED: Skill not in registry
- `u110` - ERR-PRINCIPAL-INVALID: Invalid principal address

## Validation Rules

### String Lengths
- Credential title: 3-100 characters
- Description: 10-500 characters
- Institution name: 3-100 characters
- Skill identifier: 2-50 characters
- Skill category: 2-30 characters
- Skill description: 5-200 characters
- Endorsement comment: 0-200 characters

### Numeric Constraints
- Maximum skills per credential: 20
- Proficiency level range: 1-10
- Maximum credentials per portfolio: 100

## Usage Examples

### Setting Up as an Institution
1. Call `register-credential-issuer` with your institution name
2. Wait for authorization confirmation
3. Begin issuing credentials to learners

### Setting Up as a Learner
1. Call `initialize-learner-portfolio` with desired visibility setting
2. Receive credentials from authorized issuers
3. Credentials automatically added to your portfolio

### Issuing a Credential
1. Ensure you are a registered and active issuer
2. Verify the recipient has an initialized portfolio
3. Call `issue-educational-credential` with all required parameters
4. Credential is created and added to recipient's portfolio

### Creating Endorsements
1. Ensure the skill is registered in the standardized registry
2. Call `create-skill-endorsement` for a peer
3. Provide proficiency rating and optional comment

## Security Features

- Principal address validation to prevent zero-address issues
- Signature-based credential verification
- Access control for issuer management
- Protection against self-endorsement
- Duplicate prevention for credentials and endorsements
- Input validation for all parameters