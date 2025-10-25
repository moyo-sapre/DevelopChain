;; title: DevelopChain
;; version: 1.0.0
;; summary: Land use coordination framework with permitting logic
;; description: A smart contract for managing land parcels, permits, and development coordination

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PARCEL-NOT-FOUND (err u101))
(define-constant ERR-PARCEL-ALREADY-EXISTS (err u102))
(define-constant ERR-PERMIT-NOT-FOUND (err u103))
(define-constant ERR-INVALID-STATUS (err u104))
(define-constant ERR-NOT-PARCEL-OWNER (err u105))
(define-constant ERR-PERMIT-ALREADY-EXISTS (err u106))
(define-constant ERR-INVALID-ZONE (err u107))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Permit status constants
(define-constant STATUS-PENDING u1)
(define-constant STATUS-UNDER-REVIEW u2)
(define-constant STATUS-APPROVED u3)
(define-constant STATUS-REJECTED u4)
(define-constant STATUS-REVOKED u5)

;; Zoning type constants
(define-constant ZONE-RESIDENTIAL u1)
(define-constant ZONE-COMMERCIAL u2)
(define-constant ZONE-INDUSTRIAL u3)
(define-constant ZONE-AGRICULTURAL u4)
(define-constant ZONE-MIXED-USE u5)

;; Data variables
(define-data-var parcel-id-nonce uint u0)
(define-data-var permit-id-nonce uint u0)

;; Data maps

;; Administrator roles
(define-map administrators principal bool)

;; Inspector roles
(define-map inspectors principal bool)

;; Land parcels
(define-map parcels
    uint
    {
        owner: principal,
        location: (string-ascii 256),
        area-sqm: uint,
        zoning: uint,
        registered-at: uint
    }
)

;; Parcel ownership index
(define-map owner-parcels
    principal
    (list 100 uint)
)

;; Permits
(define-map permits
    uint
    {
        parcel-id: uint,
        applicant: principal,
        permit-type: (string-ascii 64),
        description: (string-ascii 512),
        status: uint,
        applied-at: uint,
        reviewed-by: (optional principal),
        reviewed-at: (optional uint),
        expiry-block: (optional uint)
    }
)

;; Parcel permits index
(define-map parcel-permits
    uint
    (list 50 uint)
)

;; Private functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if caller is administrator
(define-private (is-administrator)
    (default-to false (map-get? administrators tx-sender))
)

;; Check if caller is inspector
(define-private (is-inspector)
    (default-to false (map-get? inspectors tx-sender))
)

;; Check if caller has review privileges (admin or inspector)
(define-private (can-review-permits)
    (or (is-contract-owner) (is-administrator) (is-inspector))
)

;; Validate zoning type
(define-private (is-valid-zone (zone uint))
    (and (>= zone ZONE-RESIDENTIAL) (<= zone ZONE-MIXED-USE))
)

;; Validate permit status
(define-private (is-valid-status (status uint))
    (and (>= status STATUS-PENDING) (<= status STATUS-REVOKED))
)

;; Public functions

