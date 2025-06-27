# 📜 Smart Will and Inheritance System

A decentralized smart contract system built on Stacks blockchain that allows users to create digital wills with automated inheritance distribution. 💰✨

## 🚀 Features

- **🔒 Time-locked Wills**: Set future block heights for automatic execution
- **👥 Multi-signature Support**: Require multiple authorized signatures for execution
- **📊 Percentage-based Distribution**: Allocate inheritance percentages to beneficiaries
- **🛡️ Emergency Controls**: Creator can withdraw funds before execution conditions are met
- **💎 Flexible Deposits**: Add funds to existing wills at any time
- **🔍 Transparent Tracking**: Read-only functions for monitoring will status

## 🛠️ Installation

1. **Install Clarinet** (if not already installed):
   ```bash
   curl --proto '=https' --tlsv1.2 -sSf https://sh.clarinet.dev | sh
   ```

2. **Clone this repository**:
   ```bash
   git clone https://github.com/your-username/Smart-Will-and-Inheritance-System
   cd Smart-Will-and-Inheritance-System
   ```

3. **Install dependencies**:
   ```bash
   npm install
   ```

## 📖 Usage

### Creating a Will 📝

```clarity
;; Create a will with 1000 blocks timelock and 2 required signatures
(contract-call? .Smart-Will-and-Inheritance-System create-will u1000 u2)
```

### Adding Beneficiaries 👨‍👩‍👧‍👦

```clarity
;; Add beneficiary with 50% allocation
(contract-call? .Smart-Will-and-Inheritance-System add-beneficiary u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u50)

;; Add another beneficiary with 30% allocation
(contract-call? .Smart-Will-and-Inheritance-System add-beneficiary u1 'SP2PABAF9FTAJYNFZH93XENAJ8FVY99RRM50D2JG9 u30)
```

### Depositing Funds 💰

```clarity
;; Deposit 1000000 microSTX to will ID 1
(contract-call? .Smart-Will-and-Inheritance-System deposit-to-will u1 u1000000)
```

### Multi-signature Setup 🔐

```clarity
;; Authorize a signer
(contract-call? .Smart-Will-and-Inheritance-System authorize-signer u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Sign the will (as authorized signer)
(contract-call? .Smart-Will-and-Inheritance-System sign-will u1)
```

### Executing the Will ⚡

```clarity
;; Execute when conditions are met (timelock reached OR required signatures obtained)
(contract-call? .Smart-Will-and-Inheritance-System execute-will u1)
```

### Claiming Inheritance 🎁

```clarity
;; Beneficiaries claim their allocated percentage
(contract-call? .Smart-Will-and-Inheritance-System claim-inheritance u1)
```

## 🔍 Read-Only Functions

### Check Will Status
```clarity
;; Get will details
(contract-call? .Smart-Will-and-Inheritance-System get-will u1)

;; Check if will can be executed
(contract-call? .Smart-Will-and-Inheritance-System can-execute-will u1)

;; Get will balance
(contract-call? .Smart-Will-and-Inheritance-System get-will-balance u1)
```

### Check Beneficiary Status
```clarity
;; Get beneficiary allocation and claim status
(contract-call? .Smart-Will-and-Inheritance-System get-beneficiary u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Multi-signature Tracking
```clarity
;; Check if address is authorized signer
(contract-call? .Smart-Will-and-Inheritance-System is-authorized-signer u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get signature status
(contract-call? .Smart-Will-and-Inheritance-System get-signature-status u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## 🔧 Contract Functions

| Function | Description | Access |
|----------|-------------|---------|
| `create-will` | Create new will with timelock and multisig requirements | Public |
| `add-beneficiary` | Add beneficiary with percentage allocation | Creator only |
| `deposit-to-will` | Add funds to existing will | Creator only |
| `authorize-signer` | Authorize address for multi-signature | Creator only |
| `sign-will` | Sign will for execution | Authorized signers |
| `execute-will` | Execute will when conditions are met | Anyone |
| `claim-inheritance` | Claim allocated inheritance | Beneficiaries |
| `update-timelock` | Modify timelock before execution | Creator only |
| `emergency-withdraw` | Withdraw funds before execution | Creator only |

## 🚨 Error Codes

- `u100`: Not authorized
- `u101`: Will not found
- `u102`: Will already executed
- `u103`: Conditions not met
- `u104`: Invalid beneficiary
- `u105`: Insufficient balance
- `u106`: Invalid amount
- `u107`: Will locked
- `u108`: Invalid timelock
- `u109`: Signature required

## 🧪 Testing

Run the test suite:

```bash
clarinet test
```

Run specific tests:

```bash
npm test
```

## 📝 Example Workflow

1. **👤 Alice creates a will** with 1000 blocks timelock and 2 required signatures
2. **👨‍👩‍👧‍👦 Alice adds beneficiaries**: Bob (60%), Charlie (40%)
3. **💰 Alice deposits 10 STX** to the will
4. **🔐 Alice authorizes** her lawyer and family member as signers
5. **⏰ Either**: Time passes and 1000 blocks are reached, **OR** 2 signatures are collected
6. **⚡ Anyone executes** the will
7. **🎁 Bob and Charlie claim** their respective inheritances (6 STX and 4 STX)

## 🛡️ Security Features

- **Time-locked execution** prevents premature distribution
- **Multi-signature support** adds additional security layer
- **Creator controls** allow emergency withdrawal before execution
- **Percentage-based allocation** ensures fair distribution
- **Claim-based inheritance** prevents automatic transfers

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## ⚠️ Disclaimer

This smart contract is for educational and demonstration purposes. Always conduct thorough testing and security audits before using in production environments. The creators are not responsible for any loss of funds or unexpected behavior.

---

**Built with ❤️ on Stacks blockchain** 🚀
