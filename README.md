# PackGuard

On-chain registry for securing product packaging design and trade dress as tokenized IP assets on the Stacks blockchain.

## Overview

PackGuard is a smart contract that enables brands to register, manage, and protect their packaging designs and trade dress as NFT-based intellectual property assets. Each registered design is minted as a unique non-fungible token (NFT), providing verifiable proof of ownership and registration timestamp on the blockchain.

## Features

- **IP Registration**: Register packaging designs and trade dress with comprehensive metadata
- **NFT-Based Ownership**: Each registered design is represented as an NFT with transferable ownership
- **Duplicate Prevention**: Design hash mapping prevents duplicate registrations
- **Licensing Management**: Grant and revoke licenses with customizable terms and royalty rates
- **Dispute Resolution**: File and resolve disputes with on-chain tracking
- **Metadata Updates**: Update metadata URIs while maintaining immutable design hashes
- **Time-Based Licensing**: Block-height-based license validity periods
- **Multi-Status Tracking**: Monitor registration status (active, pending, disputed, revoked)

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Token Standard**: Non-Fungible Token (NFT)
- **Version**: 1.0.0

### Contract Architecture

#### Data Structures

**NFT Token**
```clarity
packaging-ip (uint)
```

**Packaging Registry**
- `owner`: Principal address of the IP owner
- `brand-name`: Brand identifier (max 100 ASCII characters)
- `product-name`: Product identifier (max 100 ASCII characters)
- `design-hash`: 32-byte hash of design file (IPFS CID or similar)
- `trade-dress-description`: Detailed description (max 500 UTF-8 characters)
- `registration-date`: Block height at registration
- `status`: Current status (active, pending, disputed, revoked)
- `metadata-uri`: URI to additional metadata/images (max 256 ASCII characters)

**License Terms**
- `license-type`: Type of license (exclusive, non-exclusive, sublicensable)
- `start-block`: License start block height
- `end-block`: License expiration block height
- `royalty-rate`: Royalty percentage in basis points (e.g., 500 = 5%)
- `active`: License activation status

