;; GalleryX - Tokenized Art Gallery Smart Contract
;; Enables fractionalized ownership of artworks through blockchain tokenization

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-not-authorized (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-artwork-not-listed (err u106))
(define-constant err-insufficient-fractions (err u107))
(define-constant err-invalid-fraction (err u108))
(define-constant err-transfer-failed (err u109))
(define-constant err-already-listed (err u110))
(define-constant err-invalid-price (err u111))
(define-constant err-no-earnings (err u112))

;; Platform fee: 2.5% (250 basis points out of 10000)
(define-constant platform-fee-basis-points u250)
(define-constant basis-points-divisor u10000)

;; Data Variables
(define-data-var artwork-id-nonce uint u0)
(define-data-var total-artworks uint u0)
(define-data-var platform-earnings uint u0)

;; Data Maps

;; Artwork metadata and information
(define-map artworks
    { artwork-id: uint }
    {
        artist: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        total-fractions: uint,
        fractions-sold: uint,
        price-per-fraction: uint,
        is-listed: bool,
        created-at: uint
    }
)

;; Track fraction ownership for each artwork
(define-map fraction-balances
    { artwork-id: uint, owner: principal }
    { balance: uint }
)

;; Track individual fraction ownership for transfers
(define-map fraction-ownership
    { artwork-id: uint, fraction-number: uint }
    { owner: principal }
)

;; Artist earnings tracking
(define-map artist-earnings
    { artist: principal }
    { total-earned: uint, withdrawn: uint }
)

;; Artwork listing status
(define-map artwork-listings
    { artwork-id: uint }
    { listed-at: uint, last-sale: uint }
)

;; Private Functions

;; Calculate platform fee from sale amount
(define-private (calculate-platform-fee (amount uint))
    (/ (* amount platform-fee-basis-points) basis-points-divisor)
)

;; Calculate artist payment after platform fee
(define-private (calculate-artist-payment (amount uint))
    (- amount (calculate-platform-fee amount))
)

;; Update artist earnings - internal helper
(define-private (update-artist-earnings-internal (artist principal) (amount uint))
    (begin
        (let
            (
                (current-earnings (default-to { total-earned: u0, withdrawn: u0 }
                    (map-get? artist-earnings { artist: artist })))
            )
            (map-set artist-earnings
                { artist: artist }
                {
                    total-earned: (+ (get total-earned current-earnings) amount),
                    withdrawn: (get withdrawn current-earnings)
                }
            )
        )
        true
    )
)

;; Get fraction balance for owner
(define-private (get-fraction-balance-internal (artwork-id uint) (owner principal))
    (default-to u0
        (get balance (map-get? fraction-balances { artwork-id: artwork-id, owner: owner }))
    )
)

;; Public Functions

;; Mint new artwork with fractional supply
(define-public (mint-artwork 
    (title (string-ascii 100))
    (description (string-utf8 500))
    (total-fractions uint)
)
    (let
        (
            (new-artwork-id (+ (var-get artwork-id-nonce) u1))
        )
        (asserts! (> total-fractions u0) err-invalid-amount)
        (asserts! (<= total-fractions u10000) err-invalid-amount)
        
        (map-set artworks
            { artwork-id: new-artwork-id }
            {
                artist: tx-sender,
                title: title,
                description: description,
                total-fractions: total-fractions,
                fractions-sold: u0,
                price-per-fraction: u0,
                is-listed: false,
                created-at: stacks-block-height
            }
        )
        
        ;; Initialize artist as owner of all fractions
        (map-set fraction-balances
            { artwork-id: new-artwork-id, owner: tx-sender }
            { balance: total-fractions }
        )
        
        (var-set artwork-id-nonce new-artwork-id)
        (var-set total-artworks (+ (var-get total-artworks) u1))
        
        (ok new-artwork-id)
    )
)

;; List artwork for sale
(define-public (list-artwork (artwork-id uint) (price-per-fraction uint))
    (let
        (
            (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get artist artwork)) err-not-authorized)
        (asserts! (not (get is-listed artwork)) err-already-listed)
        (asserts! (> price-per-fraction u0) err-invalid-price)
        
        (map-set artworks
            { artwork-id: artwork-id }
            (merge artwork { price-per-fraction: price-per-fraction, is-listed: true })
        )
        
        (map-set artwork-listings
            { artwork-id: artwork-id }
            { listed-at: stacks-block-height, last-sale: u0 }
        )
        
        (ok true)
    )
)

;; Update artwork price
(define-public (update-artwork-price (artwork-id uint) (new-price uint))
    (let
        (
            (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get artist artwork)) err-not-authorized)
        (asserts! (get is-listed artwork) err-artwork-not-listed)
        (asserts! (> new-price u0) err-invalid-price)
        
        (map-set artworks
            { artwork-id: artwork-id }
            (merge artwork { price-per-fraction: new-price })
        )
        
        (ok true)
    )
)

