
A blockchain-based sports league management system that rewards schools and student athletes with tokens based on match performance, sportsmanship, and fair play conduct.

## Overview

This smart contract creates a decentralized platform where schools can register teams, schedule matches, and earn performance tokens. The system tracks individual player statistics, team standings, and distributes rewards automatically based on match outcomes and behavior ratings.

## Core Features

### School & Team Management
- Schools register as verified institutions with administrator wallets
- Multiple teams per school across different sports categories
- Team rosters with player profiles and statistics tracking
- Season-based league organization

### Match System
- Scheduled matches between registered teams
- Score recording and result verification
- Match officials can validate outcomes
- Dispute resolution mechanism for contested results

### Token Economics
- Performance tokens awarded for wins and draws
- Bonus tokens for fair play and sportsmanship ratings
- Individual player achievement rewards
- School treasury accumulation
- Token redemption for equipment or facility upgrades

### Statistics & Rankings
- Live leaderboards for schools and players
- Historical performance data
- Fair play conduct scores
- Season-end championship determination

## Token Distribution Model

**Match Outcomes:**
- Win: 300 tokens to winning school
- Draw: 150 tokens to each school
- Loss: 50 tokens for participation

**Fair Play Bonuses:**
- Excellent conduct: +100 tokens
- Good conduct: +50 tokens
- Average conduct: +25 tokens
- Poor conduct: No bonus (possible penalties)

**Player Achievements:**
- Goals/Points scored: 10 tokens each
- Assists: 5 tokens each
- Clean sheet (defensive): 30 tokens
- Player of the match: 50 tokens

## Technical Architecture

Built entirely in Clarity smart contract language with:
- Map-based data structures for efficient storage
- Principal-based authentication for schools and officials
- Uint token balances with overflow protection
- Event logging for transparency

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment

### Installation

```bash
clarinet check
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## Contract Functions

### Administrative
- `register-school` - Register new school institution
- `add-league-official` - Authorize match officials
- `create-season` - Initialize new competition season

### Team Operations
- `register-team` - Create team under school
- `add-player-to-roster` - Register student athlete
- `update-player-stats` - Record performance metrics

### Match Management
- `schedule-match` - Create upcoming fixture
- `record-match-result` - Submit final score
- `rate-fair-play` - Assign sportsmanship score
- `validate-match` - Official confirmation

### Token Operations
- `claim-match-rewards` - Distribute earned tokens
- `transfer-tokens` - Move tokens between accounts
- `redeem-tokens` - Exchange for benefits

### Query Functions
- `get-school-balance` - Check token treasury
- `get-team-stats` - Retrieve performance data
- `get-player-achievements` - View individual records
- `get-league-standings` - Current rankings

## Data Structures

- Schools: Registration info, token balance, teams
- Teams: Sport type, roster, match history, statistics
- Players: Profile, performance metrics, tokens earned
- Matches: Teams, schedule, results, fair play ratings
- Seasons: Active period, participating schools, champions

## Security Considerations

- Only registered schools can create teams
- League officials required for match validation
- Token minting restricted to contract execution
- No external contract dependencies
- All state changes emit verifiable events

## Future Enhancements

- Multi-sport tournament support
- Playoff bracket system
- Spectator engagement features
- Scholarship allocation mechanism
- Inter-league championships

## License

MIT License - Open source for educational institutions

## Support

For questions or issues, refer to the project documentation or submit an issue to the repository.