**Dispute Records**
- `challenger`: Principal address of dispute filer
- `reason`: Dispute rationale (max 500 UTF-8 characters)
- `filed-at`: Block height when filed
- `resolved`: Resolution status

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-token-owner | Action restricted to token owner |
| u102 | err-already-registered | Design hash already registered |
| u103 | err-not-found | Token or record not found |
| u104 | err-invalid-transfer | Transfer operation failed |
| u105 | err-unauthorized | Unauthorized access attempt |
| u106 | err-invalid-status | Invalid status value |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) (v18 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PackGuard
```

2. Install dependencies:
```bash
cd PackGuard_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Run tests with coverage:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Register Packaging IP

```clarity
(contract-call? .PackGuard register-packaging-ip
  "AcmeCorp"                    ;; brand-name
  "SuperSoda Classic"           ;; product-name
  0x1234567890abcdef...         ;; design-hash (32 bytes)
  u"Distinctive blue and silver can design with wave pattern"  ;; trade-dress-description
  "ipfs://Qm..."                ;; metadata-uri
)
;; Returns: (ok u1) - token ID
```

### Transfer Ownership

```clarity
(contract-call? .PackGuard transfer-packaging-ip
  u1                            ;; token-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; recipient
)
;; Returns: (ok true)
```

### Grant License

```clarity
(contract-call? .PackGuard grant-license
  u1                            ;; token-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; licensee
  "non-exclusive"               ;; license-type
  u52560                        ;; duration-blocks (~1 year)
  u500                          ;; royalty-rate (5%)
)
;; Returns: (ok true)
```

### Revoke License

```clarity
(contract-call? .PackGuard revoke-license
  u1                            ;; token-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; licensee
)
;; Returns: (ok true)
```

### File Dispute

```clarity
(contract-call? .PackGuard file-dispute
  u1                            ;; token-id
  u"This design infringes on our prior registered trademark"  ;; reason
)
;; Returns: (ok u1) - dispute ID
```

### Resolve Dispute (Contract Owner Only)

```clarity
(contract-call? .PackGuard resolve-dispute
  u1                            ;; token-id
  u1                            ;; dispute-id
  "active"                      ;; new-status
)
;; Returns: (ok true)
```

### Update Metadata URI

```clarity
(contract-call? .PackGuard update-metadata-uri
  u1                            ;; token-id
  "ipfs://Qm...updated"         ;; new-uri
)
;; Returns: (ok true)
```

## Contract Functions Documentation

### Public Functions

#### register-packaging-ip
Registers a new packaging design IP and mints an NFT.

**Parameters:**
- `brand-name` (string-ascii 100): Brand identifier
- `product-name` (string-ascii 100): Product identifier
- `design-hash` (buff 32): Cryptographic hash of design
- `trade-dress-description` (string-utf8 500): Design description
- `metadata-uri` (string-ascii 256): URI to metadata

**Returns:** `(ok uint)` - Token ID

**Access:** Public

#### transfer-packaging-ip
Transfers IP ownership to another principal.

**Parameters:**
- `token-id` (uint): Token identifier
- `recipient` (principal): New owner address

**Returns:** `(ok bool)`

**Access:** Token owner only

#### grant-license
Grants usage license to another party.

**Parameters:**
- `token-id` (uint): Token identifier
- `licensee` (principal): License recipient
- `license-type` (string-ascii 50): Type of license
- `duration-blocks` (uint): License duration in blocks
- `royalty-rate` (uint): Royalty in basis points

**Returns:** `(ok bool)`

**Access:** Token owner only

#### revoke-license
Revokes an active license.

**Parameters:**
- `token-id` (uint): Token identifier
- `licensee` (principal): License holder

**Returns:** `(ok bool)`

**Access:** Token owner only

#### file-dispute
Files a dispute/challenge against a registration.

**Parameters:**
- `token-id` (uint): Token identifier
- `reason` (string-utf8 500): Dispute rationale

**Returns:** `(ok uint)` - Dispute ID

**Access:** Public

#### resolve-dispute
Resolves a filed dispute.

**Parameters:**
- `token-id` (uint): Token identifier
- `dispute-id` (uint): Dispute identifier
- `new-status` (string-ascii 20): Updated status

**Returns:** `(ok bool)`

**Access:** Contract owner only

#### update-metadata-uri
Updates the metadata URI for a token.

**Parameters:**
- `token-id` (uint): Token identifier
- `new-uri` (string-ascii 256): New metadata URI

**Returns:** `(ok bool)`

**Access:** Token owner only

#### set-registration-fee
Updates the registration fee.

**Parameters:**
- `new-fee` (uint): Fee amount in micro-STX

**Returns:** `(ok bool)`

**Access:** Contract owner only

### Read-Only Functions

#### get-packaging-ip
Retrieves packaging IP details.

**Parameters:**
- `token-id` (uint): Token identifier

**Returns:** `(ok (optional {...}))` - Registry data

#### get-token-by-design-hash
Finds token ID by design hash.

**Parameters:**
- `design-hash` (buff 32): Design hash

**Returns:** `(ok (optional uint))` - Token ID if found

#### get-license
Retrieves license details.

**Parameters:**
- `token-id` (uint): Token identifier
- `licensee` (principal): License holder

**Returns:** `(ok (optional {...}))` - License data

#### is-license-valid
Checks if a license is currently valid.

**Parameters:**
- `token-id` (uint): Token identifier
- `licensee` (principal): License holder

**Returns:** `(ok bool)` - Validity status

#### get-dispute
Retrieves dispute details.

**Parameters:**
- `token-id` (uint): Token identifier
- `dispute-id` (uint): Dispute identifier

**Returns:** `(ok (optional {...}))` - Dispute data

#### get-dispute-count
Gets total dispute count for a token.

**Parameters:**
- `token-id` (uint): Token identifier

**Returns:** `(ok uint)` - Dispute count

#### get-owner
Retrieves NFT owner.

**Parameters:**
- `token-id` (uint): Token identifier

**Returns:** `(ok (optional principal))` - Owner address

#### get-next-token-id
Gets the next token ID to be minted.

**Returns:** `(ok uint)` - Next token ID

#### get-registration-fee
Gets current registration fee.

**Returns:** `(ok uint)` - Fee in micro-STX

#### get-contract-owner
Gets contract owner address.

**Returns:** `(ok principal)` - Owner address

## Deployment Guide

### Testnet Deployment

1. Configure Clarinet for testnet:
```bash
clarinet integrate
```

2. Deploy contract:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and audit contract code thoroughly

2. Configure mainnet deployment:
```bash
clarinet deployments generate --mainnet
```

3. Fund deployment wallet with sufficient STX

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

5. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment

1. Test all public functions on testnet before mainnet deployment
2. Set appropriate registration fee using `set-registration-fee`
3. Document contract address and transaction ID
4. Monitor initial registrations for any issues

## Security Notes

### Design Considerations

1. **Immutable Design Hash**: Once registered, the design hash cannot be changed, ensuring registration integrity

2. **Owner Verification**: All ownership-sensitive operations verify `tx-sender` matches the token owner

3. **Duplicate Prevention**: Design hash mapping prevents the same design from being registered multiple times

4. **Time-Based Licensing**: Licenses use block height for deterministic time-based validation

5. **Dispute Tracking**: On-chain dispute records provide transparent challenge mechanisms

### Best Practices

1. **Design Hash Generation**: Use strong cryptographic hashing (SHA-256) for design files

2. **Metadata Storage**: Store design files on decentralized storage (IPFS) for permanence

3. **License Terms**: Clearly define license types and royalty structures before granting

4. **Dispute Resolution**: Establish clear governance processes for resolving disputes

5. **Owner Keys**: Secure private keys with hardware wallets or multi-signature solutions

### Known Limitations

1. **No Payment Integration**: Registration fee variable exists but payment enforcement is not implemented

2. **No Automated License Expiry**: License validity must be checked manually using `is-license-valid`

3. **Dispute Resolution Centralized**: Only contract owner can resolve disputes

4. **No Royalty Distribution**: Royalty rates are tracked but automatic distribution is not implemented

5. **No Batch Operations**: All operations must be performed individually

### Audit Recommendations

Before mainnet deployment, consider auditing:
- Access control mechanisms
- NFT transfer logic
- License grant/revoke workflows
- Dispute filing and resolution
- Data map key uniqueness
- Integer overflow/underflow scenarios

## License

ISC

## Contributing

Contributions are welcome. Please submit pull requests with:
- Clear description of changes
- Test coverage for new features
- Documentation updates

## Support

For issues, questions, or feature requests, please open an issue in the repository.

---

Built with Clarity on the Stacks blockchain.