;; Tokenized Inter-School Sports Leagues
;; A decentralized sports league management system with token-based rewards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-school-not-found (err u102))
(define-constant err-team-not-found (err u103))
(define-constant err-player-not-found (err u104))
(define-constant err-match-not-found (err u105))
(define-constant err-invalid-score (err u106))
(define-constant err-match-already-validated (err u107))
(define-constant err-insufficient-balance (err u108))
(define-constant err-school-exists (err u109))
(define-constant err-team-exists (err u110))
(define-constant err-player-exists (err u111))
(define-constant err-invalid-fair-play-rating (err u112))
(define-constant err-season-not-active (err u113))
(define-constant err-not-official (err u114))

;; Token reward constants
(define-constant win-tokens u300)
(define-constant draw-tokens u150)
(define-constant participation-tokens u50)
(define-constant excellent-conduct-bonus u100)
(define-constant good-conduct-bonus u50)
(define-constant average-conduct-bonus u25)
(define-constant goal-token-reward u10)
(define-constant assist-token-reward u5)
(define-constant clean-sheet-reward u30)
(define-constant player-of-match-reward u50)

;; Data Variables
(define-data-var season-counter uint u0)
(define-data-var match-counter uint u0)
(define-data-var team-counter uint u0)
(define-data-var current-season-id uint u0)
(define-data-var season-active bool false)

;; Data Maps

;; School registry with token balances
(define-map schools
    principal
    {
        name: (string-ascii 100),
        registered-at: uint,
        token-balance: uint,
        total-teams: uint,
        total-wins: uint,
        total-losses: uint,
        total-draws: uint,
        fair-play-score: uint
    }
)

;; Team registry
(define-map teams
    uint
    {
        team-id: uint,
        school: principal,
        sport-type: (string-ascii 50),
        team-name: (string-ascii 100),
        matches-played: uint,
        matches-won: uint,
        matches-lost: uint,
        matches-drawn: uint,
        goals-scored: uint,
        goals-conceded: uint,
        points: uint,
        active: bool
    }
)

;; Player registry
(define-map players
    { school: principal, player-id: uint }
    {
        player-name: (string-ascii 100),
        team-id: uint,
        matches-played: uint,
        goals-scored: uint,
        assists: uint,
        player-of-match-awards: uint,
        tokens-earned: uint,
        fair-play-rating: uint
    }
)

;; Match records
(define-map matches
    uint
    {
        match-id: uint,
        season-id: uint,
        home-team: uint,
        away-team: uint,
        home-score: uint,
        away-score: uint,
        match-date: uint,
        validated: bool,
        fair-play-home: uint,
        fair-play-away: uint,
        rewards-distributed: bool
    }
)

;; Season tracking
(define-map seasons
    uint
    {
        season-id: uint,
        start-block: uint,
        end-block: uint,
        participating-schools: uint,
        total-matches: uint,
        champion-school: (optional principal),
        active: bool
    }
)

;; League officials authorization
(define-map league-officials principal bool)

;; School to team ID mapping
(define-map school-teams { school: principal, index: uint } uint)

;; Player counter per school
(define-map school-player-count principal uint)

;; Administrative Functions

;; Register a new school in the league
(define-public (register-school (school principal) (name (string-ascii 100)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? schools school)) err-school-exists)
        (ok (map-set schools school {
            name: name,
            registered-at: stacks-block-height,
            token-balance: u0,
            total-teams: u0,
            total-wins: u0,
            total-losses: u0,
            total-draws: u0,
            fair-play-score: u100
        }))
    )
)

;; Add authorized league official
(define-public (add-league-official (official principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set league-officials official true))
    )
)

;; Remove league official
(define-public (remove-league-official (official principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete league-officials official))
    )
)

;; Create a new season
(define-public (create-season (duration-blocks uint))
    (let
        (
            (new-season-id (+ (var-get season-counter) u1))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set seasons new-season-id {
            season-id: new-season-id,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height duration-blocks),
            participating-schools: u0,
            total-matches: u0,
            champion-school: none,
            active: true
        })
        (var-set season-counter new-season-id)
        (var-set current-season-id new-season-id)
        (var-set season-active true)
        (ok new-season-id)
    )
)

