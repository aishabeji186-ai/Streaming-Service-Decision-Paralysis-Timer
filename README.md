# Streaming Service Decision Paralysis Timer

## Overview

A blockchain-based analytics system designed to track and analyze streaming behavior patterns. This project implements smart contracts on the Stacks blockchain using Clarity to record metrics about content consumption habits, specifically focusing on decision paralysis and comfort content rewatching patterns.

## Description

Records time spent browsing vs. actually watching content across subscriptions. The system provides insights into viewing habits through two specialized tracking mechanisms that help users understand their content consumption patterns.

## Smart Contracts

### 1. Abandoned Trailer Counter
Tracks short-form engagement patterns by counting videos watched for 8 seconds or less before users return to browsing. This contract helps identify decision paralysis patterns and provides metrics on content abandonment rates.

**Key Features:**
- Records timestamp and duration of viewing sessions
- Tracks user-specific abandonment patterns
- Maintains aggregate statistics across all users
- Provides query functions for individual and global metrics

### 2. Rewatch Comfort Show Probability Engine
Predicts and tracks the likelihood of rewatching familiar comfort shows (like The Office) instead of exploring new content. Uses historical viewing data to calculate probability scores.

**Key Features:**
- Maintains viewing history for comfort shows
- Calculates rewatch probability based on user behavior
- Tracks new content exploration attempts
- Provides predictive analytics for content selection patterns

## Technical Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Testing:** Vitest with Clarinet SDK

## Project Structure

```
Streaming-Service-Decision-Paralysis-Timer/
├── contracts/
│   ├── abandoned-trailer-counter.clar
│   └── rewatch-comfort-show-probability-engine.clar
├── tests/
│   ├── abandoned-trailer-counter.test.ts
│   └── rewatch-comfort-show-probability-engine.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v14 or higher)
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/aishabeji186-ai/Streaming-Service-Decision-Paralysis-Timer.git
cd Streaming-Service-Decision-Paralysis-Timer
```

2. Install dependencies:
```bash
npm install
```

### Development

#### Check Contract Syntax
```bash
clarinet check
```

#### Run Tests
```bash
npm test
```

#### Start Clarinet Console
```bash
clarinet console
```

## Usage

### Abandoned Trailer Counter

Record a video abandonment:
```clarity
(contract-call? .abandoned-trailer-counter record-abandonment u8)
```

Query user statistics:
```clarity
(contract-call? .abandoned-trailer-counter get-user-stats tx-sender)
```

### Rewatch Comfort Show Probability Engine

Record a comfort show rewatch:
```clarity
(contract-call? .rewatch-comfort-show-probability-engine record-rewatch "The Office")
```

Get probability prediction:
```clarity
(contract-call? .rewatch-comfort-show-probability-engine get-rewatch-probability tx-sender)
```

## Contract Functions

### Abandoned Trailer Counter
- `record-abandonment` - Records a video viewing session under 8 seconds
- `get-user-stats` - Retrieves abandonment statistics for a specific user
- `get-global-stats` - Returns aggregate statistics across all users
- `get-abandonment-count` - Gets total abandonment count for a user

### Rewatch Comfort Show Probability Engine
- `record-rewatch` - Logs a comfort show rewatch event
- `record-new-content` - Logs an attempt to watch new content
- `get-rewatch-probability` - Calculates and returns rewatch probability
- `get-user-history` - Retrieves complete viewing history
- `get-comfort-show-count` - Returns number of comfort show rewatches

## Testing

The project includes comprehensive test suites for both contracts:

```bash
npm test
```

Tests cover:
- Basic functionality of all public functions
- Edge cases and error handling
- Data integrity and state management
- Access control and authorization

## Deployment

### Devnet
```bash
clarinet integrate
```

### Testnet/Mainnet
Update the respective configuration files in `settings/` directory and deploy using:
```bash
clarinet deploy --testnet
# or
clarinet deploy --mainnet
```

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License.

## Contact

Project Link: [https://github.com/aishabeji186-ai/Streaming-Service-Decision-Paralysis-Timer](https://github.com/aishabeji186-ai/Streaming-Service-Decision-Paralysis-Timer)

## Acknowledgments

- Built with Clarinet by Hiro
- Powered by Stacks blockchain
- Inspired by modern streaming behavior patterns

---

**Note:** This is an educational project demonstrating blockchain-based analytics tracking. Always respect user privacy and data protection regulations when implementing analytics systems.
