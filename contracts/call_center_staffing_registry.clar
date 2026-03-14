;; title: call_center_staffing_registry
;; version: 1.0.0
;; summary: Smart contract for Call Center Staffing Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-INVALID-SHIFT u400)
(define-constant ERR-DUPLICATE-AGENT u409)
(define-constant ERR-SHIFT-CONFLICT u410)

(define-map agents
  { agent-id: principal }
  { name: (string-ascii 100), status: (string-ascii 20), hourly-rate: uint, registered-at: uint }
)

(define-map shifts
  { shift-id: uint }
  { agent: principal, start-time: uint, end-time: uint, call-count: uint, status: (string-ascii 20) }
)

(define-map agent-list
  { agent-num: uint }
  { agent-principal: principal }
)

(define-data-var shift-counter uint u0)
(define-data-var agent-counter uint u0)

(define-public (register-agent (name (string-ascii 100)) (hourly-rate uint))
  (let ((agent tx-sender))
    (if (is-some (map-get? agents { agent-id: agent }))
      (err ERR-DUPLICATE-AGENT)
      (begin
        (map-set agents
          { agent-id: agent }
          { name: name, status: "available", hourly-rate: hourly-rate, registered-at: burn-block-height }
        )
        (map-set agent-list
          { agent-num: (var-get agent-counter) }
          { agent-principal: agent }
        )
        (var-set agent-counter (+ (var-get agent-counter) u1))
        (ok agent)
      )
    )
  )
)

(define-public (clock-in-shift (agent principal) (start-time uint) (end-time uint))
  (if (not (is-eq tx-sender CONTRACT-OWNER))
    (err ERR-UNAUTHORIZED)
    (if (>= start-time end-time)
      (err ERR-INVALID-SHIFT)
      (if (is-none (map-get? agents { agent-id: agent }))
        (err ERR-NOT-FOUND)
        (let ((shift-id (var-get shift-counter)))
          (map-set shifts
            { shift-id: shift-id }
            { agent: agent, start-time: start-time, end-time: end-time, call-count: u0, status: "active" }
          )
          (var-set shift-counter (+ shift-id u1))
          (ok shift-id)
        )
      )
    )
  )
)

(define-public (update-shift-calls (shift-id uint) (call-count uint))
  (let ((shift (map-get? shifts { shift-id: shift-id })))
    (if (is-none shift)
      (err ERR-NOT-FOUND)
      (begin
        (map-set shifts
          { shift-id: shift-id }
          { agent: (get agent (unwrap-panic shift)), start-time: (get start-time (unwrap-panic shift)), end-time: (get end-time (unwrap-panic shift)), call-count: call-count, status: "active" }
        )
        (ok u1)
      )
    )
  )
)

(define-public (close-shift (shift-id uint))
  (if (not (is-eq tx-sender CONTRACT-OWNER))
    (err ERR-UNAUTHORIZED)
    (let ((shift (map-get? shifts { shift-id: shift-id })))
      (if (is-none shift)
        (err ERR-NOT-FOUND)
        (begin
          (map-set shifts
            { shift-id: shift-id }
            { agent: (get agent (unwrap-panic shift)), start-time: (get start-time (unwrap-panic shift)), end-time: (get end-time (unwrap-panic shift)), call-count: (get call-count (unwrap-panic shift)), status: "closed" }
          )
          (ok u1)
        )
      )
    )
  )
)

(define-read-only (get-agent-info (agent principal))
  (map-get? agents { agent-id: agent })
)

(define-read-only (get-shift-details (shift-id uint))
  (map-get? shifts { shift-id: shift-id })
)

(define-read-only (get-agent-count)
  (ok (var-get agent-counter))
)
