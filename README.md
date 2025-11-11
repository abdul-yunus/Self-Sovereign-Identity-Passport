# Self-Sovereign Identity Passport Smart Contract

A comprehensive Clarity smart contract for decentralized identity management on the Stacks blockchain, enabling users to create digital passports, issue verifiable credentials, and manage identity verification workflows.

## 📋 Overview

This contract implements a Self-Sovereign Identity (SSI) system where users maintain full control over their digital identity while allowing trusted verifiers to issue credentials and perform identity verification in a decentralized manner.

## ✨ Key Features

### 1. Digital Passport Management
- **Create Passport**: Users can create a unique digital passport with personal information and biometric hash
- **Update Information**: Update nationality and full name as needed
- **Deactivate Passport**: Temporarily disable passport access
- **Recovery Mechanism**: Set a recovery address to regain access if primary access is lost

### 2. Verifiable Credentials System
- **Issue Credentials**: Authorized verifiers can issue credentials to passport holders
- **Credential Types**: Support for multiple credential types (education, employment, licenses, etc.)
- **Expiration Management**: Each credential has a validity period with automatic expiration
- **Revocation**: Issuers can revoke credentials at any time
- **Metadata Storage**: Store additional credential information

### 3. Verifier Authorization
- **Register Verifiers**: Organizations can register as credential issuers
- **Authorization Control**: Contract owner authorizes trusted verifiers
- **Verification Tracking**: Track the number of verifications performed
- **Revoke Authorization**: Remove authorization from compromised verifiers

### 4. Verification Workflow
- **Request Verification**: Verifiers can request credential verification from holders
- **Selective Disclosure**: Holders choose which credentials to share
- **Nonce-based Security**: Prevent replay attacks with unique nonces
- **Batch Verification**: Verify multiple credentials simultaneously

## 🏗️ Contract Structure

### Data Maps

```clarity
passports: principal → passport-data
credentials: {holder, credential-id} → credential-data
verifiers: principal → verifier-data
verification-requests: {verifier, holder, nonce} → request-data
holder-credentials: principal → list of credential-ids
passport-recovery: principal → recovery-info
```

### Core Functions

#### Passport Functions
- `create-passport` - Create new digital passport
- `update-passport-info` - Update passport details
- `deactivate-passport` - Disable passport
- `set-recovery-address` - Set recovery principal
- `recover-passport` - Recover passport using recovery address

#### Credential Functions
- `issue-credential` - Issue new credential to holder
- `revoke-credential` - Revoke existing credential
- `get-credential` - Retrieve credential details
- `get-holder-credentials` - List all holder's credentials
- `is-credential-valid` - Check if credential is valid and not expired

#### Verifier Functions
- `register-verifier` - Register as credential issuer
- `authorize-verifier` - Authorize verifier (owner only)
- `revoke-verifier-authorization` - Remove authorization (owner only)
- `is-verifier-authorized` - Check verifier status

#### Verification Functions
- `request-verification` - Request credential verification
- `respond-to-verification` - Respond to verification request
- `verify-credentials` - Batch verify multiple credentials

## 🔒 Security Features

### Input Validation
- **Nationality Codes**: 2-3 character validation
- **Date of Birth**: Must be in the past
- **Biometric Hash**: Exactly 32 bytes
- **Name Length**: 1-100 characters
- **Validity Period**: Maximum ~10 years (5,256,000 blocks)
- **Principal Validation**: Prevent contract owner misuse

### Access Control
- **Owner-only Functions**: Verifier authorization/revocation
- **Issuer Verification**: Only authorized verifiers can issue credentials
- **Holder Authorization**: Only credential holders can respond to verifications
- **Recovery Protection**: Recovery address cannot be holder or contract owner

### Data Integrity
- **Immutable Issuance**: Credentials cannot be altered after issuance
- **Revocation Tracking**: Revoked credentials remain on-chain but marked invalid
- **Expiration Enforcement**: Automatic expiration based on block height
- **Nonce Protection**: Prevent replay attacks in verification requests

## 📊 Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller lacks required permissions |
| u101 | ERR_PASSPORT_EXISTS | Passport already exists for principal |
| u102 | ERR_PASSPORT_NOT_FOUND | No passport found for principal |
| u103 | ERR_INVALID_VERIFIER | Verifier not found or unauthorized |
| u104 | ERR_CREDENTIAL_EXISTS | Resource already exists |
| u105 | ERR_CREDENTIAL_NOT_FOUND | Credential does not exist |
| u106 | ERR_EXPIRED | Credential has expired |
| u107 | ERR_REVOKED | Credential has been revoked |
| u108 | ERR_INVALID_INPUT | Input validation failed |
| u109 | ERR_INVALID_PRINCIPAL | Invalid principal address |

## 🚀 Usage Examples

### Creating a Passport
```clarity
(contract-call? .ssi-passport create-passport
    "PASS123456"
    u"John Doe"
    u946684800  ;; Unix timestamp for DOB
    "USA"
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
)
```

### Issuing a Credential
```clarity
(contract-call? .ssi-passport issue-credential
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    "university-degree"
    0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890
    u52560  ;; ~1 year validity
    u"Bachelor of Science in Computer Science"
)
```

### Requesting Verification
```clarity
(contract-call? .ssi-passport request-verification
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    (list u0 u1 u2)  ;; credential IDs to verify
    u123456  ;; unique nonce
)
```

## 🎯 Use Cases

1. **Digital Identity Cards**: Government-issued digital IDs
2. **Educational Credentials**: Universities issuing degrees and certificates
3. **Professional Licenses**: Medical, legal, or trade licenses
4. **Employment Verification**: Work history and background checks
5. **Age Verification**: Prove age without revealing exact date of birth
6. **KYC/AML Compliance**: Financial institutions verifying customer identity
7. **Access Control**: Building or system access credentials

## 📈 Technical Specifications

- **Language**: Clarity (Smart Contract Language for Stacks)
- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Lines of Code**: 393
- **Max Credentials per Holder**: 50
- **Max Credentials per Verification**: 10
- **Hash Algorithm**: SHA-256 (32 bytes)
- **Block-based Expiration**: Uses Stacks block height

## ⚠️ Limitations

- Maximum 50 credentials per holder
- Maximum 10 credentials per verification request
- No credential transfer between holders
- Credentials cannot be modified after issuance
- Recovery address cannot be changed once passport is recovered

## 🔧 Development Notes

- All inputs are validated before storage to eliminate Clarity analyzer warnings
- Uses block height for time-based operations (not Unix timestamps)
- Implements defensive programming with comprehensive error handling
- Gas-optimized with efficient data structures
- No external dependencies or oracle requirements

