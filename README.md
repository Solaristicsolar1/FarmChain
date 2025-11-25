# FarmChain - Clarity Smart Contract

A blockchain-based system for tracking farm produce using Clarity smart contracts on the Stacks blockchain.

## Project Structure

```
FarmChain/
├── contracts/
│   └── farmchain.clar          # Main Clarity contract
├── tests/
│   └── farmchain_test.ts       # Clarinet test suite
├── Clarinet.toml              # Clarinet configuration
└── README.md                  # This file
```

## Contract Features

### Data Storage
Each crop batch is stored as a block containing:
- Farmer name (string-ascii 32)
- Crop type (string-ascii 32)
- Quantity (uint)
- Price per unit (uint, in micro-STX)
- Timestamp (uint)
- Previous block hash (optional, for integrity)

### Public Functions
- `add-block`: Add a new crop batch to the chain
- `get-block`: Retrieve a block by ID
- `get-chain-length`: Get total number of blocks
- `get-block-value`: Calculate total value of a block

## Usage

### Prerequisites
Install Clarinet: https://github.com/hirosystems/clarinet

### Running Tests
```bash
clarinet test
```

### Example Usage
```clarity
;; Add a new crop batch
(contract-call? .farmchain add-block "John Farmer" "Tomatoes" u500 u250)

;; Get a block by ID
(contract-call? .farmchain get-block u1)

;; Get chain length
(contract-call? .farmchain get-chain-length)
```

## Test Coverage

The test suite covers:
- Adding single and multiple blocks
- Retrieving blocks by ID
- Verifying chain length
- Input validation
- Block value calculation
- Error handling for non-existent blocks

## Learning Notes

This contract demonstrates:
- Clarity map storage patterns
- Input validation techniques
- Error handling with constants
- Read-only vs public function design
- Basic blockchain integrity concepts
