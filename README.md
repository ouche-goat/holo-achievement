# HoloAchievement

HoloAchievement is a revolutionary cross-game achievement verification protocol that creates persistent, portable player accomplishments across multiple gaming ecosystems. Unlike traditional gaming achievements that remain trapped within individual games, HoloAchievement establishes a universal achievement layer where verified accomplishments from one game can unlock rewards, access, or special abilities in partner games.

# HoloAchievement Smart Contract

A Stacks Clarity smart contract implementing a cross-game achievement verification protocol with NFT achievements and HOLO token rewards.

## Features

- **Achievement NFTs**: Unique tokens representing player accomplishments
- **HOLO Token**: Fungible reward token for achievements and participation
- **Three-Tier Verification**: 
  - Tier 1: Automated (initial minting)
  - Tier 2: Community voting
  - Tier 3: Oracle (extensible)
- **Game Studio Registration**: Authorized game studios can mint achievements
- **Community Voting**: Players verify achievements and earn rewards
- **Transferable Assets**: Both NFTs and tokens can be transferred

## Contract Structure

### Data Structures

#### Achievement NFT
Each achievement is a unique NFT with the following properties:
- `game-id`: Source game identifier
- `achievement-name`: Achievement title
- `description`: Detailed description
- `difficulty`: 1-5 scale
- `rarity`: 1-100 percentage
- `owner`: Current holder
- `timestamp`: Block height when minted
- `verified`: Community verification status
- `verification-tier`: Level of verification (1-3)

#### HOLO Token
Fungible token rewarded for:
- Earning achievements (based on difficulty/rarity)
- Participating in verification voting
- Verified achievement bonus

### Main Functions

#### 1. Register Game Studio
```clarity
(register-game-studio (game-id (string-ascii 64)) (name (string-ascii 128)))
```
- **Access**: Contract owner only
- **Purpose**: Authorize game studios to mint achievements

#### 2. Mint Achievement
```clarity
(mint-achievement 
    (game-id (string-ascii 64))
    (achievement-name (string-ascii 128))
    (description (string-ascii 256))
    (difficulty uint)
    (rarity uint)
    (recipient principal))
```
- **Access**: Registered game studios
- **Returns**: Achievement ID
- **Rewards**: Automatic HOLO tokens based on difficulty/rarity

**Reward Formula**: 
```
base-reward = 100
reward = (base-reward × difficulty) + (rarity × 10 / 100)
```

#### 3. Vote on Verification
```clarity
(vote-verification (achievement-id uint) (vote bool))
```
- **Access**: Any user (one vote per achievement)
- **Rewards**: 10 HOLO tokens per vote
- **Purpose**: Community-driven achievement validation

#### 4. Finalize Verification
```clarity
(finalize-verification (achievement-id uint))
```
- **Requirements**: 
  - Minimum 5 votes
  - 70%+ positive votes
- **Effect**: Marks achievement as verified (Tier 2)
- **Bonus**: 500 HOLO tokens to achievement owner

#### 5. Transfer Achievement
```clarity
(transfer-achievement (achievement-id uint) (sender principal) (recipient principal))
```
- **Access**: NFT owner only
- **Purpose**: Trade or gift achievements

#### 6. Transfer HOLO Tokens
```clarity
(transfer-holo (amount uint) (recipient principal))
```
- **Access**: Token holder with sufficient balance
- **Purpose**: Send tokens to other users

### Read-Only Functions

- `get-achievement`: Get full achievement details
- `get-verification-count`: Get positive/negative vote counts
- `get-user-vote`: Check if user voted on achievement
- `get-game-studio`: Get studio registration info
- `get-holo-balance`: Check token balance
- `get-nft-owner`: Get current NFT owner
- `get-total-achievements`: Total achievements minted

## Usage Example

### 1. Setup (Contract Owner)
```clarity
;; Register a game studio
(contract-call? .holo-achievement register-game-studio 
    "FANTASY-RPG-001" 
    "Epic Fantasy Adventures")
```

### 2. Mint Achievement (Game Studio)
```clarity
;; Award achievement to player
(contract-call? .holo-achievement mint-achievement 
    "FANTASY-RPG-001"
    "Dragon Slayer"
    "Defeated the legendary dragon Fafnir in epic combat"
    u5  ;; max difficulty
    u5  ;; 5% rarity
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (ok u1)
;; Player receives: 505 HOLO tokens (100×5 + 5×10/100)
```

### 3. Community Verification
```clarity
;; User 1 votes to verify
(contract-call? .holo-achievement vote-verification u1 true)
;; Earns: 10 HOLO tokens

;; User 2-5 vote (need 5 total)
(contract-call? .holo-achievement vote-verification u1 true)
```

### 4. Finalize Verification
```clarity
;; After 5+ votes with 70%+ positive
(contract-call? .holo-achievement finalize-verification u1)
;; Achievement owner receives: 500 HOLO token bonus
```

### 5. Query Achievement
```clarity
(contract-call? .holo-achievement get-achievement u1)
;; Returns achievement details including verification status
```

## Error Codes

- `u100`: Owner only action
- `u101`: Not found
- `u102`: Already exists
- `u103`: Unauthorized
- `u104`: Invalid verification
- `u105`: Insufficient balance

## Token Economics

### Initial Supply
- 1,000,000,000 (1 billion) HOLO tokens

### Earning HOLO Tokens

1. **Achievement Rewards** (automatic on mint):
   - Difficulty 1: 100-109 tokens
   - Difficulty 2: 200-209 tokens
   - Difficulty 3: 300-309 tokens
   - Difficulty 4: 400-409 tokens
   - Difficulty 5: 500-509 tokens
   - *+10% of rarity value added*

2. **Verification Voting**: 10 tokens per vote

3. **Verification Bonus**: 500 tokens when achievement is verified

## Security Features

- **Studio Authorization**: Only registered studios can mint
- **One Vote Per User**: Prevents vote manipulation
- **Verification Threshold**: Requires community consensus
- **Owner Validation**: NFT transfers require ownership proof

## Integration Guide

### For Game Studios

1. Contact contract owner for studio registration
2. Integrate SDK to call `mint-achievement` when conditions met
3. Define difficulty (1-5) and rarity (1-100) for each achievement
4. Submit achievement mints with player's Stacks address

### For Players

1. Earn achievements by completing in-game objectives
2. Receive achievement NFT and HOLO tokens automatically
3. Participate in verification voting to earn additional tokens
4. Trade achievements or use them across partner games

## Future Extensions

- Oracle verification (Tier 3)
- Achievement marketplace
- Cross-game achievement requirements
- Achievement burning/upgrading mechanisms
- Governance features for HOLO token holders
- Time-gating and anti-fraud mechanisms
- Insurance pool functionality

## Deployment

1. Deploy contract to Stacks blockchain
2. Contract deployer becomes owner
3. Register initial game studios
4. Studios begin minting achievements

## License

This smart contract is provided as-is for the HoloAchievement protocol.
