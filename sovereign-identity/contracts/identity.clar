;; Self-Sovereign Identity Passport Smart Contract
;; Enables decentralized identity management with verifiable credentials

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PASSPORT_EXISTS (err u101))
(define-constant ERR_PASSPORT_NOT_FOUND (err u102))
(define-constant ERR_INVALID_VERIFIER (err u103))
(define-constant ERR_CREDENTIAL_EXISTS (err u104))
(define-constant ERR_CREDENTIAL_NOT_FOUND (err u105))
(define-constant ERR_EXPIRED (err u106))
(define-constant ERR_REVOKED (err u107))
(define-constant ERR_INVALID_INPUT (err u108))
(define-constant ERR_INVALID_PRINCIPAL (err u109))

;; Data Variables
(define-data-var passport-count uint u0)
(define-data-var credential-count uint u0)

;; Data Maps
(define-map passports
    principal
    {
        passport-id: (string-ascii 64),
        full-name: (string-utf8 100),
        date-of-birth: uint,
        nationality: (string-ascii 3),
        created-at: uint,
        updated-at: uint,
        is-active: bool,
        biometric-hash: (buff 32)
    }
)

(define-map credentials
    {holder: principal, credential-id: uint}
    {
        issuer: principal,
        credential-type: (string-ascii 50),
        data-hash: (buff 32),
        issued-at: uint,
        expires-at: uint,
        is-revoked: bool,
        metadata: (string-utf8 256)
    }
)

(define-map verifiers
    principal
    {
        name: (string-utf8 100),
        is-authorized: bool,
        registered-at: uint,
        verification-count: uint
    }
)

(define-map verification-requests
    {verifier: principal, holder: principal, nonce: uint}
    {
        credential-ids: (list 10 uint),
        requested-at: uint,
        status: (string-ascii 20),
        response-hash: (optional (buff 32))
    }
)

(define-map holder-credentials
    principal
    (list 50 uint)
)

(define-map passport-recovery
    principal
    {
        recovery-address: principal,
        set-at: uint
    }
)

;; Input Validation Functions
(define-private (is-valid-nationality (nat (string-ascii 3)))
    (and (>= (len nat) u2) (<= (len nat) u3))
)

(define-private (is-valid-date-of-birth (dob uint))
    (and (> dob u0) (< dob block-height))
)

(define-private (is-valid-biometric-hash (hash (buff 32)))
    (is-eq (len hash) u32)
)

(define-private (is-valid-name (name (string-utf8 100)))
    (and (> (len name) u0) (<= (len name) u100))
)

(define-private (is-valid-credential-type (cred-type (string-ascii 50)))
    (and (> (len cred-type) u0) (<= (len cred-type) u50))
)

(define-private (is-valid-data-hash (hash (buff 32)))
    (is-eq (len hash) u32)
)

(define-private (is-valid-validity-period (period uint))
    (and (> period u0) (<= period u5256000))
)

(define-private (is-valid-metadata (meta (string-utf8 256)))
    (<= (len meta) u256)
)

(define-private (is-valid-principal (addr principal))
    (not (is-eq addr CONTRACT_OWNER))
)

;; Read-Only Functions
(define-read-only (get-passport (holder principal))
    (map-get? passports holder)
)

(define-read-only (get-credential (holder principal) (credential-id uint))
    (map-get? credentials {holder: holder, credential-id: credential-id})
)

(define-read-only (get-verifier (verifier principal))
    (map-get? verifiers verifier)
)

(define-read-only (is-verifier-authorized (verifier principal))
    (match (map-get? verifiers verifier)
        verifier-data (get is-authorized verifier-data)
        false
    )
)

(define-read-only (get-holder-credentials (holder principal))
    (default-to (list) (map-get? holder-credentials holder))
)

(define-read-only (is-credential-valid (holder principal) (credential-id uint))
    (match (get-credential holder credential-id)
        cred (and 
            (not (get is-revoked cred))
            (> (get expires-at cred) block-height)
        )
        false
    )
)

(define-read-only (get-passport-count)
    (ok (var-get passport-count))
)

(define-read-only (get-credential-count)
    (ok (var-get credential-count))
)

(define-read-only (get-recovery-address (holder principal))
    (map-get? passport-recovery holder)
)

;; Public Functions - Passport Management
(define-public (create-passport 
    (passport-id (string-ascii 64))
    (full-name (string-utf8 100))
    (date-of-birth uint)
    (nationality (string-ascii 3))
    (biometric-hash (buff 32))
)
    (let (
        (holder tx-sender)
        (validated-dob (if (is-valid-date-of-birth date-of-birth) date-of-birth u0))
        (validated-nat (if (is-valid-nationality nationality) nationality ""))
        (validated-hash (if (is-valid-biometric-hash biometric-hash) biometric-hash 0x0000000000000000000000000000000000000000000000000000000000000000))
    )
        (asserts! (is-none (map-get? passports holder)) ERR_PASSPORT_EXISTS)
        (asserts! (> (len passport-id) u0) ERR_INVALID_INPUT)
        (asserts! (is-valid-name full-name) ERR_INVALID_INPUT)
        (asserts! (> validated-dob u0) ERR_INVALID_INPUT)
        (asserts! (> (len validated-nat) u0) ERR_INVALID_INPUT)
        (asserts! (not (is-eq validated-hash 0x0000000000000000000000000000000000000000000000000000000000000000)) ERR_INVALID_INPUT)
        
        (map-set passports holder {
            passport-id: passport-id,
            full-name: full-name,
            date-of-birth: validated-dob,
            nationality: validated-nat,
            created-at: block-height,
            updated-at: block-height,
            is-active: true,
            biometric-hash: validated-hash
        })
        
        (var-set passport-count (+ (var-get passport-count) u1))
        (ok true)
    )
)

