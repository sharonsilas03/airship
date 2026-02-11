;; AirShip - Blockchain Air Freight Registry
;; A decentralized system for certifying and tracking air cargo movements

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-invalid-weight (err u105))
(define-constant err-invalid-flight (err u106))
(define-constant err-cargo-not-registered (err u107))
(define-constant err-certificate-exists (err u108))
(define-constant err-invalid-certificate (err u109))

;; Status codes
(define-constant status-registered u1)
(define-constant status-loaded u2)
(define-constant status-in-transit u3)
(define-constant status-delivered u4)
(define-constant status-cancelled u5)

;; Data Variables
(define-data-var cargo-nonce uint u0)
(define-data-var certificate-nonce uint u0)
(define-data-var flight-nonce uint u0)

;; Data Maps

;; Cargo registry
(define-map cargos
  { cargo-id: uint }
  {
    owner: principal,
    origin: (string-ascii 100),
    destination: (string-ascii 100),
    weight: uint,
    contents: (string-ascii 200),
    status: uint,
    flight-id: (optional uint),
    registered-at: uint,
    updated-at: uint
  }
)

;; Flight information
(define-map flights
  { flight-id: uint }
  {
    flight-number: (string-ascii 20),
    airline: (string-ascii 100),
    origin: (string-ascii 100),
    destination: (string-ascii 100),
    departure-time: uint,
    arrival-time: uint,
    created-by: principal,
    created-at: uint
  }
)

;; Certificates for cargo movements
(define-map certificates
  { certificate-id: uint }
  {
    cargo-id: uint,
    issuer: principal,
    certificate-type: (string-ascii 50),
    issued-at: uint,
    valid-until: uint,
    verified: bool
  }
)

;; Authority registry (authorized operators)
(define-map authorities
  { authority: principal }
  {
    name: (string-ascii 100),
    authorized-by: principal,
    authorized-at: uint,
    active: bool
  }
)

;; Cargo to certificate mapping
(define-map cargo-certificates
  { cargo-id: uint, certificate-id: uint }
  { exists: bool }
)

;; Flight cargo manifest
(define-map flight-cargo-list
  { flight-id: uint, cargo-id: uint }
  { loaded-at: uint }
)

;; Private Functions

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if caller is authorized authority
(define-private (is-authorized-authority (caller principal))
  (match (map-get? authorities { authority: caller })
    authority-data (get active authority-data)
    false
  )
)

;; Validate cargo status transition
(define-private (is-valid-status-transition (current-status uint) (new-status uint))
  (or
    ;; From registered to loaded or cancelled
    (and (is-eq current-status status-registered)
         (or (is-eq new-status status-loaded)
             (is-eq new-status status-cancelled)))
    ;; From loaded to in-transit or cancelled
    (and (is-eq current-status status-loaded)
         (or (is-eq new-status status-in-transit)
             (is-eq new-status status-cancelled)))
    ;; From in-transit to delivered
    (and (is-eq current-status status-in-transit)
         (is-eq new-status status-delivered))
  )
)

;; Public Functions

;; Initialize contract owner as authority
(define-public (initialize)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (ok (map-set authorities
      { authority: contract-owner }
      {
        name: "Contract Owner",
        authorized-by: contract-owner,
        authorized-at: stacks-block-height,
        active: true
      }
    ))
  )
)

;; Register new cargo
(define-public (register-cargo 
  (origin (string-ascii 100))
  (destination (string-ascii 100))
  (weight uint)
  (contents (string-ascii 200))
)
  (let
    (
      (cargo-id (+ (var-get cargo-nonce) u1))
    )
    (asserts! (> weight u0) err-invalid-weight)
    (asserts! (is-authorized-authority tx-sender) err-unauthorized)
    
    (map-set cargos
      { cargo-id: cargo-id }
      {
        owner: tx-sender,
        origin: origin,
        destination: destination,
        weight: weight,
        contents: contents,
        status: status-registered,
        flight-id: none,
        registered-at: stacks-block-height,
        updated-at: stacks-block-height
      }
    )
    (var-set cargo-nonce cargo-id)
    (ok cargo-id)
  )
)

;; Create a new flight
(define-public (create-flight
  (flight-number (string-ascii 20))
  (airline (string-ascii 100))
  (origin (string-ascii 100))
  (destination (string-ascii 100))
  (departure-time uint)
  (arrival-time uint)
)
  (let
    (
      (flight-id (+ (var-get flight-nonce) u1))
    )
    (asserts! (is-authorized-authority tx-sender) err-unauthorized)
    (asserts! (< departure-time arrival-time) err-invalid-flight)
    
    (map-set flights
      { flight-id: flight-id }
      {
        flight-number: flight-number,
        airline: airline,
        origin: origin,
        destination: destination,
        departure-time: departure-time,
        arrival-time: arrival-time,
        created-by: tx-sender,
        created-at: stacks-block-height
      }
    )
    (var-set flight-nonce flight-id)
    (ok flight-id)
  )
)

