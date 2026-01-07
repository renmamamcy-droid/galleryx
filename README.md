## Overview

GalleryX is a blockchain-based art gallery platform that enables fractionalized ownership of digital and physical artworks through tokenization. Artists can mint their artworks as unique assets, and collectors can purchase fractional shares, democratizing access to high-value art pieces.

## Core Features

### Artwork Management
- Artists can mint new artworks with metadata including title, description, and total supply
- Each artwork is assigned a unique identifier
- Artworks can be listed for sale with fractional ownership capabilities
- Track total supply and remaining available fractions

### Fractional Ownership
- Artworks are divided into multiple fractions (shares)
- Collectors can purchase individual fractions
- Track ownership distribution across multiple collectors
- Support for multiple collectors owning different fractions of the same artwork

### Gallery Operations
- Artists can list their artworks at specified prices per fraction
- Collectors can browse available artworks
- Purchase fractions using STX tokens
- Track transaction history and ownership transfers

### Revenue Distribution
- Artists receive immediate payment for each fraction sold
- Platform fee mechanism for gallery operations
- Transparent pricing and revenue tracking

## Smart Contract Functions

### Artist Functions
- `mint-artwork`: Create new artwork with fractional supply
- `list-artwork`: Set artwork available for sale with pricing
- `update-artwork-price`: Modify pricing for unsold fractions
- `withdraw-earnings`: Artists can withdraw their accumulated earnings

### Collector Functions
- `purchase-fraction`: Buy one or more fractions of an artwork
- `transfer-fraction`: Transfer ownership to another collector
- `get-collector-balance`: Check owned fractions for specific artwork

### Query Functions
- `get-artwork-info`: Retrieve complete artwork details
- `get-artwork-price`: Check current price per fraction
- `get-total-artworks`: Get count of all minted artworks
- `get-fraction-owner`: Verify ownership of specific fractions

## Technical Specifications

- **Language**: Clarity Smart Contract Language
- **Platform**: Stacks Blockchain
- **Token Standard**: Custom fractional ownership model
- **Payment**: STX tokens

## Project Structure

```
galleryx/
├── contracts/
│   └── galleryx.clar          # Main smart contract
├── tests/
│   └── galleryx_test.ts       # Contract tests
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml              # Project configuration
├── package.json               # Dependencies
└── README.md                  # This file
```

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js (for testing)

### Setup
```bash
cd galleryx
clarinet check
clarinet test
```

### Deployment
```bash
clarinet integrate
```

## Use Cases

1. **Emerging Artists**: List artworks with fractional ownership to reach more collectors
2. **Art Collectors**: Invest in high-value pieces with smaller capital requirements
3. **Art Galleries**: Operate decentralized exhibitions with transparent ownership
4. **Investment Pools**: Multiple investors can co-own valuable art pieces

## Security Considerations

- Only artwork owners can list or modify their pieces
- Fraction transfers require ownership verification
- Price updates restricted to artists
- Immutable ownership records on blockchain

## Future Enhancements

- Secondary market for fraction trading between collectors
- Royalty mechanisms for resales
- Gallery curation and featured exhibitions
- Integration with NFT marketplaces
- Physical artwork authentication and custody

## License

MIT License

## Contact

For questions or support, please open an issue in the repository.
