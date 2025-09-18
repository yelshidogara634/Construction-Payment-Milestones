# 🏗️ Construction Payment Milestones Smart Contract

A comprehensive Clarity smart contract for managing construction project payments through milestone-based releases. This contract enables secure, transparent, and automated payment management between clients, contractors, and inspectors.

## ✨ Features

- 🎯 **Milestone-Based Payments**: Break down project payments into specific milestones
- 🔒 **Escrow System**: Secure fund holding with automated releases
- 👥 **Multi-Party Workflow**: Client, contractor, and inspector roles
- ⚖️ **Dispute Resolution**: Built-in dispute handling mechanism
- 📊 **Project Tracking**: Complete project and milestone status management
- 💰 **STX Payments**: Native Stacks token integration

## 🚀 Quick Start

### Prerequisites
- Clarinet installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation

```bash
git clone https://github.com/your-username/Construction-Payment-Milestones.git
cd Construction-Payment-Milestones
clarinet check
```

## 📋 Contract Overview

### Roles

- **👤 Client**: Project owner who funds the escrow and releases payments
- **🔨 Contractor**: Performs the work and receives payments
- **🔍 Inspector**: Approves milestone completion

### Milestone States

| State | Value | Description |
|-------|-------|-------------|
| Pending | 0 | Milestone created, waiting to start |
| In Progress | 1 | Work has begun |
| Completed | 2 | Work finished, awaiting approval |
| Approved | 3 | Approved by inspector |
| Paid | 4 | Payment released to contractor |
| Disputed | 5 | Under dispute resolution |

## 🎯 Usage Guide

### 1. Creating a Project

```clarity
(contract-call? .construction-payment-milestones create-project
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 ; contractor address
  'SP1WTA0YBPC5R6GDMPPJCEDEA6Z2ZEPNMQ4C39W6M ; inspector address
  u1000000 ; total amount in microSTX
  "Office Building Construction" ; project title
  "Modern 3-story office building with parking" ; description
)
```

### 2. Adding Milestones

```clarity
(contract-call? .construction-payment-milestones add-milestone
  u1 ; project ID
  "Foundation Work" ; milestone title
  "Complete foundation and basement" ; description
  u300000 ; amount in microSTX
  u1000 ; due date (block height)
)
```

### 3. Workflow Process

#### Contractor starts work:
```clarity
(contract-call? .construction-payment-milestones start-milestone u1 u1)
```

#### Contractor completes work:
```clarity
(contract-call? .construction-payment-milestones complete-milestone u1 u1)
```

#### Inspector approves:
```clarity
(contract-call? .construction-payment-milestones approve-milestone u1 u1)
```

#### Client releases payment:
```clarity
(contract-call? .construction-payment-milestones release-payment u1 u1)
```

### 4. Dispute Handling

#### Raise a dispute:
```clarity
(contract-call? .construction-payment-milestones dispute-milestone u1 u1)
```

#### Resolve dispute (contract owner only):
```clarity
(contract-call? .construction-payment-milestones resolve-dispute u1 u1 true)
```

## 📖 Read-Only Functions

### Get Project Information
```clarity
(contract-call? .construction-payment-milestones get-project u1)
```

### Get Milestone Details
```clarity
(contract-call? .construction-payment-milestones get-milestone u1 u1)
```

### Check Escrow Balance
```clarity
(contract-call? .construction-payment-milestones get-project-escrow-balance u1)
```

### Get User Role
```clarity
(contract-call? .construction-payment-milestones get-user-role u1 tx-sender)
```

## 🔧 Development

### Running Tests
```bash
npm install
npm test
```

### Local Development
```bash
clarinet console
```

## 🛡️ Security Features

- ✅ **Role-based Access Control**: Functions restricted by user roles
- ✅ **State Validation**: Strict milestone state transitions
- ✅ **Fund Safety**: Escrow system prevents unauthorized access
- ✅ **Input Validation**: Amount and state checks
- ✅ **Dispute Resolution**: Built-in mediation system

## 📊 Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 100 | `err-owner-only` | Function restricted to contract owner |
| 101 | `err-unauthorized` | User lacks required permissions |
| 102 | `err-project-not-found` | Project ID doesn't exist |
| 103 | `err-milestone-not-found` | Milestone ID doesn't exist |
| 104 | `err-invalid-milestone-state` | Invalid state transition |
| 105 | `err-insufficient-funds` | Not enough funds in escrow |
| 107 | `err-not-ready-for-payment` | Milestone not approved |
| 109 | `err-invalid-project-state` | Project in wrong state |
| 111 | `err-invalid-amount` | Amount must be greater than zero |


## 📄 License

MIT License - see LICENSE file for details

---

**Built with ❤️ for the Stacks ecosystem**

# Construction Payment Milestones

