;; title: PackGuard
;; version: 1.0.0
;; summary: On-chain registry for securing product packaging design and trade dress as tokenized IP assets
;; description: A smart contract that allows brands to register, manage, and protect their packaging designs and trade dress as NFT-based IP assets on the Stacks blockchain.

;; traits
;;

;; token definitions
;; NFT representing each registered packaging design IP
(define-non-fungible-token packaging-ip uint)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-found (err u103))
(define-constant err-invalid-transfer (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-status (err u106))

;; data vars
;;
(define-data-var next-token-id uint u1)
(define-data-var registration-fee uint u1000000) ;; 1 STX in micro-STX

;; data maps
;;
;; Stores comprehensive packaging IP details
(define-map packaging-registry
  uint ;; token-id
  {
    owner: principal,
    brand-name: (string-ascii 100),
    product-name: (string-ascii 100),
    design-hash: (buff 32), ;; Hash of the design file (IPFS CID or similar)
    trade-dress-description: (string-utf8 500),
    registration-date: uint,
    status: (string-ascii 20), ;; "active", "pending", "disputed", "revoked"
    metadata-uri: (string-ascii 256) ;; URI to additional metadata/images
  }
)

;; Maps design hash to token ID to prevent duplicate registrations
(define-map design-hash-to-token (buff 32) uint)

;; Track licensing agreements
(define-map licenses
  {token-id: uint, licensee: principal}
  {
    license-type: (string-ascii 50), ;; "exclusive", "non-exclusive", "sublicensable"
    start-block: uint,
    end-block: uint,
    royalty-rate: uint, ;; basis points (e.g., 500 = 5%)
    active: bool
  }
)

;; Track dispute/challenge records
(define-map disputes
  {token-id: uint, dispute-id: uint}
  {
    challenger: principal,
    reason: (string-utf8 500),
    filed-at: uint,
    resolved: bool
  }
)

(define-map token-dispute-count uint uint)

;; public functions
;;

;; Register a new packaging design IP
(define-public (register-packaging-ip
    (brand-name (string-ascii 100))
    (product-name (string-ascii 100))
    (design-hash (buff 32))
    (trade-dress-description (string-utf8 500))
    (metadata-uri (string-ascii 256)))
  (let
    (
      (token-id (var-get next-token-id))
    )
    ;; Check if design hash is already registered
    (asserts! (is-none (map-get? design-hash-to-token design-hash)) err-already-registered)

    ;; Mint NFT to the registrant
    (try! (nft-mint? packaging-ip token-id tx-sender))

    ;; Store packaging IP details
    (map-set packaging-registry token-id
      {
        owner: tx-sender,
        brand-name: brand-name,
        product-name: product-name,
        design-hash: design-hash,
        trade-dress-description: trade-dress-description,
        registration-date: stacks-block-height,
        status: "active",
        metadata-uri: metadata-uri
      }
    )

    ;; Map design hash to token ID
    (map-set design-hash-to-token design-hash token-id)

    ;; Initialize dispute count
    (map-set token-dispute-count token-id u0)

    ;; Increment next token ID
    (var-set next-token-id (+ token-id u1))

    (ok token-id)
  )
)

;; Transfer packaging IP ownership
(define-public (transfer-packaging-ip (token-id uint) (recipient principal))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? packaging-ip token-id) err-not-found))
      (registry-data (unwrap! (map-get? packaging-registry token-id) err-not-found))
    )
    ;; Verify sender is the current owner
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)

    ;; Transfer NFT
    (try! (nft-transfer? packaging-ip token-id tx-sender recipient))

    ;; Update owner in registry
    (map-set packaging-registry token-id
      (merge registry-data {owner: recipient})
    )

    (ok true)
  )
)

;; Grant a license to use the packaging IP
(define-public (grant-license
    (token-id uint)
    (licensee principal)
    (license-type (string-ascii 50))
    (duration-blocks uint)
    (royalty-rate uint))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? packaging-ip token-id) err-not-found))
    )
    ;; Verify sender is the token owner
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)

    ;; Create license
    (map-set licenses
      {token-id: token-id, licensee: licensee}
      {
        license-type: license-type,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height duration-blocks),
        royalty-rate: royalty-rate,
        active: true
      }
    )

    (ok true)
  )
)

