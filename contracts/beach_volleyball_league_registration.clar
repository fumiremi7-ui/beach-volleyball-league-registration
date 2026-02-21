;; title: beach_volleyball_league_registration
;; version: 1.0.0
;; summary: Smart contract for Beach Volleyball League Registration

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-REGISTERED u409)
(define-constant ERR-INVALID-TEAM u400)
(define-constant ERR-LEAGUE-FULL u503)
(define-constant MAX-TEAMS u100)

(define-data-var league-owner principal tx-sender)
(define-data-var registration-deadline uint u0)
(define-data-var current-season uint u1)

(define-map players
  { player-id: principal }
  { team-name: (string-ascii 64), skill-level: uint, registration-block: uint }
)

(define-map teams
  { team-name: (string-ascii 64) }
  { captain: principal, member-count: uint, wins: uint, losses: uint }
)

(define-map team-rosters
  { team-name: (string-ascii 64), member-index: uint }
  { member: principal }
)

(define-read-only (get-player-info (player-id principal))
  (map-get? players { player-id: player-id })
)

(define-read-only (get-team-stats (team-name (string-ascii 64)))
  (map-get? teams { team-name: team-name })
)

(define-read-only (is-player-registered (player-id principal))
  (is-some (map-get? players { player-id: player-id }))
)

(define-public (register-player (team-name (string-ascii 64)) (skill-level uint))
  (let (
    (player-id tx-sender)
    (current-block burn-block-height)
  )
    (if (> current-block (var-get registration-deadline))
      (err u403)
      (if (is-some (map-get? players { player-id: player-id }))
        (err ERR-ALREADY-REGISTERED)
        (if (is-none (map-get? teams { team-name: team-name }))
          (err ERR-INVALID-TEAM)
          (begin
            (map-set players
              { player-id: player-id }
              { team-name: team-name, skill-level: skill-level, registration-block: current-block }
            )
            (ok true)
          )
        )
      )
    )
  )
)

(define-public (create-team (team-name (string-ascii 64)))
  (let (
    (captain tx-sender)
    (team-count u0)
  )
    (if (is-some (map-get? teams { team-name: team-name }))
      (err ERR-ALREADY-REGISTERED)
      (begin
        (map-set teams
          { team-name: team-name }
          { captain: captain, member-count: u1, wins: u0, losses: u0 }
        )
        (map-set team-rosters
          { team-name: team-name, member-index: u0 }
          { member: captain }
        )
        (ok true)
      )
    )
  )
)

(define-public (record-match-result (winning-team (string-ascii 64)) (losing-team (string-ascii 64)))
  (if (not (is-eq tx-sender (var-get league-owner)))
    (err ERR-UNAUTHORIZED)
    (let (
      (winner (map-get? teams { team-name: winning-team }))
      (loser (map-get? teams { team-name: losing-team }))
    )
      (if (or (is-none winner) (is-none loser))
        (err ERR-NOT-FOUND)
        (begin
          (map-set teams
            { team-name: winning-team }
            { captain: (get captain (unwrap-panic winner)), member-count: (get member-count (unwrap-panic winner)), wins: (+ (get wins (unwrap-panic winner)) u1), losses: (get losses (unwrap-panic winner)) }
          )
          (map-set teams
            { team-name: losing-team }
            { captain: (get captain (unwrap-panic loser)), member-count: (get member-count (unwrap-panic loser)), wins: (get wins (unwrap-panic loser)), losses: (+ (get losses (unwrap-panic loser)) u1) }
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (set-registration-deadline (new-deadline uint))
  (if (not (is-eq tx-sender (var-get league-owner)))
    (err ERR-UNAUTHORIZED)
    (begin
      (var-set registration-deadline new-deadline)
      (ok true)
    )
  )
)
