(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-ALREADY-REGISTERED (err u104))
(define-constant ERR-NOT-REGISTERED (err u105))
(define-constant ERR-ALLOCATION-EXPIRED (err u106))
(define-constant ERR-EXCEEDS-ALLOCATION (err u107))

(define-constant ERR-ESCROW-NOT-FOUND (err u109))
(define-constant ERR-ESCROW-EXPIRED (err u110))
(define-constant ERR-NOT-ESCROW-PARTY (err u111))
(define-constant ERR-ESCROW-ALREADY-RESOLVED (err u112))

(define-data-var escrow-timeout uint u1008)

(define-fungible-token water-rights)

(define-data-var contract-owner principal CONTRACT-OWNER)
(define-data-var total-water-supply uint u1000000)
(define-data-var allocation-period uint u144) 

(define-map community-members 
    principal 
    {
        registered: bool,
        allocation: uint,
        used: uint,
        last-allocation: uint
    }
)

(define-map water-usage-records
    {user: principal, block: uint}
    {amount: uint, timestamp: uint}
)

(define-map seasonal-allocations
    uint
    {total: uint, distributed: uint, active: bool}
)

(define-private (is-owner)
    (is-eq tx-sender (var-get contract-owner))
)

(define-private (is-registered (user principal))
    (default-to false (get registered (map-get? community-members user)))
)

(define-private (get-current-allocation (user principal))
    (let ((member-data (unwrap! (map-get? community-members user) u0)))
        (get allocation member-data)
    )
)

(define-private (get-used-amount (user principal))
    (let ((member-data (unwrap! (map-get? community-members user) u0)))
        (get used member-data)
    )
)

(define-read-only (get-member-info (user principal))
    (map-get? community-members user)
)

(define-read-only (get-water-balance (user principal))
    (ft-get-balance water-rights user)
)

(define-read-only (get-total-supply)
    (var-get total-water-supply)
)

(define-read-only (get-allocation-period)
    (var-get allocation-period)
)

(define-read-only (get-seasonal-info (season uint))
    (map-get? seasonal-allocations season)
)

(define-public (register-member (member principal) (initial-allocation uint))
    (begin
        (asserts! (is-owner) ERR-OWNER-ONLY)
        (asserts! (not (is-registered member)) ERR-ALREADY-REGISTERED)
        (asserts! (> initial-allocation u0) ERR-INVALID-AMOUNT)
        (map-set community-members member {
            registered: true,
            allocation: initial-allocation,
            used: u0,
            last-allocation: stacks-block-height
        })
        (ft-mint? water-rights initial-allocation member)
    )
)

(define-public (update-allocation (member principal) (new-allocation uint))
    (let ((current-data (unwrap! (map-get? community-members member) ERR-NOT-REGISTERED)))
        (asserts! (is-owner) ERR-OWNER-ONLY)
        (asserts! (is-registered member) ERR-NOT-REGISTERED)
        (asserts! (> new-allocation u0) ERR-INVALID-AMOUNT)
        (map-set community-members member (merge current-data {allocation: new-allocation}))
        (ok true)
    )
)

(define-public (allocate-seasonal-water (season uint) (total-amount uint))
    (begin
        (asserts! (is-owner) ERR-OWNER-ONLY)
        (asserts! (> total-amount u0) ERR-INVALID-AMOUNT)
        (map-set seasonal-allocations season {
            total: total-amount,
            distributed: u0,
            active: true
        })
        (ok true)
    )
)

(define-public (claim-seasonal-allocation (season uint) (amount uint))
    (let (
        (season-data (unwrap! (map-get? seasonal-allocations season) ERR-NOT-REGISTERED))
        (member-data (unwrap! (map-get? community-members tx-sender) ERR-NOT-REGISTERED))
    )
        (asserts! (is-registered tx-sender) ERR-NOT-REGISTERED)
        (asserts! (get active season-data) ERR-ALLOCATION-EXPIRED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= (+ (get distributed season-data) amount) (get total season-data)) ERR-EXCEEDS-ALLOCATION)
        (map-set seasonal-allocations season (merge season-data {
            distributed: (+ (get distributed season-data) amount)
        }))
        (ft-mint? water-rights amount tx-sender)
    )
)

