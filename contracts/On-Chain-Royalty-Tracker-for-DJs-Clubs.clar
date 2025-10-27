(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-INVALID-ROYALTY-RATE (err u105))
(define-constant ERR-CLUB-NOT-REGISTERED (err u106))
(define-constant ERR-ARTIST-NOT-REGISTERED (err u107))
(define-constant ERR-SONG-NOT-REGISTERED (err u108))
(define-constant ERR-INVALID-SPLIT (err u109))
(define-constant ERR-TOO-MANY-COLLABORATORS (err u110))

(define-constant CONTRACT-OWNER tx-sender)
(define-constant MAX-ROYALTY-RATE u10000)
(define-constant MIN-ROYALTY-RATE u100)

(define-data-var total-artists uint u0)
(define-data-var total-clubs uint u0)
(define-data-var total-songs uint u0)
(define-data-var total-plays uint u0)
(define-data-var contract-balance uint u0)

(define-map artists
  principal
  {
    name: (string-ascii 50),
    registered-at: uint,
    total-earnings: uint,
    song-count: uint
  }
)

(define-map clubs
  principal
  {
    name: (string-ascii 50),
    location: (string-ascii 100),
    registered-at: uint,
    total-payments: uint,
    play-count: uint
  }
)

(define-map songs
  uint
  {
    title: (string-ascii 100),
    artist: principal,
    royalty-rate: uint,
    created-at: uint,
    play-count: uint,
    total-earned: uint
  }
)

(define-map song-plays
  {song-id: uint, club: principal, play-id: uint}
  {
    played-at: uint,
    royalty-paid: uint,
    verified: bool
  }
)

(define-map artist-songs
  {artist: principal, song-index: uint}
  uint
)

(define-map club-balances
  principal
  uint
)

(define-map pending-royalties
  {artist: principal, song-id: uint}
  uint
)

(define-map song-collaborators
  {song-id: uint, collaborator-index: uint}
  {
    artist: principal,
    split-percentage: uint
  }
)

(define-map song-collaborator-count
  uint
  uint
)

(define-public (register-artist (name (string-ascii 50)))
  (let ((caller tx-sender))
    (asserts! (is-none (map-get? artists caller)) ERR-ALREADY-EXISTS)
    (map-set artists caller {
      name: name,
      registered-at: stacks-block-height,
      total-earnings: u0,
      song-count: u0
    })
    (var-set total-artists (+ (var-get total-artists) u1))
    (ok true)
  )
)

(define-public (register-club (name (string-ascii 50)) (location (string-ascii 100)))
  (let ((caller tx-sender))
    (asserts! (is-none (map-get? clubs caller)) ERR-ALREADY-EXISTS)
    (map-set clubs caller {
      name: name,
      location: location,
      registered-at: stacks-block-height,
      total-payments: u0,
      play-count: u0
    })
    (var-set total-clubs (+ (var-get total-clubs) u1))
    (ok true)
  )
)

(define-public (register-song (title (string-ascii 100)) (royalty-rate uint))
  (let (
    (caller tx-sender)
    (song-id (+ (var-get total-songs) u1))
    (artist-info (unwrap! (map-get? artists caller) ERR-ARTIST-NOT-REGISTERED))
  )
    (asserts! (and (>= royalty-rate MIN-ROYALTY-RATE) (<= royalty-rate MAX-ROYALTY-RATE)) ERR-INVALID-ROYALTY-RATE)
    (map-set songs song-id {
      title: title,
      artist: caller,
      royalty-rate: royalty-rate,
      created-at: stacks-block-height,
      play-count: u0,
      total-earned: u0
    })
    (map-set artist-songs {artist: caller, song-index: (get song-count artist-info)} song-id)
    (map-set artists caller (merge artist-info {song-count: (+ (get song-count artist-info) u1)}))
    (var-set total-songs song-id)
    (ok song-id)
  )
)

(define-public (register-collaborative-song 
  (title (string-ascii 100)) 
  (royalty-rate uint)
  (collaborators (list 5 {artist: principal, split: uint}))
)
  (let (
    (caller tx-sender)
    (song-id (+ (var-get total-songs) u1))
    (artist-info (unwrap! (map-get? artists caller) ERR-ARTIST-NOT-REGISTERED))
    (total-split (fold calculate-total-split collaborators u0))
  )
    (asserts! (and (>= royalty-rate MIN-ROYALTY-RATE) (<= royalty-rate MAX-ROYALTY-RATE)) ERR-INVALID-ROYALTY-RATE)
    (asserts! (is-eq total-split u10000) ERR-INVALID-SPLIT)
    (asserts! (<= (len collaborators) u5) ERR-TOO-MANY-COLLABORATORS)
    (asserts! (is-ok (fold verify-collaborator collaborators (ok true))) ERR-ARTIST-NOT-REGISTERED)
    
    (map-set songs song-id {
      title: title,
      artist: caller,
      royalty-rate: royalty-rate,
      created-at: stacks-block-height,
      play-count: u0,
      total-earned: u0
    })
    
    (map-set artist-songs {artist: caller, song-index: (get song-count artist-info)} song-id)
    (map-set artists caller (merge artist-info {song-count: (+ (get song-count artist-info) u1)}))
    (map-set song-collaborator-count song-id (len collaborators))
    (fold store-collaborator collaborators {song-id: song-id, index: u0})
    (var-set total-songs song-id)
    (ok song-id)
  )
)