(define-public (update-passport-info
    (full-name (string-utf8 100))
    (nationality (string-ascii 3))
)
    (let (
        (holder tx-sender)
        (validated-nat (if (is-valid-nationality nationality) nationality ""))
    )
        (asserts! (is-valid-name full-name) ERR_INVALID_INPUT)
        (asserts! (> (len validated-nat) u0) ERR_INVALID_INPUT)
        
        (match (map-get? passports holder)
            passport (begin
                (map-set passports holder (merge passport {
                    full-name: full-name,
                    nationality: validated-nat,
                    updated-at: block-height
                }))
                (ok true)
            )
            ERR_PASSPORT_NOT_FOUND
        )
    )
)

(define-public (deactivate-passport)
    (let ((holder tx-sender))
        (match (map-get? passports holder)
            passport (begin
                (map-set passports holder (merge passport {
                    is-active: false,
                    updated-at: block-height
                }))
                (ok true)
            )
            ERR_PASSPORT_NOT_FOUND
        )
    )
)

(define-public (set-recovery-address (recovery-addr principal))
    (let (
        (holder tx-sender)
        (validated-addr recovery-addr)
    )
        (asserts! (is-some (map-get? passports holder)) ERR_PASSPORT_NOT_FOUND)
        (asserts! (not (is-eq validated-addr holder)) ERR_INVALID_PRINCIPAL)
        (asserts! (not (is-eq validated-addr CONTRACT_OWNER)) ERR_INVALID_PRINCIPAL)
        
        (map-set passport-recovery holder {
            recovery-address: validated-addr,
            set-at: block-height
        })
        (ok true)
    )
)

(define-public (recover-passport (original-holder principal))
    (let ((recovery-info (unwrap! (map-get? passport-recovery original-holder) ERR_PASSPORT_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get recovery-address recovery-info)) ERR_UNAUTHORIZED)
        (match (map-get? passports original-holder)
            passport (begin
                (map-delete passports original-holder)
                (map-set passports tx-sender passport)
                (map-delete passport-recovery original-holder)
                (ok true)
            )
            ERR_PASSPORT_NOT_FOUND
        )
    )
)

;; Credential Management
(define-public (issue-credential
    (holder principal)
    (credential-type (string-ascii 50))
    (data-hash (buff 32))
    (validity-period uint)
    (metadata (string-utf8 256))
)
    (let (
        (issuer tx-sender)
        (credential-id (var-get credential-count))
        (holder-creds (default-to (list) (map-get? holder-credentials holder)))
        (validated-period (if (is-valid-validity-period validity-period) validity-period u0))
        (expiry-block (+ block-height validated-period))
        (validated-type (if (is-valid-credential-type credential-type) credential-type ""))
        (validated-hash (if (is-valid-data-hash data-hash) data-hash 0x0000000000000000000000000000000000000000000000000000000000000000))
        (validated-meta (if (is-valid-metadata metadata) metadata u""))
    )
        (asserts! (is-some (map-get? passports holder)) ERR_PASSPORT_NOT_FOUND)
        (asserts! (is-verifier-authorized issuer) ERR_INVALID_VERIFIER)
        (asserts! (not (is-eq holder CONTRACT_OWNER)) ERR_INVALID_PRINCIPAL)
        (asserts! (> (len validated-type) u0) ERR_INVALID_INPUT)
        (asserts! (not (is-eq validated-hash 0x0000000000000000000000000000000000000000000000000000000000000000)) ERR_INVALID_INPUT)
        (asserts! (> validated-period u0) ERR_INVALID_INPUT)
        
        (map-set credentials {holder: holder, credential-id: credential-id} {
            issuer: issuer,
            credential-type: validated-type,
            data-hash: validated-hash,
            issued-at: block-height,
            expires-at: expiry-block,
            is-revoked: false,
            metadata: validated-meta
        })
        
        (map-set holder-credentials holder (unwrap-panic (as-max-len? (append holder-creds credential-id) u50)))
        (var-set credential-count (+ credential-id u1))
        (ok credential-id)
    )
)