(define-public (use-water (amount uint))
    (let ((member-data (unwrap! (map-get? community-members tx-sender) ERR-NOT-REGISTERED)))
        (asserts! (is-registered tx-sender) ERR-NOT-REGISTERED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= (ft-get-balance water-rights tx-sender) amount) ERR-INSUFFICIENT-BALANCE)
        (try! (ft-burn? water-rights amount tx-sender))
        (map-set community-members tx-sender (merge member-data {
            used: (+ (get used member-data) amount)
        }))
        (map-set water-usage-records {user: tx-sender, block: stacks-block-height} {
            amount: amount,
            timestamp: stacks-block-height
        })
        (ok true)
    )
)

(define-public (transfer-water-rights (amount uint) (recipient principal))
    (begin
        (asserts! (is-registered tx-sender) ERR-NOT-REGISTERED)
        (asserts! (is-registered recipient) ERR-NOT-REGISTERED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= (ft-get-balance water-rights tx-sender) amount) ERR-INSUFFICIENT-BALANCE)
        (ft-transfer? water-rights amount tx-sender recipient)
    )
)

(define-public (batch-allocate (members (list 10 {user: principal, amount: uint})))
    (begin
        (asserts! (is-owner) ERR-OWNER-ONLY)
        (ok (map allocate-to-member members))
    )
)

(define-private (allocate-to-member (member-info {user: principal, amount: uint}))
    (let ((user (get user member-info))
          (amount (get amount member-info)))
        (if (is-registered user)
            (ft-mint? water-rights amount user)
            ERR-NOT-REGISTERED
        )
    )
)

(define-public (emergency-pause-season (season uint))
    (let ((season-data (unwrap! (map-get? seasonal-allocations season) ERR-NOT-REGISTERED)))
        (asserts! (is-owner) ERR-OWNER-ONLY)
        (map-set seasonal-allocations season (merge season-data {active: false}))
        (ok true)
    )
)

(define-public (set-allocation-period (new-period uint))
    (begin
        (asserts! (is-owner) ERR-OWNER-ONLY)
        (asserts! (> new-period u0) ERR-INVALID-AMOUNT)
        (var-set allocation-period new-period)
        (ok true)
    )
)

(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-owner) ERR-OWNER-ONLY)
        (var-set contract-owner new-owner)
        (ok true)
    )
)


(define-constant ERR-NO-CONSERVATION (err u108))

(define-map conservation-credits principal uint)

(define-data-var conservation-multiplier uint u10)

(define-read-only (get-conservation-score (user principal))
    (default-to u0 (map-get? conservation-credits user))
)

(define-read-only (calculate-conservation-rate (user principal))
    (let (
        (member-data (unwrap! (map-get? community-members user) (ok u0)))
        (allocation (get allocation member-data))
        (used (get used member-data))
    )
        (if (is-eq allocation u0)
            (ok u0)
            (ok (/ (* (- allocation used) u100) allocation))
        )
    )
)

(define-public (claim-conservation-reward)
    (let (
        (member-data (unwrap! (map-get? community-members tx-sender) ERR-NOT-REGISTERED))
        (allocation (get allocation member-data))
        (used (get used member-data))
        (conserved (- allocation used))
        (current-credits (default-to u0 (map-get? conservation-credits tx-sender)))
        (reward-points (/ (* conserved (var-get conservation-multiplier)) u100))
    )
        (asserts! (is-registered tx-sender) ERR-NOT-REGISTERED)
        (asserts! (> conserved u0) ERR-NO-CONSERVATION)
        (map-set conservation-credits tx-sender (+ current-credits reward-points))
        (map-set community-members tx-sender (merge member-data {
            used: u0,
            last-allocation: stacks-block-height
        }))
        (ok reward-points)
    )
)

(define-public (claim-priority-allocation (season uint) (amount uint))
    (let (
        (season-data (unwrap! (map-get? seasonal-allocations season) ERR-NOT-REGISTERED))
        (member-data (unwrap! (map-get? community-members tx-sender) ERR-NOT-REGISTERED))
        (credits (get-conservation-score tx-sender))
        (bonus-amount (/ (* amount credits) u1000))
        (total-claim (+ amount bonus-amount))
    )
        (asserts! (is-registered tx-sender) ERR-NOT-REGISTERED)
        (asserts! (get active season-data) ERR-ALLOCATION-EXPIRED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= (+ (get distributed season-data) total-claim) (get total season-data)) ERR-EXCEEDS-ALLOCATION)
        (map-set seasonal-allocations season (merge season-data {
            distributed: (+ (get distributed season-data) total-claim)
        }))
        (ft-mint? water-rights total-claim tx-sender)
    )
)