;; Team Operations

;; Register a new team under a school
(define-public (register-team (sport-type (string-ascii 50)) (team-name (string-ascii 100)))
    (let
        (
            (school tx-sender)
            (school-data (unwrap! (map-get? schools school) err-school-not-found))
            (new-team-id (+ (var-get team-counter) u1))
            (team-index (get total-teams school-data))
        )
        (asserts! (var-get season-active) err-season-not-active)
        (map-set teams new-team-id {
            team-id: new-team-id,
            school: school,
            sport-type: sport-type,
            team-name: team-name,
            matches-played: u0,
            matches-won: u0,
            matches-lost: u0,
            matches-drawn: u0,
            goals-scored: u0,
            goals-conceded: u0,
            points: u0,
            active: true
        })
        (map-set school-teams { school: school, index: team-index } new-team-id)
        (map-set schools school (merge school-data { total-teams: (+ team-index u1) }))
        (var-set team-counter new-team-id)
        (ok new-team-id)
    )
)

;; Add player to team roster
(define-public (add-player-to-roster (team-id uint) (player-name (string-ascii 100)))
    (let
        (
            (school tx-sender)
            (team-data (unwrap! (map-get? teams team-id) err-team-not-found))
            (player-count (default-to u0 (map-get? school-player-count school)))
            (new-player-id (+ player-count u1))
        )
        (asserts! (is-eq (get school team-data) school) err-not-authorized)
        (asserts! (is-none (map-get? players { school: school, player-id: new-player-id })) err-player-exists)
        (map-set players { school: school, player-id: new-player-id } {
            player-name: player-name,
            team-id: team-id,
            matches-played: u0,
            goals-scored: u0,
            assists: u0,
            player-of-match-awards: u0,
            tokens-earned: u0,
            fair-play-rating: u100
        })
        (map-set school-player-count school new-player-id)
        (ok new-player-id)
    )
)

;; Match Management

;; Schedule a new match
(define-public (schedule-match (home-team uint) (away-team uint) (match-date uint))
    (let
        (
            (new-match-id (+ (var-get match-counter) u1))
            (season-id (var-get current-season-id))
        )
        (asserts! (is-some (map-get? teams home-team)) err-team-not-found)
        (asserts! (is-some (map-get? teams away-team)) err-team-not-found)
        (asserts! (var-get season-active) err-season-not-active)
        (map-set matches new-match-id {
            match-id: new-match-id,
            season-id: season-id,
            home-team: home-team,
            away-team: away-team,
            home-score: u0,
            away-score: u0,
            match-date: match-date,
            validated: false,
            fair-play-home: u0,
            fair-play-away: u0,
            rewards-distributed: false
        })
        (var-set match-counter new-match-id)
        (ok new-match-id)
    )
)

;; Record match result
(define-public (record-match-result (match-id uint) (home-score uint) (away-score uint))
    (let
        (
            (match-data (unwrap! (map-get? matches match-id) err-match-not-found))
            (official-check (default-to false (map-get? league-officials tx-sender)))
        )
        (asserts! official-check err-not-official)
        (asserts! (not (get validated match-data)) err-match-already-validated)
        (ok (map-set matches match-id (merge match-data {
            home-score: home-score,
            away-score: away-score
        })))
    )
)

;; Rate fair play for both teams
(define-public (rate-fair-play (match-id uint) (home-rating uint) (away-rating uint))
    (let
        (
            (match-data (unwrap! (map-get? matches match-id) err-match-not-found))
            (official-check (default-to false (map-get? league-officials tx-sender)))
        )
        (asserts! official-check err-not-official)
        (asserts! (<= home-rating u4) err-invalid-fair-play-rating)
        (asserts! (<= away-rating u4) err-invalid-fair-play-rating)
        (ok (map-set matches match-id (merge match-data {
            fair-play-home: home-rating,
            fair-play-away: away-rating
        })))
    )
)