;; Add an administrator (only contract owner)
(define-public (add-administrator (admin principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (ok (map-set administrators admin true))
    )
)

;; Remove an administrator (only contract owner)
(define-public (remove-administrator (admin principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (ok (map-delete administrators admin))
    )
)

;; Add an inspector (contract owner or administrator)
(define-public (add-inspector (inspector principal))
    (begin
        (asserts! (or (is-contract-owner) (is-administrator)) ERR-NOT-AUTHORIZED)
        (ok (map-set inspectors inspector true))
    )
)

;; Remove an inspector (contract owner or administrator)
(define-public (remove-inspector (inspector principal))
    (begin
        (asserts! (or (is-contract-owner) (is-administrator)) ERR-NOT-AUTHORIZED)
        (ok (map-delete inspectors inspector))
    )
)

;; Register a new land parcel
(define-public (register-parcel (location (string-ascii 256)) (area-sqm uint) (zoning uint))
    (let
        (
            (new-parcel-id (+ (var-get parcel-id-nonce) u1))
            (current-parcels (default-to (list) (map-get? owner-parcels tx-sender)))
        )
        (asserts! (is-valid-zone zoning) ERR-INVALID-ZONE)

        ;; Create parcel record
        (map-set parcels new-parcel-id {
            owner: tx-sender,
            location: location,
            area-sqm: area-sqm,
            zoning: zoning,
            registered-at: stacks-block-height
        })

        ;; Update owner index
        (map-set owner-parcels tx-sender (unwrap-panic (as-max-len? (append current-parcels new-parcel-id) u100)))

        ;; Increment nonce
        (var-set parcel-id-nonce new-parcel-id)

        (ok new-parcel-id)
    )
)

;; Transfer parcel ownership
(define-public (transfer-parcel (parcel-id uint) (new-owner principal))
    (let
        (
            (parcel (unwrap! (map-get? parcels parcel-id) ERR-PARCEL-NOT-FOUND))
            (old-owner (get owner parcel))
        )
        (asserts! (is-eq tx-sender old-owner) ERR-NOT-PARCEL-OWNER)

        ;; Update parcel owner
        (map-set parcels parcel-id (merge parcel { owner: new-owner }))

        (ok true)
    )
)

;; Update parcel zoning (admin only)
(define-public (update-parcel-zoning (parcel-id uint) (new-zoning uint))
    (let
        (
            (parcel (unwrap! (map-get? parcels parcel-id) ERR-PARCEL-NOT-FOUND))
        )
        (asserts! (or (is-contract-owner) (is-administrator)) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-zone new-zoning) ERR-INVALID-ZONE)

        (map-set parcels parcel-id (merge parcel { zoning: new-zoning }))

        (ok true)
    )
)

;; Apply for a permit
(define-public (apply-for-permit (parcel-id uint) (permit-type (string-ascii 64)) (description (string-ascii 512)))
    (let
        (
            (parcel (unwrap! (map-get? parcels parcel-id) ERR-PARCEL-NOT-FOUND))
            (new-permit-id (+ (var-get permit-id-nonce) u1))
            (current-permits (default-to (list) (map-get? parcel-permits parcel-id)))
        )
        (asserts! (is-eq tx-sender (get owner parcel)) ERR-NOT-PARCEL-OWNER)

        ;; Create permit record
        (map-set permits new-permit-id {
            parcel-id: parcel-id,
            applicant: tx-sender,
            permit-type: permit-type,
            description: description,
            status: STATUS-PENDING,
            applied-at: stacks-block-height,
            reviewed-by: none,
            reviewed-at: none,
            expiry-block: none
        })

        ;; Update parcel permits index
        (map-set parcel-permits parcel-id (unwrap-panic (as-max-len? (append current-permits new-permit-id) u50)))

        ;; Increment nonce
        (var-set permit-id-nonce new-permit-id)

        (ok new-permit-id)
    )
)

;; Update permit status (reviewers only)
(define-public (review-permit (permit-id uint) (new-status uint) (expiry-blocks (optional uint)))
    (let
        (
            (permit (unwrap! (map-get? permits permit-id) ERR-PERMIT-NOT-FOUND))
            (expiry-block (match expiry-blocks
                blocks (some (+ stacks-block-height blocks))
                none
            ))
        )
        (asserts! (can-review-permits) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)

        (map-set permits permit-id (merge permit {
            status: new-status,
            reviewed-by: (some tx-sender),
            reviewed-at: (some stacks-block-height),
            expiry-block: expiry-block
        }))

        (ok true)
    )
)

;; Revoke a permit (reviewers only)
(define-public (revoke-permit (permit-id uint))
    (let
        (
            (permit (unwrap! (map-get? permits permit-id) ERR-PERMIT-NOT-FOUND))
        )
        (asserts! (can-review-permits) ERR-NOT-AUTHORIZED)

        (map-set permits permit-id (merge permit {
            status: STATUS-REVOKED,
            reviewed-by: (some tx-sender),
            reviewed-at: (some stacks-block-height)
        }))

        (ok true)
    )
)

;; Read-only functions

;; Get parcel details
(define-read-only (get-parcel (parcel-id uint))
    (map-get? parcels parcel-id)
)

;; Get parcels by owner
(define-read-only (get-parcels-by-owner (owner principal))
    (map-get? owner-parcels owner)
)

;; Get permit details
(define-read-only (get-permit (permit-id uint))
    (map-get? permits permit-id)
)

;; Get permits for a parcel
(define-read-only (get-parcel-permits (parcel-id uint))
    (map-get? parcel-permits parcel-id)
)

;; Check if address is administrator
(define-read-only (is-admin (address principal))
    (default-to false (map-get? administrators address))
)

;; Check if address is inspector
(define-read-only (is-inspector-role (address principal))
    (default-to false (map-get? inspectors address))
)

;; Get current parcel ID nonce
(define-read-only (get-parcel-nonce)
    (var-get parcel-id-nonce)
)

;; Get current permit ID nonce
(define-read-only (get-permit-nonce)
    (var-get permit-id-nonce)
)