;; Revoke a license
(define-public (revoke-license (token-id uint) (licensee principal))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? packaging-ip token-id) err-not-found))
      (license-data (unwrap! (map-get? licenses {token-id: token-id, licensee: licensee}) err-not-found))
    )
    ;; Verify sender is the token owner
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)

    ;; Deactivate license
    (map-set licenses
      {token-id: token-id, licensee: licensee}
      (merge license-data {active: false})
    )

    (ok true)
  )
)

;; File a dispute/challenge against a packaging IP registration
(define-public (file-dispute
    (token-id uint)
    (reason (string-utf8 500)))
  (let
    (
      (registry-data (unwrap! (map-get? packaging-registry token-id) err-not-found))
      (current-dispute-count (default-to u0 (map-get? token-dispute-count token-id)))
      (dispute-id (+ current-dispute-count u1))
    )
    ;; Create dispute record
    (map-set disputes
      {token-id: token-id, dispute-id: dispute-id}
      {
        challenger: tx-sender,
        reason: reason,
        filed-at: stacks-block-height,
        resolved: false
      }
    )

    ;; Update dispute count
    (map-set token-dispute-count token-id dispute-id)

    ;; Update status to disputed
    (map-set packaging-registry token-id
      (merge registry-data {status: "disputed"})
    )

    (ok dispute-id)
  )
)

;; Resolve a dispute (contract owner only)
(define-public (resolve-dispute
    (token-id uint)
    (dispute-id uint)
    (new-status (string-ascii 20)))
  (let
    (
      (dispute-data (unwrap! (map-get? disputes {token-id: token-id, dispute-id: dispute-id}) err-not-found))
      (registry-data (unwrap! (map-get? packaging-registry token-id) err-not-found))
    )
    ;; Only contract owner can resolve disputes
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    ;; Mark dispute as resolved
    (map-set disputes
      {token-id: token-id, dispute-id: dispute-id}
      (merge dispute-data {resolved: true})
    )

    ;; Update registry status
    (map-set packaging-registry token-id
      (merge registry-data {status: new-status})
    )

    (ok true)
  )
)

;; Update metadata URI (owner only)
(define-public (update-metadata-uri (token-id uint) (new-uri (string-ascii 256)))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? packaging-ip token-id) err-not-found))
      (registry-data (unwrap! (map-get? packaging-registry token-id) err-not-found))
    )
    ;; Verify sender is the token owner
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)

    ;; Update metadata URI
    (map-set packaging-registry token-id
      (merge registry-data {metadata-uri: new-uri})
    )

    (ok true)
  )
)

;; Update registration fee (contract owner only)
(define-public (set-registration-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set registration-fee new-fee)
    (ok true)
  )
)

;; read only functions
;;

;; Get packaging IP details
(define-read-only (get-packaging-ip (token-id uint))
  (ok (map-get? packaging-registry token-id))
)

;; Get token ID by design hash
(define-read-only (get-token-by-design-hash (design-hash (buff 32)))
  (ok (map-get? design-hash-to-token design-hash))
)

;; Get license details
(define-read-only (get-license (token-id uint) (licensee principal))
  (ok (map-get? licenses {token-id: token-id, licensee: licensee}))
)

;; Check if a license is currently valid
(define-read-only (is-license-valid (token-id uint) (licensee principal))
  (match (map-get? licenses {token-id: token-id, licensee: licensee})
    license-data
      (ok (and
        (get active license-data)
        (>= stacks-block-height (get start-block license-data))
        (<= stacks-block-height (get end-block license-data))
      ))
    (ok false)
  )
)

;; Get dispute details
(define-read-only (get-dispute (token-id uint) (dispute-id uint))
  (ok (map-get? disputes {token-id: token-id, dispute-id: dispute-id}))
)

;; Get total dispute count for a token
(define-read-only (get-dispute-count (token-id uint))
  (ok (default-to u0 (map-get? token-dispute-count token-id)))
)

;; Get NFT owner
(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? packaging-ip token-id))
)

;; Get next token ID
(define-read-only (get-next-token-id)
  (ok (var-get next-token-id))
)

;; Get registration fee
(define-read-only (get-registration-fee)
  (ok (var-get registration-fee))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; private functions
;;