;; Validate match and trigger rewards
(define-public (validate-match (match-id uint))
    (let
        (
            (match-data (unwrap! (map-get? matches match-id) err-match-not-found))
            (official-check (default-to false (map-get? league-officials tx-sender)))
            (home-team-data (unwrap! (map-get? teams (get home-team match-data)) err-team-not-found))
            (away-team-data (unwrap! (map-get? teams (get away-team match-data)) err-team-not-found))
            (home-school (get school home-team-data))
            (away-school (get school away-team-data))
            (home-score (get home-score match-data))
            (away-score (get away-score match-data))
        )
        (asserts! official-check err-not-official)
        (asserts! (not (get validated match-data)) err-match-already-validated)
        
        ;; Update match as validated
        (map-set matches match-id (merge match-data { validated: true }))
        
        ;; Update team statistics
        (try! (update-team-stats (get home-team match-data) home-score away-score true))
        (try! (update-team-stats (get away-team match-data) away-score home-score false))
        
        ;; Distribute rewards
        (try! (distribute-match-rewards match-id home-school away-school home-score away-score 
                                        (get fair-play-home match-data) (get fair-play-away match-data)))
        
        (ok true)
    )
)

;; Helper function to update team statistics
(define-private (update-team-stats (team-id uint) (goals-for uint) (goals-against uint) (is-home bool))
    (let
        (
            (team-data (unwrap! (map-get? teams team-id) err-team-not-found))
            (result (if (> goals-for goals-against) u1
                       (if (< goals-for goals-against) u2 u3)))
        )
        (map-set teams team-id (merge team-data {
            matches-played: (+ (get matches-played team-data) u1),
            matches-won: (if (is-eq result u1) (+ (get matches-won team-data) u1) (get matches-won team-data)),
            matches-lost: (if (is-eq result u2) (+ (get matches-lost team-data) u1) (get matches-lost team-data)),
            matches-drawn: (if (is-eq result u3) (+ (get matches-drawn team-data) u1) (get matches-drawn team-data)),
            goals-scored: (+ (get goals-scored team-data) goals-for),
            goals-conceded: (+ (get goals-conceded team-data) goals-against),
            points: (+ (get points team-data) (if (is-eq result u1) u3 (if (is-eq result u3) u1 u0)))
        }))
        (ok true)
    )
)

;; Distribute match rewards to schools
(define-private (distribute-match-rewards (match-id uint) (home-school principal) (away-school principal) 
                                         (home-score uint) (away-score uint) (home-fp uint) (away-fp uint))
    (let
        (
            (home-school-data (unwrap! (map-get? schools home-school) err-school-not-found))
            (away-school-data (unwrap! (map-get? schools away-school) err-school-not-found))
            (home-tokens (calculate-match-tokens home-score away-score home-fp true))
            (away-tokens (calculate-match-tokens away-score home-score away-fp false))
        )
        ;; Update home school
        (map-set schools home-school (merge home-school-data {
            token-balance: (+ (get token-balance home-school-data) home-tokens),
            total-wins: (if (> home-score away-score) (+ (get total-wins home-school-data) u1) (get total-wins home-school-data)),
            total-losses: (if (< home-score away-score) (+ (get total-losses home-school-data) u1) (get total-losses home-school-data)),
            total-draws: (if (is-eq home-score away-score) (+ (get total-draws home-school-data) u1) (get total-draws home-school-data))
        }))
        
        ;; Update away school
        (map-set schools away-school (merge away-school-data {
            token-balance: (+ (get token-balance away-school-data) away-tokens),
            total-wins: (if (> away-score home-score) (+ (get total-wins away-school-data) u1) (get total-wins away-school-data)),
            total-losses: (if (< away-score home-score) (+ (get total-losses away-school-data) u1) (get total-losses away-school-data)),
            total-draws: (if (is-eq away-score home-score) (+ (get total-draws away-school-data) u1) (get total-draws away-school-data))
        }))
        
        (ok true)
    )
)