;; Assign cargo to a flight
(define-public (assign-flight (cargo-id uint) (flight-id uint))
  (let
    (
      (cargo-data (unwrap! (map-get? cargos { cargo-id: cargo-id }) err-not-found))
      (flight-data (unwrap! (map-get? flights { flight-id: flight-id }) err-invalid-flight))
    )
    (asserts! (is-authorized-authority tx-sender) err-unauthorized)
    (asserts! (is-eq (get status cargo-data) status-registered) err-invalid-status)
    
    (map-set cargos
      { cargo-id: cargo-id }
      (merge cargo-data {
        flight-id: (some flight-id),
        updated-at: stacks-block-height
      })
    )
    
    (map-set flight-cargo-list
      { flight-id: flight-id, cargo-id: cargo-id }
      { loaded-at: stacks-block-height }
    )
    
    (ok true)
  )
)

;; Update cargo status
(define-public (update-cargo-status (cargo-id uint) (new-status uint))
  (let
    (
      (cargo-data (unwrap! (map-get? cargos { cargo-id: cargo-id }) err-not-found))
      (current-status (get status cargo-data))
    )
    (asserts! (is-authorized-authority tx-sender) err-unauthorized)
    (asserts! (is-valid-status-transition current-status new-status) err-invalid-status)
    
    (map-set cargos
      { cargo-id: cargo-id }
      (merge cargo-data {
        status: new-status,
        updated-at: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Issue certificate for cargo
(define-public (issue-certificate
  (cargo-id uint)
  (certificate-type (string-ascii 50))
  (validity-period uint)
)
  (let
    (
      (cargo-data (unwrap! (map-get? cargos { cargo-id: cargo-id }) err-cargo-not-registered))
      (certificate-id (+ (var-get certificate-nonce) u1))
    )
    (asserts! (is-authorized-authority tx-sender) err-unauthorized)
    
    (map-set certificates
      { certificate-id: certificate-id }
      {
        cargo-id: cargo-id,
        issuer: tx-sender,
        certificate-type: certificate-type,
        issued-at: stacks-block-height,
        valid-until: (+ stacks-block-height validity-period),
        verified: true
      }
    )
    
    (map-set cargo-certificates
      { cargo-id: cargo-id, certificate-id: certificate-id }
      { exists: true }
    )
    
    (var-set certificate-nonce certificate-id)
    (ok certificate-id)
  )
)

;; Add authorized authority
(define-public (add-authority (authority principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-none (map-get? authorities { authority: authority })) err-already-exists)
    
    (ok (map-set authorities
      { authority: authority }
      {
        name: name,
        authorized-by: tx-sender,
        authorized-at: stacks-block-height,
        active: true
      }
    ))
  )
)

;; Remove authority
(define-public (remove-authority (authority principal))
  (let
    (
      (authority-data (unwrap! (map-get? authorities { authority: authority }) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    
    (ok (map-set authorities
      { authority: authority }
      (merge authority-data { active: false })
    ))
  )
)

;; Verify certificate authenticity
(define-public (verify-certificate (certificate-id uint))
  (let
    (
      (cert-data (unwrap! (map-get? certificates { certificate-id: certificate-id }) err-invalid-certificate))
    )
    (ok (and
      (get verified cert-data)
      (> (get valid-until cert-data) stacks-block-height)
    ))
  )
)

;; Read-Only Functions

;; Get cargo information
(define-read-only (get-cargo-info (cargo-id uint))
  (ok (unwrap! (map-get? cargos { cargo-id: cargo-id }) err-not-found))
)

;; Get flight information
(define-read-only (get-flight-info (flight-id uint))
  (ok (unwrap! (map-get? flights { flight-id: flight-id }) err-not-found))
)

;; Get certificate information
(define-read-only (get-certificate (certificate-id uint))
  (ok (unwrap! (map-get? certificates { certificate-id: certificate-id }) err-not-found))
)

;; Check if principal is authority
(define-read-only (is-authority (authority principal))
  (match (map-get? authorities { authority: authority })
    authority-data (ok (get active authority-data))
    (ok false)
  )
)

;; Get authority information
(define-read-only (get-authority-info (authority principal))
  (ok (unwrap! (map-get? authorities { authority: authority }) err-not-found))
)

;; Get cargo status
(define-read-only (get-cargo-status (cargo-id uint))
  (match (map-get? cargos { cargo-id: cargo-id })
    cargo-data (ok (get status cargo-data))
    err-not-found
  )
)

;; Check if cargo is on flight
(define-read-only (is-cargo-on-flight (flight-id uint) (cargo-id uint))
  (ok (is-some (map-get? flight-cargo-list { flight-id: flight-id, cargo-id: cargo-id })))
)

;; Get certificate for cargo
(define-read-only (has-certificate (cargo-id uint) (certificate-id uint))
  (ok (is-some (map-get? cargo-certificates { cargo-id: cargo-id, certificate-id: certificate-id })))
)

;; Get current cargo nonce
(define-read-only (get-cargo-nonce)
  (ok (var-get cargo-nonce))
)

;; Get current certificate nonce
(define-read-only (get-certificate-nonce)
  (ok (var-get certificate-nonce))
)

;; Get current flight nonce
(define-read-only (get-flight-nonce)
  (ok (var-get flight-nonce))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: air-freight-registry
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