(define-private (calculate-total-split (collab {artist: principal, split: uint}) (acc uint))
  (+ acc (get split collab))
)

(define-private (verify-collaborator (collab {artist: principal, split: uint}) (prev (response bool uint)))
  (match prev
    success (if (is-some (map-get? artists (get artist collab)))
              (ok true)
              ERR-ARTIST-NOT-REGISTERED)
    error (err error)
  )
)

(define-private (store-collaborator 
  (collab {artist: principal, split: uint}) 
  (state {song-id: uint, index: uint})
)
  (begin
    (map-set song-collaborators 
      {song-id: (get song-id state), collaborator-index: (get index state)}
      {artist: (get artist collab), split-percentage: (get split collab)}
    )
    {song-id: (get song-id state), index: (+ (get index state) u1)}
  )
)

(define-public (deposit-funds (amount uint))
  (let ((caller tx-sender))
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    (map-set club-balances caller (+ (default-to u0 (map-get? club-balances caller)) amount))
    (var-set contract-balance (+ (var-get contract-balance) amount))
    (ok true)
  )
)

(define-public (log-song-play (song-id uint))
  (let (
    (caller tx-sender)
    (song-info (unwrap! (map-get? songs song-id) ERR-SONG-NOT-REGISTERED))
    (club-info (unwrap! (map-get? clubs caller) ERR-CLUB-NOT-REGISTERED))
    (club-balance (default-to u0 (map-get? club-balances caller)))
    (royalty-amount (/ (* u1000000 (get royalty-rate song-info)) MAX-ROYALTY-RATE))
    (play-id (+ (var-get total-plays) u1))
    (collab-count (default-to u0 (map-get? song-collaborator-count song-id)))
  )
    (asserts! (>= club-balance royalty-amount) ERR-INSUFFICIENT-BALANCE)
    
    (map-set song-plays
      {song-id: song-id, club: caller, play-id: play-id}
      {
        played-at: stacks-block-height,
        royalty-paid: royalty-amount,
        verified: true
      }
    )
    
    (map-set songs song-id (merge song-info {
      play-count: (+ (get play-count song-info) u1),
      total-earned: (+ (get total-earned song-info) royalty-amount)
    }))
    
    (map-set clubs caller (merge club-info {
      total-payments: (+ (get total-payments club-info) royalty-amount),
      play-count: (+ (get play-count club-info) u1)
    }))
    
    (map-set club-balances caller (- club-balance royalty-amount))
    
    (if (> collab-count u0)
      (begin
        (try! (distribute-royalties-to-collaborators song-id royalty-amount collab-count))
        (ok play-id)
      )
      (let ((artist (get artist song-info)))
        (let ((artist-info (unwrap! (map-get? artists artist) ERR-ARTIST-NOT-REGISTERED)))
          (map-set artists artist (merge artist-info {
            total-earnings: (+ (get total-earnings artist-info) royalty-amount)
          }))
          (try! (as-contract (stx-transfer? royalty-amount tx-sender artist)))
          (var-set total-plays play-id)
          (var-set contract-balance (- (var-get contract-balance) royalty-amount))
          (ok play-id)
        )
      )
    )
  )
)

(define-private (distribute-royalties-to-collaborators (song-id uint) (total-royalty uint) (collab-count uint))
  (begin
    (if (> collab-count u0)
      (unwrap! (pay-collaborator song-id total-royalty u0) (err u0))
      true
    )
    (if (> collab-count u1)
      (unwrap! (pay-collaborator song-id total-royalty u1) (err u0))
      true
    )
    (if (> collab-count u2)
      (unwrap! (pay-collaborator song-id total-royalty u2) (err u0))
      true
    )
    (if (> collab-count u3)
      (unwrap! (pay-collaborator song-id total-royalty u3) (err u0))
      true
    )
    (if (> collab-count u4)
      (unwrap! (pay-collaborator song-id total-royalty u4) (err u0))
      true
    )
    (var-set total-plays (+ (var-get total-plays) u1))
    (var-set contract-balance (- (var-get contract-balance) total-royalty))
    (ok true)
  )
)

(define-private (pay-collaborator (song-id uint) (total-royalty uint) (index uint))
  (let (
    (collab-info (unwrap! (map-get? song-collaborators {song-id: song-id, collaborator-index: index}) ERR-NOT-FOUND))
    (collab-artist (get artist collab-info))
    (split-pct (get split-percentage collab-info))
    (payment-amount (/ (* total-royalty split-pct) u10000))
    (artist-info (unwrap! (map-get? artists collab-artist) ERR-ARTIST-NOT-REGISTERED))
  )
    (map-set artists collab-artist (merge artist-info {
      total-earnings: (+ (get total-earnings artist-info) payment-amount)
    }))
    (as-contract (stx-transfer? payment-amount tx-sender collab-artist))
  )
)