;; Calculate tokens based on match result and fair play
(define-private (calculate-match-tokens (goals-for uint) (goals-against uint) (fair-play uint) (is-home bool))
    (let
        (
            (result-tokens (if (> goals-for goals-against) win-tokens
                              (if (< goals-for goals-against) participation-tokens draw-tokens)))
            (fair-play-bonus (if (is-eq fair-play u4) excellent-conduct-bonus
                                (if (is-eq fair-play u3) good-conduct-bonus
                                   (if (is-eq fair-play u2) average-conduct-bonus u0))))
        )
        (+ result-tokens fair-play-bonus)
    )
)

;; Update player statistics
(define-public (update-player-stats (school principal) (player-id uint) (goals uint) (assists uint) (player-of-match bool))
    (let
        (
            (player-data (unwrap! (map-get? players { school: school, player-id: player-id }) err-player-not-found))
            (official-check (default-to false (map-get? league-officials tx-sender)))
            (tokens-from-goals (* goals goal-token-reward))
            (tokens-from-assists (* assists assist-token-reward))
            (potm-tokens (if player-of-match player-of-match-reward u0))
            (total-new-tokens (+ tokens-from-goals (+ tokens-from-assists potm-tokens)))
        )
        (asserts! official-check err-not-official)
        (map-set players { school: school, player-id: player-id } (merge player-data {
            matches-played: (+ (get matches-played player-data) u1),
            goals-scored: (+ (get goals-scored player-data) goals),
            assists: (+ (get assists player-data) assists),
            player-of-match-awards: (if player-of-match (+ (get player-of-match-awards player-data) u1) 
                                       (get player-of-match-awards player-data)),
            tokens-earned: (+ (get tokens-earned player-data) total-new-tokens)
        }))
        (ok total-new-tokens)
    )
)

;; Token Operations

;; Transfer tokens between schools
(define-public (transfer-tokens (recipient principal) (amount uint))
    (let
        (
            (sender tx-sender)
            (sender-data (unwrap! (map-get? schools sender) err-school-not-found))
            (recipient-data (unwrap! (map-get? schools recipient) err-school-not-found))
            (sender-balance (get token-balance sender-data))
        )
        (asserts! (>= sender-balance amount) err-insufficient-balance)
        (map-set schools sender (merge sender-data { 
            token-balance: (- sender-balance amount) 
        }))
        (map-set schools recipient (merge recipient-data { 
            token-balance: (+ (get token-balance recipient-data) amount) 
        }))
        (ok true)
    )
)

;; Redeem tokens for benefits
(define-public (redeem-tokens (amount uint))
    (let
        (
            (school tx-sender)
            (school-data (unwrap! (map-get? schools school) err-school-not-found))
            (balance (get token-balance school-data))
        )
        (asserts! (>= balance amount) err-insufficient-balance)
        (map-set schools school (merge school-data {
            token-balance: (- balance amount)
        }))
        (ok true)
    )
)

;; Read-only Functions

;; Get school information
(define-read-only (get-school-info (school principal))
    (ok (map-get? schools school))
)

;; Get school token balance
(define-read-only (get-school-balance (school principal))
    (ok (get token-balance (unwrap! (map-get? schools school) err-school-not-found)))
)

;; Get team information
(define-read-only (get-team-info (team-id uint))
    (ok (map-get? teams team-id))
)

;; Get player information
(define-read-only (get-player-info (school principal) (player-id uint))
    (ok (map-get? players { school: school, player-id: player-id }))
)

;; Get match information
(define-read-only (get-match-info (match-id uint))
    (ok (map-get? matches match-id))
)

;; Get season information
(define-read-only (get-season-info (season-id uint))
    (ok (map-get? seasons season-id))
)

;; Get current season ID
(define-read-only (get-current-season)
    (ok (var-get current-season-id))
)

;; Check if season is active
(define-read-only (is-season-active)
    (ok (var-get season-active))
)

;; Check if address is league official
(define-read-only (is-league-official (address principal))
    (ok (default-to false (map-get? league-officials address)))
)

;; Get total teams count
(define-read-only (get-total-teams)
    (ok (var-get team-counter))
)

;; Get total matches count
(define-read-only (get-total-matches)
    (ok (var-get match-counter))
)

;; title: sports-league
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

