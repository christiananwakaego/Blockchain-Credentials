;; Educational Credential Registry Smart Contract
;; A blockchain-based system for managing verifiable educational credentials and skill endorsements
;; Enables learners to build portable, immutable records of their learning achievements
;; while maintaining full ownership and control over their educational data

;; Error codes for access control and validation
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-CREDENTIAL-NOT-FOUND (err u101))
(define-constant ERR-ISSUER-INVALID (err u102))
(define-constant ERR-CREDENTIAL-ALREADY-EXISTS (err u103))
(define-constant ERR-INVALID-INPUT-DATA (err u104))
(define-constant ERR-PERMISSION-DENIED (err u105))
(define-constant ERR-VERIFICATION-MISMATCH (err u106))
(define-constant ERR-PORTFOLIO-MISSING (err u107))
(define-constant ERR-ENDORSEMENT-DUPLICATE (err u108))
(define-constant ERR-SKILL-UNREGISTERED (err u109))
(define-constant ERR-PRINCIPAL-INVALID (err u110))

;; Input validation boundaries
(define-constant min-credential-title-length u3)
(define-constant max-credential-title-length u100)
(define-constant min-description-length u10)
(define-constant max-description-length u500)
(define-constant max-skills-per-credential u20)
(define-constant max-proficiency-level u10)
(define-constant min-proficiency-level u1)

;; Administrative control
(define-constant contract-administrator tx-sender)

;; Storage for educational credentials
(define-map educational-credentials
    {credential-identifier: uint}
    {
        credential-owner: principal,
        issuing-institution: principal,
        credential-title: (string-ascii 100),
        credential-description: (string-ascii 500),
        date-completed: uint,
        verification-signature: (buff 32),
        associated-skills: (list 20 (string-ascii 50)),
        credential-category: (string-ascii 50),
        verification-status: bool,
        timestamp-created: uint
    }
)

;; Individual learner portfolios organizing all credentials
(define-map learner-credential-portfolios
    {portfolio-owner: principal}
    {
        credential-count: uint,
        credential-identifiers: (list 100 uint),
        is-publicly-visible: bool,
        portfolio-created-at: uint,
        portfolio-updated-at: uint
    }
)

;; Registry of authorized credential issuers
(define-map verified-credential-issuers
    {issuer-address: principal}
    {
        institution-name: (string-ascii 100),
        issuer-active-status: bool,
        authorization-timestamp: uint,
        credentials-issued-count: uint
    }
)

;; Standardized skill definitions for consistency
(define-map standardized-skills-registry
    {skill-identifier: (string-ascii 50)}
    {
        skill-category: (string-ascii 30),
        skill-description: (string-ascii 200),
        registration-timestamp: uint
    }
)

;; Peer-to-peer skill endorsements for validation
(define-map peer-skill-endorsements
    {endorsed-learner: principal, endorsed-skill: (string-ascii 50), endorsing-peer: principal}
    {
        proficiency-level: uint,
        endorsement-comment: (string-ascii 200),
        endorsement-timestamp: uint
    }
)

;; Global state counters
(define-data-var credential-id-counter uint u1)
(define-data-var portfolio-total-count uint u0)
(define-data-var registered-skills-count uint u0)

;; Validates that string length falls within acceptable range
(define-private (validate-string-length (input-string (string-ascii 500)) (minimum-length uint) (maximum-length uint))
    (let ((string-length (len input-string)))
        (and (>= string-length minimum-length) (<= string-length maximum-length))
    )
)

;; Ensures proficiency level is within valid range
(define-private (validate-proficiency-level (proficiency-value uint))
    (and (>= proficiency-value min-proficiency-level) (<= proficiency-value max-proficiency-level))
)