;; Purchase fractions of artwork
(define-public (purchase-fractions (artwork-id uint) (quantity uint))
    (let
        (
            (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
            (available-fractions (- (get total-fractions artwork) (get fractions-sold artwork)))
            (total-price (* (get price-per-fraction artwork) quantity))
            (artist-payment (calculate-artist-payment total-price))
            (platform-fee (calculate-platform-fee total-price))
            (current-balance (get-fraction-balance-internal artwork-id tx-sender))
        )
        (asserts! (get is-listed artwork) err-artwork-not-listed)
        (asserts! (> quantity u0) err-invalid-amount)
        (asserts! (>= available-fractions quantity) err-insufficient-fractions)
        
        ;; Transfer payment to artist
        (try! (stx-transfer? artist-payment tx-sender (get artist artwork)))
        
        ;; Transfer platform fee
        (try! (stx-transfer? platform-fee tx-sender contract-owner))
        
        ;; Update platform earnings
        (var-set platform-earnings (+ (var-get platform-earnings) platform-fee))
        
        ;; Update artist earnings
        (update-artist-earnings-internal (get artist artwork) artist-payment)
        
        ;; Update fraction balances
        (map-set fraction-balances
            { artwork-id: artwork-id, owner: tx-sender }
            { balance: (+ current-balance quantity) }
        )
        
        ;; Update artist's balance
        (let
            (
                (artist-balance (get-fraction-balance-internal artwork-id (get artist artwork)))
            )
            (map-set fraction-balances
                { artwork-id: artwork-id, owner: (get artist artwork) }
                { balance: (- artist-balance quantity) }
            )
        )
        
        ;; Update artwork sold count
        (map-set artworks
            { artwork-id: artwork-id }
            (merge artwork { fractions-sold: (+ (get fractions-sold artwork) quantity) })
        )
        
        ;; Update listing
        (let
            (
                (listing (unwrap! (map-get? artwork-listings { artwork-id: artwork-id }) err-not-found))
            )
            (map-set artwork-listings
                { artwork-id: artwork-id }
                (merge listing { last-sale: stacks-block-height })
            )
        )
        
        (ok true)
    )
)

;; Transfer fractions to another collector
(define-public (transfer-fractions (artwork-id uint) (quantity uint) (recipient principal))
    (let
        (
            (sender-balance (get-fraction-balance-internal artwork-id tx-sender))
            (recipient-balance (get-fraction-balance-internal artwork-id recipient))
        )
        (asserts! (> quantity u0) err-invalid-amount)
        (asserts! (>= sender-balance quantity) err-insufficient-balance)
        (asserts! (not (is-eq tx-sender recipient)) err-invalid-amount)
        
        ;; Update sender balance
        (map-set fraction-balances
            { artwork-id: artwork-id, owner: tx-sender }
            { balance: (- sender-balance quantity) }
        )
        
        ;; Update recipient balance
        (map-set fraction-balances
            { artwork-id: artwork-id, owner: recipient }
            { balance: (+ recipient-balance quantity) }
        )
        
        (ok true)
    )
)

;; Withdraw artist earnings
(define-public (withdraw-earnings)
    (let
        (
            (earnings (unwrap! (map-get? artist-earnings { artist: tx-sender }) err-not-found))
            (available (- (get total-earned earnings) (get withdrawn earnings)))
        )
        (asserts! (> available u0) err-no-earnings)
        
        ;; Transfer available earnings
        (try! (stx-transfer? available contract-owner tx-sender))
        
        ;; Update withdrawn amount
        (map-set artist-earnings
            { artist: tx-sender }
            {
                total-earned: (get total-earned earnings),
                withdrawn: (+ (get withdrawn earnings) available)
            }
        )
        
        (ok available)
    )
)

;; Delist artwork from sale
(define-public (delist-artwork (artwork-id uint))
    (let
        (
            (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get artist artwork)) err-not-authorized)
        (asserts! (get is-listed artwork) err-artwork-not-listed)
        
        (map-set artworks
            { artwork-id: artwork-id }
            (merge artwork { is-listed: false })
        )
        
        (ok true)
    )
)

;; Read-only Functions

;; Get artwork information
(define-read-only (get-artwork-info (artwork-id uint))
    (map-get? artworks { artwork-id: artwork-id })
)

;; Get artwork price per fraction
(define-read-only (get-artwork-price (artwork-id uint))
    (match (map-get? artworks { artwork-id: artwork-id })
        artwork (ok (get price-per-fraction artwork))
        err-not-found
    )
)

;; Get total artworks minted
(define-read-only (get-total-artworks)
    (ok (var-get total-artworks))
)

;; Get collector's fraction balance for artwork
(define-read-only (get-collector-balance (artwork-id uint) (collector principal))
    (ok (get-fraction-balance-internal artwork-id collector))
)

;; Get fraction owner
(define-read-only (get-fraction-owner (artwork-id uint) (fraction-number uint))
    (map-get? fraction-ownership { artwork-id: artwork-id, fraction-number: fraction-number })
)

;; Get artist earnings
(define-read-only (get-artist-earnings (artist principal))
    (map-get? artist-earnings { artist: artist })
)

;; Get available fractions for artwork
(define-read-only (get-available-fractions (artwork-id uint))
    (match (map-get? artworks { artwork-id: artwork-id })
        artwork (ok (- (get total-fractions artwork) (get fractions-sold artwork)))
        err-not-found
    )
)

;; Get artwork listing info
(define-read-only (get-listing-info (artwork-id uint))
    (map-get? artwork-listings { artwork-id: artwork-id })
)

;; Get platform earnings
(define-read-only (get-platform-earnings)
    (ok (var-get platform-earnings))
)

;; Check if artwork is listed
(define-read-only (is-artwork-listed (artwork-id uint))
    (match (map-get? artworks { artwork-id: artwork-id })
        artwork (ok (get is-listed artwork))
        err-not-found
    )
)

;; Get artwork artist
(define-read-only (get-artwork-artist (artwork-id uint))
    (match (map-get? artworks { artwork-id: artwork-id })
        artwork (ok (get artist artwork))
        err-not-found
    )
)

