(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-NOT-FOUND (err u404))

(define-map customer-requirements
  { customer-id: principal }
  {
    company-name: (string-ascii 100),
    industry: (string-ascii 50),
    system-modules-needed: uint,
    go-live-target: uint,
    requirements-doc-status: (string-ascii 20),
    signed-off: bool,
    created-date: uint
  }
)

(define-map system-configuration
  { customer-id: principal, config-id: uint }
  {
    config-name: (string-ascii 100),
    module-name: (string-ascii 50),
    data-format: (string-ascii 30),
    field-mappings: uint,
    status: (string-ascii 20),
    configured-date: uint
  }
)

(define-map data-migration-tracking
  { migration-id: uint }
  {
    customer-id: principal,
    source-system: (string-ascii 50),
    records-to-migrate: uint,
    records-migrated: uint,
    validation-status: (string-ascii 20),
    migration-date: uint
  }
)

(define-map training-completion
  { customer-id: principal, user-id: principal }
  {
    training-module: (string-ascii 100),
    completion-status: (string-ascii 20),
    score: uint,
    certification-issued: bool,
    completion-date: uint
  }
)

(define-map onboarding-status
  { customer-id: principal }
  {
    overall-phase: (string-ascii 30),
    percent-complete: uint,
    requirements-done: bool,
    configuration-done: bool,
    migration-done: bool,
    training-done: bool,
    last-updated: uint
  }
)

(define-data-var next-config-id uint u1)
(define-data-var next-migration-id uint u1)

(define-public (create-requirements (customer-id principal) (company (string-ascii 100)) (industry (string-ascii 50)) (modules uint) (target uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? customer-requirements { customer-id: customer-id })) ERR-ALREADY-EXISTS)
    (map-set customer-requirements
      { customer-id: customer-id }
      {
        company-name: company,
        industry: industry,
        system-modules-needed: modules,
        go-live-target: target,
        requirements-doc-status: "draft",
        signed-off: false,
        created-date: u0
      }
    )
    (ok true)
  )
)

(define-public (configure-system (customer-id principal) (config-name (string-ascii 100)) (module (string-ascii 50)) (format (string-ascii 30)) (mappings uint))
  (let ((config-id (var-get next-config-id)))
    (begin
      (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
      (map-set system-configuration
        { customer-id: customer-id, config-id: config-id }
        {
          config-name: config-name,
          module-name: module,
          data-format: format,
          field-mappings: mappings,
          status: "configured",
          configured-date: u0
        }
      )
      (var-set next-config-id (+ config-id u1))
      (ok config-id)
    )
  )
)

(define-public (start-data-migration (customer-id principal) (source (string-ascii 50)) (record-count uint))
  (let ((migration-id (var-get next-migration-id)))
    (begin
      (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
      (map-set data-migration-tracking
        { migration-id: migration-id }
        {
          customer-id: customer-id,
          source-system: source,
          records-to-migrate: record-count,
          records-migrated: u0,
          validation-status: "pending",
          migration-date: u0
        }
      )
      (var-set next-migration-id (+ migration-id u1))
      (ok migration-id)
    )
  )
)

(define-public (record-training-completion (customer-id principal) (user-id principal) (module (string-ascii 100)) (score uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (let ((cert (if (>= score u70) true false)))
      (map-set training-completion
        { customer-id: customer-id, user-id: user-id }
        {
          training-module: module,
          completion-status: "completed",
          score: score,
          certification-issued: cert,
          completion-date: u0
        }
      )
    )
    (ok true)
  )
)

(define-public (update-onboarding-status (customer-id principal) (phase (string-ascii 30)) (percent uint) (req-done bool) (config-done bool) (mig-done bool) (train-done bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set onboarding-status
      { customer-id: customer-id }
      {
        overall-phase: phase,
        percent-complete: percent,
        requirements-done: req-done,
        configuration-done: config-done,
        migration-done: mig-done,
        training-done: train-done,
        last-updated: u0
      }
    )
    (ok true)
  )
)

(define-read-only (get-requirements (customer-id principal))
  (map-get? customer-requirements { customer-id: customer-id })
)

(define-read-only (get-onboarding-status (customer-id principal))
  (map-get? onboarding-status { customer-id: customer-id })
)

(define-read-only (get-training-status (customer-id principal) (user-id principal))
  (map-get? training-completion { customer-id: customer-id, user-id: user-id })
)