(define-public (batch-log-plays (song-ids (list 10 uint)))
  (let ((caller tx-sender))
    (asserts! (is-some (map-get? clubs caller)) ERR-CLUB-NOT-REGISTERED)
    (fold process-play-log song-ids (ok (list)))
  )
)

(define-private (process-play-log (song-id uint) (prev-result (response (list 10 uint) uint)))
  (match prev-result
    success-list (match (log-song-play song-id)
      play-id (ok (unwrap-panic (as-max-len? (append success-list play-id) u10)))
      error-val (err error-val)
    )
    error-val (err error-val)
  )
)

(define-public (withdraw-club-balance (amount uint))
  (let (
    (caller tx-sender)
    (current-balance (default-to u0 (map-get? club-balances caller)))
  )
    (asserts! (is-some (map-get? clubs caller)) ERR-CLUB-NOT-REGISTERED)
    (asserts! (<= amount current-balance) ERR-INSUFFICIENT-BALANCE)
    (map-set club-balances caller (- current-balance amount))
    (var-set contract-balance (- (var-get contract-balance) amount))
    (try! (as-contract (stx-transfer? amount tx-sender caller)))
    (ok true)
  )
)

(define-public (update-song-royalty (song-id uint) (new-rate uint))
  (let (
    (caller tx-sender)
    (song-info (unwrap! (map-get? songs song-id) ERR-SONG-NOT-REGISTERED))
  )
    (asserts! (is-eq caller (get artist song-info)) ERR-UNAUTHORIZED)
    (asserts! (and (>= new-rate MIN-ROYALTY-RATE) (<= new-rate MAX-ROYALTY-RATE)) ERR-INVALID-ROYALTY-RATE)
    (map-set songs song-id (merge song-info {royalty-rate: new-rate}))
    (ok true)
  )
)

(define-read-only (get-artist-info (artist principal))
  (map-get? artists artist)
)

(define-read-only (get-club-info (club principal))
  (map-get? clubs club)
)

(define-read-only (get-song-info (song-id uint))
  (map-get? songs song-id)
)

(define-read-only (get-club-balance (club principal))
  (default-to u0 (map-get? club-balances club))
)

(define-read-only (get-song-play-info (song-id uint) (club principal) (play-id uint))
  (map-get? song-plays {song-id: song-id, club: club, play-id: play-id})
)

(define-read-only (get-artist-song (artist principal) (song-index uint))
  (map-get? artist-songs {artist: artist, song-index: song-index})
)

(define-read-only (get-contract-stats)
  {
    total-artists: (var-get total-artists),
    total-clubs: (var-get total-clubs),
    total-songs: (var-get total-songs),
    total-plays: (var-get total-plays),
    contract-balance: (var-get contract-balance)
  }
)

(define-read-only (calculate-royalty (song-id uint))
  (match (map-get? songs song-id)
    song-info (ok (/ (* u1000000 (get royalty-rate song-info)) MAX-ROYALTY-RATE))
    (err ERR-SONG-NOT-REGISTERED)
  )
)

(define-read-only (get-artist-songs-list (artist principal) (start uint) (limit uint))
  (let ((artist-info (unwrap! (map-get? artists artist) ERR-ARTIST-NOT-REGISTERED)))
    (ok (list 
      (map-get? artist-songs {artist: artist, song-index: start})
      (map-get? artist-songs {artist: artist, song-index: (+ start u1)})
      (map-get? artist-songs {artist: artist, song-index: (+ start u2)})
      (map-get? artist-songs {artist: artist, song-index: (+ start u3)})
      (map-get? artist-songs {artist: artist, song-index: (+ start u4)})
    ))
  )
)

(define-read-only (verify-play (song-id uint) (club principal) (play-id uint))
  (match (map-get? song-plays {song-id: song-id, club: club, play-id: play-id})
    play-info (ok (get verified play-info))
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-song-collaborators (song-id uint))
  (let ((collab-count (default-to u0 (map-get? song-collaborator-count song-id))))
    (ok {
      count: collab-count,
      collaborators: (list
        (map-get? song-collaborators {song-id: song-id, collaborator-index: u0})
        (map-get? song-collaborators {song-id: song-id, collaborator-index: u1})
        (map-get? song-collaborators {song-id: song-id, collaborator-index: u2})
        (map-get? song-collaborators {song-id: song-id, collaborator-index: u3})
        (map-get? song-collaborators {song-id: song-id, collaborator-index: u4})
      )
    })
  )
)

(define-read-only (get-collaborator-share (song-id uint) (collaborator-index uint))
  (map-get? song-collaborators {song-id: song-id, collaborator-index: collaborator-index})
)
