;; HoloAchievement - Cross-Game Achievement Verification Protocol
;; A universal achievement layer for portable gaming accomplishments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-verification (err u104))
(define-constant err-insufficient-balance (err u105))

;; Data Variables
(define-data-var achievement-nonce uint u0)
(define-data-var total-holo-supply uint u1000000000) ;; 1 billion HOLO tokens

;; Achievement NFT Definition
(define-non-fungible-token achievement-nft uint)

;; Fungible Token - HOLO Token
(define-fungible-token holo-token)

;; Data Maps
(define-map achievements
    uint
    {
        game-id: (string-ascii 64),
        achievement-name: (string-ascii 128),
        description: (string-ascii 256),
        difficulty: uint, ;; 1-5 scale
        rarity: uint, ;; percentage, 1-100
        owner: principal,
        timestamp: uint,
        verified: bool,
        verification-tier: uint ;; 1=automated, 2=community, 3=oracle
    }
)

(define-map game-studios
    (string-ascii 64) ;; game-id
    {
        studio-address: principal,
        name: (string-ascii 128),
        active: bool
    }
)

(define-map verification-votes
    {achievement-id: uint, verifier: principal}
    {vote: bool, timestamp: uint}
)

(define-map achievement-verification-count
    uint
    {positive-votes: uint, negative-votes: uint}
)

(define-map user-holo-balance
    principal
    uint
)

;; Private Functions
(define-private (calculate-reward (difficulty uint) (rarity uint))
    (let
        (
            (base-reward u100)
            (difficulty-multiplier difficulty)
            (rarity-bonus (/ (* rarity u10) u100))
        )
        (+ (* base-reward difficulty-multiplier) rarity-bonus)
    )
)

;; Public Functions

;; Register a game studio
(define-public (register-game-studio (game-id (string-ascii 64)) (name (string-ascii 128)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set game-studios game-id
            {
                studio-address: tx-sender,
                name: name,
                active: true
            }
        ))
    )
)

;; Mint Achievement NFT
(define-public (mint-achievement
    (game-id (string-ascii 64))
    (achievement-name (string-ascii 128))
    (description (string-ascii 256))
    (difficulty uint)
    (rarity uint)
    (recipient principal))
    (let
        (
            (achievement-id (+ (var-get achievement-nonce) u1))
            (game-studio (map-get? game-studios game-id))
        )
        ;; Verify game studio is registered
        (asserts! (is-some game-studio) err-unauthorized)
        (asserts! (get active (unwrap! game-studio err-not-found)) err-unauthorized)
        
        ;; Mint NFT
        (try! (nft-mint? achievement-nft achievement-id recipient))
        
        ;; Store achievement data
        (map-set achievements achievement-id
            {
                game-id: game-id,
                achievement-name: achievement-name,
                description: description,
                difficulty: difficulty,
                rarity: rarity,
                owner: recipient,
                timestamp: block-height,
                verified: false,
                verification-tier: u1
            }
        )
        
        ;; Initialize verification count
        (map-set achievement-verification-count achievement-id
            {positive-votes: u0, negative-votes: u0}
        )
        
        ;; Update nonce
        (var-set achievement-nonce achievement-id)
        
        ;; Calculate and mint HOLO token reward
        (let
            (
                (reward (calculate-reward difficulty rarity))
            )
            (try! (ft-mint? holo-token reward recipient))
        )
        
        (ok achievement-id)
    )
)

;; Community Verification Vote
(define-public (vote-verification (achievement-id uint) (vote bool))
    (let
        (
            (achievement (map-get? achievements achievement-id))
            (existing-vote (map-get? verification-votes {achievement-id: achievement-id, verifier: tx-sender}))
            (vote-count (default-to {positive-votes: u0, negative-votes: u0} 
                (map-get? achievement-verification-count achievement-id)))
        )
        ;; Check achievement exists
        (asserts! (is-some achievement) err-not-found)
        
        ;; Check voter hasn't already voted
        (asserts! (is-none existing-vote) err-already-exists)
        
        ;; Record vote
        (map-set verification-votes 
            {achievement-id: achievement-id, verifier: tx-sender}
            {vote: vote, timestamp: block-height}
        )
        
        ;; Update vote count
        (if vote
            (map-set achievement-verification-count achievement-id
                {
                    positive-votes: (+ (get positive-votes vote-count) u1),
                    negative-votes: (get negative-votes vote-count)
                }
            )
            (map-set achievement-verification-count achievement-id
                {
                    positive-votes: (get positive-votes vote-count),
                    negative-votes: (+ (get negative-votes vote-count) u1)
                }
            )
        )
        
        ;; Reward voter with HOLO tokens
        (try! (ft-mint? holo-token u10 tx-sender))
        
        (ok true)
    )
)

;; Finalize Verification (requires sufficient votes)
(define-public (finalize-verification (achievement-id uint))
    (let
        (
            (achievement (unwrap! (map-get? achievements achievement-id) err-not-found))
            (vote-count (unwrap! (map-get? achievement-verification-count achievement-id) err-not-found))
            (positive (get positive-votes vote-count))
            (negative (get negative-votes vote-count))
            (total-votes (+ positive negative))
        )
        ;; Require minimum 5 votes and 70% positive
        (asserts! (>= total-votes u5) err-invalid-verification)
        (asserts! (>= (* positive u100) (* total-votes u70)) err-invalid-verification)
        
        ;; Update achievement as verified
        (map-set achievements achievement-id
            (merge achievement {verified: true, verification-tier: u2})
        )
        
        ;; Bonus reward for verified achievement
        (try! (ft-mint? holo-token u500 (get owner achievement)))
        
        (ok true)
    )
)

;; Transfer Achievement NFT
(define-public (transfer-achievement (achievement-id uint) (sender principal) (recipient principal))
    (let
        (
            (achievement (unwrap! (map-get? achievements achievement-id) err-not-found))
        )
        (asserts! (is-eq tx-sender sender) err-unauthorized)
        (try! (nft-transfer? achievement-nft achievement-id sender recipient))
        
        ;; Update achievement owner
        (map-set achievements achievement-id
            (merge achievement {owner: recipient})
        )
        
        (ok true)
    )
)

;; Transfer HOLO Tokens
(define-public (transfer-holo (amount uint) (recipient principal))
    (begin
        (asserts! (>= (ft-get-balance holo-token tx-sender) amount) err-insufficient-balance)
        (try! (ft-transfer? holo-token amount tx-sender recipient))
        (ok true)
    )
)

;; Read-only Functions

;; Get achievement details
(define-read-only (get-achievement (achievement-id uint))
    (map-get? achievements achievement-id)
)

;; Get verification vote count
(define-read-only (get-verification-count (achievement-id uint))
    (map-get? achievement-verification-count achievement-id)
)

;; Get user's vote on achievement
(define-read-only (get-user-vote (achievement-id uint) (verifier principal))
    (map-get? verification-votes {achievement-id: achievement-id, verifier: verifier})
)

;; Get game studio info
(define-read-only (get-game-studio (game-id (string-ascii 64)))
    (map-get? game-studios game-id)
)

;; Get HOLO token balance
(define-read-only (get-holo-balance (account principal))
    (ok (ft-get-balance holo-token account))
)

;; Get achievement NFT owner
(define-read-only (get-nft-owner (achievement-id uint))
    (ok (nft-get-owner? achievement-nft achievement-id))
)

;; Get total achievements minted
(define-read-only (get-total-achievements)
    (ok (var-get achievement-nonce))
)
