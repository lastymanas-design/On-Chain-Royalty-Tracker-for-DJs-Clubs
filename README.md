# 🎵 On-Chain Royalty Tracker for DJs & Clubs

> Instant, transparent royalty payments for artists when their music is played at clubs - no middlemen required! 💰

## 🚀 Overview

This smart contract enables clubs and DJs to log songs they play and automatically distribute royalties to artists in real-time. Built on the Stacks blockchain, it eliminates traditional music industry middlemen and ensures instant payments.

## ✨ Features

- 🎤 **Artist Registration**: Musicians can register and set royalty rates for their songs
- 🏢 **Club Registration**: Venues can register to track their music plays
- 💿 **Song Management**: Artists can register songs with custom royalty rates (1-100%)
- 🎶 **Real-time Play Logging**: Clubs log songs played and royalties are paid instantly
- 💳 **Automatic Payments**: No manual processes - payments flow directly to artists
- 📊 **Transparent Analytics**: Track plays, earnings, and payments on-chain
- 🔄 **Batch Processing**: Log multiple plays in one transaction for efficiency

## 🛠️ Contract Functions

### 👨‍🎤 Artist Functions
```clarity
(register-artist "Artist Name")
(register-song "Song Title" royalty-rate-in-basis-points)
(update-song-royalty song-id new-rate)
```

### 🏪 Club Functions
```clarity
(register-club "Club Name" "Location")
(deposit-funds amount-in-microSTX)
(log-song-play song-id)
(batch-log-plays (list song-id-1 song-id-2 ...))
(withdraw-club-balance amount)
```

### 📖 Read-Only Functions
```clarity
(get-artist-info artist-principal)
(get-club-info club-principal)
(get-song-info song-id)
(get-club-balance club-principal)
(get-contract-stats)
(calculate-royalty song-id)
```

## 🎯 Usage Examples

### Register as an Artist
```clarity
;; Register yourself as an artist
(contract-call? .royalty-tracker register-artist "DJ Awesome")

;; Register a song with 5% royalty rate (500 basis points)
(contract-call? .royalty-tracker register-song "Epic Beat Drop" u500)
```

### Register as a Club
```clarity
;; Register your venue
(contract-call? .royalty-tracker register-club "The Underground" "New York, NY")

;; Deposit funds to pay for royalties (1 STX = 1,000,000 microSTX)
(contract-call? .royalty-tracker deposit-funds u1000000)
```

### Log Song Plays
```clarity
;; Log a single song play
(contract-call? .royalty-tracker log-song-play u1)

;; Log multiple songs in one transaction
(contract-call? .royalty-tracker batch-log-plays (list u1 u2 u3))
```

## 💡 How It Works

1. **Artists** register and add their songs with custom royalty rates
2. **Clubs** register and deposit STX funds for royalty payments
3. When a **song is played**, clubs log it on-chain
4. **Royalties** are automatically calculated and instantly transferred to artists
5. All transactions are **transparent** and verifiable on the blockchain

## 🔧 Royalty Rate System

- Royalty rates are set in **basis points** (1/100th of a percent)
- Minimum rate: `100` (1%)
- Maximum rate: `10000` (100%)
- Example: `500` = 5% royalty rate

## 📈 Contract Statistics

Track platform growth with built-in analytics:
- Total registered artists
- Total registered clubs  
- Total songs registered
- Total plays logged
- Total contract balance

## 🛡️ Security Features

- Only artists can register songs under their name
- Only registered clubs can log plays
- Clubs must have sufficient balance before logging plays
- All royalty calculations are transparent and verifiable
- Automatic balance tracking prevents overspending

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet with STX for transactions

### Deployment
```bash
clarinet check
clarinet test
clarinet deploy
```

### Testing
```bash
clarinet test tests/royalty-tracker-test.ts
```

## 📊 Error Codes

| Code | Description |
|------|-------------|
| u100 | Unauthorized access |
| u101 | Resource not found |
| u102 | Resource already exists |
| u103 | Invalid amount |
| u104 | Insufficient balance |
| u105 | Invalid royalty rate |
| u106 | Club not registered |
| u107 | Artist not registered |
| u108 | Song not registered |

## 🤝 Contributing

Contributions are welcome! Please feel free to submit issues and enhancement requests.

## 📜 License

This project is licensed under the MIT License.

---

🎵 **Making music royalties fair, fast, and transparent!** 🎵
