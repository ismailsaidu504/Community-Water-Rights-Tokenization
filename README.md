# 💧 Community Water Rights Tokenization

A Clarity smart contract system that enables equitable water resource management through tokenization and trading mechanisms.

## 🌊 Overview

This smart contract creates a decentralized system for managing water rights within communities. It allows for fair allocation, usage tracking, and trading of water access tokens, ensuring sustainable and equitable water distribution.

## ✨ Key Features

- **🎯 Tokenized Water Rights**: Fungible tokens representing water usage rights
- **👥 Community Registration**: Member management with allocation tracking
- **🔄 Seasonal Allocations**: Time-based water distribution for different seasons
- **📊 Usage Monitoring**: Transparent tracking of water consumption
- **💱 Trading System**: Peer-to-peer transfer of water rights
- **⚡ Batch Operations**: Efficient bulk allocation capabilities
- **🛡️ Emergency Controls**: Admin functions for crisis management

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts

### Installation

1. Clone this repository
2. Navigate to the project directory
3. Run `clarinet check` to verify contract validity

## 📖 Usage Guide

### 🔧 Admin Functions

#### Register a Community Member
```clarity
(contract-call? .Community-Water-Rights-Tokenization register-member 'SP1ABC... u1000)
```

#### Create Seasonal Allocation
```clarity
(contract-call? .Community-Water-Rights-Tokenization allocate-seasonal-water u1 u50000)
```

#### Batch Allocate to Multiple Members
```clarity
(contract-call? .Community-Water-Rights-Tokenization batch-allocate 
  (list 
    {user: 'SP1ABC..., amount: u500}
    {user: 'SP2DEF..., amount: u750}
  )
)
```

### 👤 User Functions

#### Claim Seasonal Water Rights
```clarity
(contract-call? .Community-Water-Rights-Tokenization claim-seasonal-allocation u1 u100)
```

#### Use Water (Burns Tokens)
```clarity
(contract-call? .Community-Water-Rights-Tokenization use-water u50)
```

#### Transfer Water Rights
```clarity
(contract-call? .Community-Water-Rights-Tokenization transfer-water-rights u25 'SP3GHI...)
```

### 📋 Read-Only Functions

#### Check Member Information
```clarity
(contract-call? .Community-Water-Rights-Tokenization get-member-info 'SP1ABC...)
```

#### View Water Balance
```clarity
(contract-call? .Community-Water-Rights-Tokenization get-water-balance 'SP1ABC...)
```

#### Get Seasonal Information
```clarity
(contract-call? .Community-Water-Rights-Tokenization get-seasonal-info u1)
```

## 🏗️ Contract Architecture

### Data Structures

- **Community Members**: Registration status, allocations, and usage tracking
- **Water Usage Records**: Historical consumption data with timestamps
- **Seasonal Allocations**: Time-bound water distribution pools
- **Fungible Token**: `water-rights` representing usage allowances

### Key Constants

- `ERR-OWNER-ONLY`: Authorization error for admin functions
- `ERR-NOT-AUTHORIZED`: General authorization failure
- `ERR-INSUFFICIENT-BALANCE`: Insufficient token balance
- `ERR-INVALID-AMOUNT`: Invalid amount parameter
- `ERR-ALREADY-REGISTERED`: Duplicate registration attempt
- `ERR-NOT-REGISTERED`: User not found in system
- `ERR-ALLOCATION-EXPIRED`: Seasonal allocation no longer active
- `ERR-EXCEEDS-ALLOCATION`: Request exceeds available allocation

## 🔄 Workflow Example

1. **👑 Admin registers community members** with initial allocations
2. **🌅 Admin creates seasonal water pools** for different time periods  
3. **👥 Community members claim their seasonal allocations**
4. **💧 Members use water tokens** for actual consumption (tokens burned)
5. **🤝 Members trade water rights** with each other as needed
6. **📈 System tracks all usage** for transparency and planning

## 🧪 Testing

Run the test suite with:
```bash
clarinet test
```

## 🛡️ Security Features

- Owner-only administrative functions
- Member registration validation
- Balance and allocation checks
- Emergency pause mechanisms
- Transparent usage tracking

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License.

## 🌍 Environmental Impact

This system promotes sustainable water usage through:
- ⚖️ Equitable distribution mechanisms
- 📊 Transparent consumption tracking  
- 🔄 Market-based efficiency incentives
- 🏛️ Community governance structures

---

*Built with 💙 for sustainable water resource management*
