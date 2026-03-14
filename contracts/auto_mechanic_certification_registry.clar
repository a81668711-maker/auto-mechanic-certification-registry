;; title: auto_mechanic_certification_registry
;; version: 1.0.0
;; summary: Smart contract for Auto Mechanic Certification Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-CERTIFIED u409)
(define-constant ERR-INVALID-CERT u400)
(define-constant CONTRACT-OWNER tx-sender)

(define-map mechanics
  { mechanic-id: principal }
  {
    name: (string-ascii 100),
    specialization: (string-ascii 100),
    certified: bool,
    certification-date: uint,
    license-number: (string-ascii 50)
  }
)

(define-map certifications
  { cert-id: uint }
  {
    mechanic: principal,
    cert-type: (string-ascii 50),
    issued-date: uint,
    expiry-date: uint,
    status: (string-ascii 20)
  }
)

(define-data-var cert-counter uint u0)
(define-data-var total-mechanics uint u0)

(define-public (register-mechanic (name (string-ascii 100)) (specialization (string-ascii 100)) (license-number (string-ascii 50)))
  (let ((existing (map-get? mechanics { mechanic-id: tx-sender })))
    (if (is-some existing)
      (err ERR-ALREADY-CERTIFIED)
      (begin
        (map-set mechanics
          { mechanic-id: tx-sender }
          {
            name: name,
            specialization: specialization,
            certified: false,
            certification-date: u0,
            license-number: license-number
          }
        )
        (var-set total-mechanics (+ (var-get total-mechanics) u1))
        (ok true)
      )
    )
  )
)

(define-public (issue-certification (mechanic principal) (cert-type (string-ascii 50)) (years-valid uint))
  (let (
    (cert-id (var-get cert-counter))
    (expiry (+ burn-block-height (* years-valid u52560)))
  )
    (if (not (is-eq tx-sender CONTRACT-OWNER))
      (err ERR-UNAUTHORIZED)
      (begin
        (map-set certifications
          { cert-id: cert-id }
          {
            mechanic: mechanic,
            cert-type: cert-type,
            issued-date: burn-block-height,
            expiry-date: expiry,
            status: "active"
          }
        )
        (var-set cert-counter (+ cert-id u1))
        (ok cert-id)
      )
    )
  )
)

(define-public (update-mechanic-status (certified bool))
  (let ((mechanic-record (map-get? mechanics { mechanic-id: tx-sender })))
    (if (is-none mechanic-record)
      (err ERR-NOT-FOUND)
      (begin
        (map-set mechanics
          { mechanic-id: tx-sender }
          (merge
            (unwrap-panic mechanic-record)
            {
              certified: certified,
              certification-date: (if certified burn-block-height u0)
            }
          )
        )
        (ok true)
      )
    )
  )
)

(define-public (revoke-certification (cert-id uint))
  (let ((cert (map-get? certifications { cert-id: cert-id })))
    (if (not (is-eq tx-sender CONTRACT-OWNER))
      (err ERR-UNAUTHORIZED)
      (if (is-none cert)
        (err ERR-NOT-FOUND)
        (begin
          (map-set certifications
            { cert-id: cert-id }
            (merge
              (unwrap-panic cert)
              { status: "revoked" }
            )
          )
          (ok true)
        )
      )
    )
  )
)

(define-read-only (get-mechanic-info (mechanic principal))
  (map-get? mechanics { mechanic-id: mechanic })
)

(define-read-only (get-certification (cert-id uint))
  (map-get? certifications { cert-id: cert-id })
)

(define-read-only (get-total-mechanics)
  (ok (var-get total-mechanics))
)