(define-public (revoke-credential (holder principal) (credential-id uint))
    (let (
        (validated-holder holder)
        (validated-cred-id credential-id)
        (cred-key {holder: validated-holder, credential-id: validated-cred-id})
    )
        (asserts! (not (is-eq validated-holder CONTRACT_OWNER)) ERR_INVALID_PRINCIPAL)
        
        (match (map-get? credentials cred-key)
            cred (begin
                (asserts! (is-eq tx-sender (get issuer cred)) ERR_UNAUTHORIZED)
                (map-set credentials cred-key (merge cred {is-revoked: true}))
                (ok true)
            )
            ERR_CREDENTIAL_NOT_FOUND
        )
    )
)

;; Verifier Management
(define-public (register-verifier (name (string-utf8 100)))
    (let (
        (verifier tx-sender)
        (validated-name (if (is-valid-name name) name u""))
    )
        (asserts! (is-none (map-get? verifiers verifier)) ERR_CREDENTIAL_EXISTS)
        (asserts! (> (len validated-name) u0) ERR_INVALID_INPUT)
        
        (map-set verifiers verifier {
            name: validated-name,
            is-authorized: false,
            registered-at: block-height,
            verification-count: u0
        })
        (ok true)
    )
)

(define-public (authorize-verifier (verifier principal))
    (let ((validated-verifier verifier))
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (not (is-eq validated-verifier CONTRACT_OWNER)) ERR_INVALID_PRINCIPAL)
        
        (match (map-get? verifiers validated-verifier)
            verifier-data (begin
                (map-set verifiers validated-verifier (merge verifier-data {is-authorized: true}))
                (ok true)
            )
            ERR_INVALID_VERIFIER
        )
    )
)

(define-public (revoke-verifier-authorization (verifier principal))
    (let ((validated-verifier verifier))
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (not (is-eq validated-verifier CONTRACT_OWNER)) ERR_INVALID_PRINCIPAL)
        
        (match (map-get? verifiers validated-verifier)
            verifier-data (begin
                (map-set verifiers validated-verifier (merge verifier-data {is-authorized: false}))
                (ok true)
            )
            ERR_INVALID_VERIFIER
        )
    )
)

;; Verification Functions
(define-public (request-verification
    (holder principal)
    (credential-ids (list 10 uint))
    (nonce uint)
)
    (let (
        (verifier tx-sender)
        (validated-holder holder)
        (validated-nonce nonce)
        (validated-creds credential-ids)
        (req-key {verifier: verifier, holder: validated-holder, nonce: validated-nonce})
    )
        (asserts! (is-verifier-authorized verifier) ERR_INVALID_VERIFIER)
        (asserts! (not (is-eq validated-holder CONTRACT_OWNER)) ERR_INVALID_PRINCIPAL)
        (asserts! (> validated-nonce u0) ERR_INVALID_INPUT)
        (asserts! (> (len validated-creds) u0) ERR_INVALID_INPUT)
        
        (map-set verification-requests req-key {
            credential-ids: validated-creds,
            requested-at: block-height,
            status: "pending",
            response-hash: none
        })
        (ok true)
    )
)

(define-public (respond-to-verification
    (verifier principal)
    (nonce uint)
    (response-hash (buff 32))
)
    (let (
        (holder tx-sender)
        (validated-verifier verifier)
        (validated-nonce nonce)
        (validated-hash (if (is-valid-data-hash response-hash) response-hash 0x0000000000000000000000000000000000000000000000000000000000000000))
        (req-key {verifier: validated-verifier, holder: holder, nonce: validated-nonce})
    )
        (asserts! (not (is-eq validated-verifier CONTRACT_OWNER)) ERR_INVALID_PRINCIPAL)
        (asserts! (> validated-nonce u0) ERR_INVALID_INPUT)
        (asserts! (not (is-eq validated-hash 0x0000000000000000000000000000000000000000000000000000000000000000)) ERR_INVALID_INPUT)
        
        (match (map-get? verification-requests req-key)
            req (begin
                (map-set verification-requests req-key
                    (merge req {
                        status: "completed",
                        response-hash: (some validated-hash)
                    })
                )
                (match (map-get? verifiers validated-verifier)
                    v-data (begin
                        (map-set verifiers validated-verifier 
                            (merge v-data {verification-count: (+ (get verification-count v-data) u1)})
                        )
                        (ok true)
                    )
                    (ok true)
                )
            )
            ERR_CREDENTIAL_NOT_FOUND
        )
    )
)

(define-read-only (verify-credentials (holder principal) (credential-ids (list 10 uint)))
    (ok (map check-credential-validity 
        (map make-credential-key 
            (list holder holder holder holder holder holder holder holder holder holder)
            credential-ids
        )
    ))
)

(define-private (make-credential-key (holder principal) (cred-id uint))
    {holder: holder, credential-id: cred-id}
)

(define-private (check-credential-validity (key {holder: principal, credential-id: uint}))
    (match (map-get? credentials key)
        cred {
            valid: (and (not (get is-revoked cred)) (> (get expires-at cred) block-height)),
            issuer: (get issuer cred),
            expires-at: (get expires-at cred)
        }
        {valid: false, issuer: CONTRACT_OWNER, expires-at: u0}
    )
)