;; Checks that principal address is valid and not zero address
(define-private (validate-principal-address (address-to-check principal))
    (not (is-eq address-to-check 'SP000000000000000000002Q6VF78))
)

;; Validates verification signature has content
(define-private (validate-verification-signature (signature-hash (buff 32)))
    (> (len signature-hash) u0)
)

;; Ensures credential category is properly formatted
(define-private (validate-credential-category (category-name (string-ascii 50)))
    (and (> (len category-name) u0) (<= (len category-name) u50))
)

;; Validates endorsement comment length
(define-private (validate-endorsement-comment (comment-text (string-ascii 200)))
    (and (<= (len comment-text) u200) (>= (len comment-text) u0))
)

;; Registers an institution as authorized credential issuer
(define-public (register-credential-issuer (institution-name (string-ascii 100)))
    (begin
        (asserts! (validate-string-length institution-name u3 u100) ERR-INVALID-INPUT-DATA)
        (asserts! (is-none (map-get? verified-credential-issuers {issuer-address: tx-sender})) ERR-CREDENTIAL-ALREADY-EXISTS)
        (map-set verified-credential-issuers 
            {issuer-address: tx-sender}
            {
                institution-name: institution-name,
                issuer-active-status: true,
                authorization-timestamp: block-height,
                credentials-issued-count: u0
            }
        )
        (ok true)
    )
)

;; Initializes a new learner portfolio with visibility settings
(define-public (initialize-learner-portfolio (should-be-public bool))
    (let ((existing-portfolio (map-get? learner-credential-portfolios {portfolio-owner: tx-sender})))
        (asserts! (is-none existing-portfolio) ERR-CREDENTIAL-ALREADY-EXISTS)
        (map-set learner-credential-portfolios
            {portfolio-owner: tx-sender}
            {
                credential-count: u0,
                credential-identifiers: (list),
                is-publicly-visible: should-be-public,
                portfolio-created-at: block-height,
                portfolio-updated-at: block-height
            }
        )
        (var-set portfolio-total-count (+ (var-get portfolio-total-count) u1))
        (ok true)
    )
)

;; Issues a new educational credential to a learner
(define-public (issue-educational-credential 
    (recipient-learner principal)
    (credential-title (string-ascii 100))
    (credential-description (string-ascii 500))
    (completion-timestamp uint)
    (verification-signature (buff 32))
    (skill-list (list 20 (string-ascii 50)))
    (credential-category (string-ascii 50))
)
    (let (
        (new-credential-id (var-get credential-id-counter))
        (issuer-details (map-get? verified-credential-issuers {issuer-address: tx-sender}))
    )
        ;; Verify issuer is authorized and active
        (asserts! (is-some issuer-details) ERR-ISSUER-INVALID)
        (asserts! (get issuer-active-status (unwrap! issuer-details ERR-ISSUER-INVALID)) ERR-ISSUER-INVALID)
        
        ;; Validate all input parameters
        (asserts! (validate-principal-address recipient-learner) ERR-PRINCIPAL-INVALID)
        (asserts! (validate-string-length credential-title min-credential-title-length max-credential-title-length) ERR-INVALID-INPUT-DATA)
        (asserts! (validate-string-length credential-description min-description-length max-description-length) ERR-INVALID-INPUT-DATA)
        (asserts! (<= (len skill-list) max-skills-per-credential) ERR-INVALID-INPUT-DATA)
        (asserts! (<= completion-timestamp block-height) ERR-INVALID-INPUT-DATA)
        (asserts! (validate-verification-signature verification-signature) ERR-INVALID-INPUT-DATA)
        (asserts! (validate-credential-category credential-category) ERR-INVALID-INPUT-DATA)
        
        ;; Verify learner has an existing portfolio
        (let ((recipient-portfolio (map-get? learner-credential-portfolios {portfolio-owner: recipient-learner})))
            (asserts! (is-some recipient-portfolio) ERR-PORTFOLIO-MISSING)
            
            ;; Store the new credential
            (map-set educational-credentials
                {credential-identifier: new-credential-id}
                {
                    credential-owner: recipient-learner,
                    issuing-institution: tx-sender,
                    credential-title: credential-title,
                    credential-description: credential-description,
                    date-completed: completion-timestamp,
                    verification-signature: verification-signature,
                    associated-skills: skill-list,
                    credential-category: credential-category,
                    verification-status: true,
                    timestamp-created: block-height
                }
            )
            
            ;; Update the learner's portfolio
            (let ((current-portfolio-data (unwrap! recipient-portfolio ERR-PORTFOLIO-MISSING)))
                (map-set learner-credential-portfolios
                    {portfolio-owner: recipient-learner}
                    (merge current-portfolio-data {
                        credential-count: (+ (get credential-count current-portfolio-data) u1),
                        credential-identifiers: (unwrap! (as-max-len? (append (get credential-identifiers current-portfolio-data) new-credential-id) u100) ERR-INVALID-INPUT-DATA),
                        portfolio-updated-at: block-height
                    })
                )
            )
        )
        
        ;; Update issuer statistics
        (let ((current-issuer-data (unwrap! issuer-details ERR-ISSUER-INVALID)))
            (map-set verified-credential-issuers
                {issuer-address: tx-sender}
                (merge current-issuer-data {
                    credentials-issued-count: (+ (get credentials-issued-count current-issuer-data) u1)
                })
            )
        )
        
        ;; Increment global credential counter
        (var-set credential-id-counter (+ new-credential-id u1))
        (ok new-credential-id)
    )
)

;; Adds a new skill to the standardized registry
(define-public (add-skill-to-registry 
    (skill-identifier (string-ascii 50))
    (skill-category (string-ascii 30))
    (skill-description (string-ascii 200))
)
    (begin
        (asserts! (validate-string-length skill-identifier u2 u50) ERR-INVALID-INPUT-DATA)
        (asserts! (validate-string-length skill-category u2 u30) ERR-INVALID-INPUT-DATA)
        (asserts! (validate-string-length skill-description u5 u200) ERR-INVALID-INPUT-DATA)
        (asserts! (is-none (map-get? standardized-skills-registry {skill-identifier: skill-identifier})) ERR-CREDENTIAL-ALREADY-EXISTS)
        
        (map-set standardized-skills-registry
            {skill-identifier: skill-identifier}
            {
                skill-category: skill-category,
                skill-description: skill-description,
                registration-timestamp: block-height
            }
        )
        (var-set registered-skills-count (+ (var-get registered-skills-count) u1))
        (ok true)
    )
)

;; Creates a peer endorsement for a learner's skill
(define-public (create-skill-endorsement 
    (learner-to-endorse principal)
    (skill-name (string-ascii 50))
    (proficiency-rating uint)
    (endorsement-comment (string-ascii 200))
)
    (begin
        ;; Validate all input parameters
        (asserts! (validate-principal-address learner-to-endorse) ERR-PRINCIPAL-INVALID)
        (asserts! (validate-proficiency-level proficiency-rating) ERR-INVALID-INPUT-DATA)
        (asserts! (is-some (map-get? standardized-skills-registry {skill-identifier: skill-name})) ERR-SKILL-UNREGISTERED)
        (asserts! (not (is-eq learner-to-endorse tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-endorsement-comment endorsement-comment) ERR-INVALID-INPUT-DATA)
        
        (let ((endorsement-key {endorsed-learner: learner-to-endorse, endorsed-skill: skill-name, endorsing-peer: tx-sender}))
            (asserts! (is-none (map-get? peer-skill-endorsements endorsement-key)) ERR-ENDORSEMENT-DUPLICATE)
            
            (map-set peer-skill-endorsements
                endorsement-key
                {
                    proficiency-level: proficiency-rating,
                    endorsement-comment: endorsement-comment,
                    endorsement-timestamp: block-height
                }
            )
        )
        (ok true)
    )
)

;; Verifies a credential using its signature
(define-public (verify-credential-authenticity (credential-id uint) (provided-signature (buff 32)))
    (let ((credential-data (map-get? educational-credentials {credential-identifier: credential-id})))
        (asserts! (is-some credential-data) ERR-CREDENTIAL-NOT-FOUND)
        (let ((credential-details (unwrap! credential-data ERR-CREDENTIAL-NOT-FOUND)))
            (asserts! (is-eq (get verification-signature credential-details) provided-signature) ERR-VERIFICATION-MISMATCH)
            (ok {
                is-valid: true,
                issuer: (get issuing-institution credential-details),
                learner: (get credential-owner credential-details),
                title: (get credential-title credential-details),
                completion-date: (get date-completed credential-details)
            })
        )
    )
)

;; Updates portfolio visibility settings
(define-public (modify-portfolio-visibility (should-be-public bool))
    (let ((owner-portfolio (map-get? learner-credential-portfolios {portfolio-owner: tx-sender})))
        (asserts! (is-some owner-portfolio) ERR-PORTFOLIO-MISSING)
        (let ((current-portfolio-data (unwrap! owner-portfolio ERR-PORTFOLIO-MISSING)))
            (map-set learner-credential-portfolios
                {portfolio-owner: tx-sender}
                (merge current-portfolio-data {
                    is-publicly-visible: should-be-public,
                    portfolio-updated-at: block-height
                })
            )
        )
        (ok true)
    )
)

;; Retrieves complete credential information
(define-read-only (fetch-credential-details (credential-id uint))
    (map-get? educational-credentials {credential-identifier: credential-id})
)

;; Retrieves a learner's complete portfolio
(define-read-only (fetch-learner-portfolio (learner-address principal))
    (map-get? learner-credential-portfolios {portfolio-owner: learner-address})
)

;; Retrieves information about a credential issuer
(define-read-only (fetch-issuer-details (issuer-address principal))
    (map-get? verified-credential-issuers {issuer-address: issuer-address})
)

;; Retrieves skill definition from registry
(define-read-only (fetch-skill-details (skill-identifier (string-ascii 50)))
    (map-get? standardized-skills-registry {skill-identifier: skill-identifier})
)

;; Retrieves a specific skill endorsement
(define-read-only (fetch-skill-endorsement (learner-address principal) (skill-identifier (string-ascii 50)) (endorser-address principal))
    (map-get? peer-skill-endorsements {endorsed-learner: learner-address, endorsed-skill: skill-identifier, endorsing-peer: endorser-address})
)

;; Checks if a portfolio is publicly visible
(define-read-only (check-portfolio-visibility (learner-address principal))
    (match (map-get? learner-credential-portfolios {portfolio-owner: learner-address})
        portfolio-data (get is-publicly-visible portfolio-data)
        false
    )
)

;; Retrieves overall contract statistics
(define-read-only (fetch-platform-statistics)
    {
        total-credentials: (- (var-get credential-id-counter) u1),
        total-portfolios: (var-get portfolio-total-count),
        total-registered-skills: (var-get registered-skills-count)
    }
)

;; Deactivates an authorized issuer (admin only)
(define-public (deactivate-credential-issuer (issuer-to-deactivate principal))
    (begin
        (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-principal-address issuer-to-deactivate) ERR-PRINCIPAL-INVALID)
        
        (let ((issuer-details (map-get? verified-credential-issuers {issuer-address: issuer-to-deactivate})))
            (asserts! (is-some issuer-details) ERR-ISSUER-INVALID)
            (let ((current-issuer-data (unwrap! issuer-details ERR-ISSUER-INVALID)))
                (map-set verified-credential-issuers
                    {issuer-address: issuer-to-deactivate}
                    (merge current-issuer-data {issuer-active-status: false})
                )
            )
        )
        (ok true)
    )
)