(define-public (set-conservation-multiplier (new-multiplier uint))
    (begin
        (asserts! (is-owner) ERR-OWNER-ONLY)
        (asserts! (> new-multiplier u0) ERR-INVALID-AMOUNT)
        (var-set conservation-multiplier new-multiplier)
        (ok true)
    )
)

(define-map water-escrows
    uint
    {
        seller: principal,
        buyer: principal,
        amount: uint,
        created-at: uint,
        status: (string-ascii 20),
        quality-notes: (string-ascii 100)
    }
)

(define-data-var next-escrow-id uint u1)

(define-read-only (get-escrow-info (escrow-id uint))
    (map-get? water-escrows escrow-id)
)

(define-read-only (get-escrow-timeout)
    (var-get escrow-timeout)
)

(define-public (create-escrow-transfer (buyer principal) (amount uint) (quality-notes (string-ascii 100)))
    (let ((escrow-id (var-get next-escrow-id)))
        (asserts! (is-registered tx-sender) ERR-NOT-REGISTERED)
        (asserts! (is-registered buyer) ERR-NOT-REGISTERED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= (ft-get-balance water-rights tx-sender) amount) ERR-INSUFFICIENT-BALANCE)
        (try! (ft-transfer? water-rights amount tx-sender (as-contract tx-sender)))
        (map-set water-escrows escrow-id {
            seller: tx-sender,
            buyer: buyer,
            amount: amount,
            created-at: stacks-block-height,
            status: "pending",
            quality-notes: quality-notes
        })
        (var-set next-escrow-id (+ escrow-id u1))
        (ok escrow-id)
    )
)

(define-public (confirm-escrow (escrow-id uint))
    (let ((escrow (unwrap! (map-get? water-escrows escrow-id) ERR-ESCROW-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get buyer escrow)) ERR-NOT-ESCROW-PARTY)
        (asserts! (is-eq (get status escrow) "pending") ERR-ESCROW-ALREADY-RESOLVED)
        (try! (as-contract (ft-transfer? water-rights (get amount escrow) tx-sender (get buyer escrow))))
        (map-set water-escrows escrow-id (merge escrow {status: "confirmed"}))
        (ok true)
    )
)

(define-public (dispute-escrow (escrow-id uint) (reason (string-ascii 100)))
    (let ((escrow (unwrap! (map-get? water-escrows escrow-id) ERR-ESCROW-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get buyer escrow)) ERR-NOT-ESCROW-PARTY)
        (asserts! (is-eq (get status escrow) "pending") ERR-ESCROW-ALREADY-RESOLVED)
        (map-set water-escrows escrow-id (merge escrow {status: "disputed", quality-notes: reason}))
        (ok true)
    )
)

(define-public (resolve-dispute (escrow-id uint) (release-to-buyer bool))
    (let ((escrow (unwrap! (map-get? water-escrows escrow-id) ERR-ESCROW-NOT-FOUND)))
        (asserts! (is-owner) ERR-OWNER-ONLY)
        (asserts! (is-eq (get status escrow) "disputed") ERR-ESCROW-ALREADY-RESOLVED)
        (if release-to-buyer
            (try! (as-contract (ft-transfer? water-rights (get amount escrow) tx-sender (get buyer escrow))))
            (try! (as-contract (ft-transfer? water-rights (get amount escrow) tx-sender (get seller escrow))))
        )
        (map-set water-escrows escrow-id (merge escrow {status: "resolved"}))
        (ok true)
    )
)

(define-public (claim-expired-escrow (escrow-id uint))
    (let ((escrow (unwrap! (map-get? water-escrows escrow-id) ERR-ESCROW-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get seller escrow)) ERR-NOT-ESCROW-PARTY)
        (asserts! (is-eq (get status escrow) "pending") ERR-ESCROW-ALREADY-RESOLVED)
        (asserts! (>= (- stacks-block-height (get created-at escrow)) (var-get escrow-timeout)) ERR-ESCROW-EXPIRED)
        (try! (as-contract (ft-transfer? water-rights (get amount escrow) tx-sender (get seller escrow))))
        (map-set water-escrows escrow-id (merge escrow {status: "expired"}))
        (ok true)
    )
)

(define-public (set-escrow-timeout (new-timeout uint))
    (begin
        (asserts! (is-owner) ERR-OWNER-ONLY)
        (asserts! (> new-timeout u0) ERR-INVALID-AMOUNT)
        (var-set escrow-timeout new-timeout)
        (ok true)
    )
)