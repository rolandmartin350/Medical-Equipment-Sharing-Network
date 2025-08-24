;; Medical Equipment Cost Allocation Contract
;; Handles billing, cost distribution, and payment tracking

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-INVOICE-NOT-FOUND (err u501))
(define-constant ERR-INVOICE-EXISTS (err u502))
(define-constant ERR-INSUFFICIENT-BALANCE (err u503))
(define-constant ERR-INVALID-AMOUNT (err u504))
(define-constant ERR-INVALID-STATUS (err u505))
(define-constant ERR-PAYMENT-NOT-FOUND (err u506))
(define-constant ERR-ALREADY-PAID (err u507))
(define-constant ERR-INVALID-DATE (err u508))
(define-constant ERR-INVALID-INPUT (err u509))
(define-constant ERR-DISPUTE-EXISTS (err u510))

;; Invoice types
(define-constant TYPE-EQUIPMENT-USAGE u1)
(define-constant TYPE-MAINTENANCE u2)
(define-constant TYPE-TRAINING u3)
(define-constant TYPE-EMERGENCY-DEPLOYMENT u4)
(define-constant TYPE-ADMINISTRATIVE u5)

;; Invoice status
(define-constant STATUS-PENDING u1)
(define-constant STATUS-SENT u2)
(define-constant STATUS-PAID u3)
(define-constant STATUS-OVERDUE u4)
(define-constant STATUS-DISPUTED u5)
(define-constant STATUS-CANCELLED u6)

;; Payment status
(define-constant PAYMENT-PENDING u1)
(define-constant PAYMENT-COMPLETED u2)
(define-constant PAYMENT-FAILED u3)
(define-constant PAYMENT-REFUNDED u4)

;; Cost allocation methods
(define-constant ALLOCATION-EQUAL u1)
(define-constant ALLOCATION-USAGE-BASED u2)
(define-constant ALLOCATION-OWNERSHIP-BASED u3)
(define-constant ALLOCATION-CUSTOM u4)

;; Data structures
(define-map invoices
  { invoice-id: (string-ascii 50) }
  {
    invoice-type: uint,
    from-hospital: principal,
    to-hospital: principal,
    amount: uint,
    status: uint,
    due-date: uint,
    description: (string-ascii 300),
    reference-id: (string-ascii 50), ;; Equipment ID, maintenance ID, etc.
    allocation-method: uint,
    created-at: uint,
    updated-at: uint,
    paid-at: uint
  }
)

(define-map payments
  { payment-id: (string-ascii 50) }
  {
    invoice-id: (string-ascii 50),
    payer: principal,
    amount: uint,
    payment-date: uint,
    status: uint,
    transaction-hash: (string-ascii 100),
    notes: (string-ascii 200)
  }
)

(define-map hospital-balances
  { hospital-id: principal }
  {
    total-owed: uint,
    total-receivable: uint,
    available-balance: uint,
    last-updated: uint
  }
)

(define-map cost-sharing-rules
  { rule-id: (string-ascii 50) }
  {
    equipment-type: (string-ascii 50),
    cost-type: uint,
    allocation-method: uint,
    base-rate: uint,
    usage-multiplier: uint,
    active: bool,
    created-by: principal,
    created-at: uint
  }
)

(define-map usage-records
  { record-id: (string-ascii 50) }
  {
    equipment-id: (string-ascii 50),
    hospital-id: principal,
    usage-hours: uint,
    usage-date: uint,
    cost-per-hour: uint,
    total-cost: uint,
    billed: bool
  }
)

(define-map payment-disputes
  { dispute-id: (string-ascii 50) }
  {
    invoice-id: (string-ascii 50),
    disputing-hospital: principal,
    dispute-reason: (string-ascii 300),
    disputed-amount: uint,
    status: uint,
    filed-at: uint,
    resolved-at: uint,
    resolution: (string-ascii 300)
  }
)

(define-map monthly-statements
  { hospital-id: principal, month: uint, year: uint }
  {
    total-charges: uint,
    total-payments: uint,
    net-balance: uint,
    generated-at: uint
  }
)

;; Data variables
(define-data-var total-invoices uint u0)
(define-data-var total-payments uint u0)
(define-data-var total-disputes uint u0)
(define-data-var system-fund uint u0)
(define-data-var late-payment-fee-rate uint u5) ;; 5% default
(define-data-var payment-grace-period uint u2016) ;; ~2 weeks in blocks

;; Private functions
(define-private (is-valid-invoice-type (invoice-type uint))
  (or
    (is-eq invoice-type TYPE-EQUIPMENT-USAGE)
    (or
      (is-eq invoice-type TYPE-MAINTENANCE)
      (or
        (is-eq invoice-type TYPE-TRAINING)
        (or
          (is-eq invoice-type TYPE-EMERGENCY-DEPLOYMENT)
          (is-eq invoice-type TYPE-ADMINISTRATIVE)
        )
      )
    )
  )
)

(define-private (is-valid-status (status uint))
  (or
    (is-eq status STATUS-PENDING)
    (or
      (is-eq status STATUS-SENT)
      (or
        (is-eq status STATUS-PAID)
        (or
          (is-eq status STATUS-OVERDUE)
          (or
            (is-eq status STATUS-DISPUTED)
            (is-eq status STATUS-CANCELLED)
          )
        )
      )
    )
  )
)

(define-private (calculate-late-fee (amount uint) (days-overdue uint))
  (if (> days-overdue u0)
    (/ (* amount (var-get late-payment-fee-rate) days-overdue) (* u100 u365))
    u0
  )
)

(define-private (update-hospital-balance (hospital-id principal) (amount-change int) (is-receivable bool))
  (let (
    (current-balance (default-to
      { total-owed: u0, total-receivable: u0, available-balance: u0, last-updated: u0 }
      (map-get? hospital-balances { hospital-id: hospital-id })
    ))
  )
    (if is-receivable
      (map-set hospital-balances
        { hospital-id: hospital-id }
        (merge current-balance {
          total-receivable: (if (> amount-change 0)
            (+ (get total-receivable current-balance) (to-uint amount-change))
            (- (get total-receivable current-balance) (to-uint (- amount-change)))
          ),
          last-updated: block-height
        })
      )
      (map-set hospital-balances
        { hospital-id: hospital-id }
        (merge current-balance {
          total-owed: (if (> amount-change 0)
            (+ (get total-owed current-balance) (to-uint amount-change))
            (- (get total-owed current-balance) (to-uint (- amount-change)))
          ),
          last-updated: block-height
        })
      )
    )
  )
)

(define-private (distribute-costs-equally (total-cost uint) (hospital-count uint))
  (/ total-cost hospital-count)
)

(define-private (calculate-usage-based-cost (equipment-id (string-ascii 50)) (hospital-id principal) (total-cost uint))
  ;; Simplified calculation - in practice would use actual usage data
  (/ total-cost u2) ;; Placeholder: split evenly between 2 hospitals
)

;; Public functions

;; Create cost sharing rule
(define-public (create-cost-sharing-rule
  (rule-id (string-ascii 50))
  (equipment-type (string-ascii 50))
  (cost-type uint)
  (allocation-method uint)
  (base-rate uint)
  (usage-multiplier uint)
)
  (let ((hospital-id tx-sender))
    (asserts! (is-none (map-get? cost-sharing-rules { rule-id: rule-id })) ERR-INVOICE-EXISTS)
    (asserts! (> (len rule-id) u0) ERR-INVALID-INPUT)
    (asserts! (> (len equipment-type) u0) ERR-INVALID-INPUT)
    (asserts! (is-valid-invoice-type cost-type) ERR-INVALID-INPUT)
    (asserts! (> base-rate u0) ERR-INVALID-AMOUNT)

    (map-set cost-sharing-rules
      { rule-id: rule-id }
      {
        equipment-type: equipment-type,
        cost-type: cost-type,
        allocation-method: allocation-method,
        base-rate: base-rate,
        usage-multiplier: usage-multiplier,
        active: true,
        created-by: hospital-id,
        created-at: block-height
      }
    )

    (ok rule-id)
  )
)

;; Record equipment usage for billing
(define-public (record-usage
  (record-id (string-ascii 50))
  (equipment-id (string-ascii 50))
  (usage-hours uint)
  (cost-per-hour uint)
)
  (let (
    (hospital-id tx-sender)
    (total-cost (* usage-hours cost-per-hour))
  )
    (asserts! (> (len record-id) u0) ERR-INVALID-INPUT)
    (asserts! (> (len equipment-id) u0) ERR-INVALID-INPUT)
    (asserts! (> usage-hours u0) ERR-INVALID-INPUT)
    (asserts! (> cost-per-hour u0) ERR-INVALID-AMOUNT)

    (map-set usage-records
      { record-id: record-id }
      {
        equipment-id: equipment-id,
        hospital-id: hospital-id,
        usage-hours: usage-hours,
        usage-date: block-height,
        cost-per-hour: cost-per-hour,
        total-cost: total-cost,
        billed: false
      }
    )

    (ok record-id)
  )
)

;; Create invoice
(define-public (create-invoice
  (invoice-id (string-ascii 50))
  (invoice-type uint)
  (to-hospital principal)
  (amount uint)
  (due-date uint)
  (description (string-ascii 300))
  (reference-id (string-ascii 50))
  (allocation-method uint)
)
  (let ((from-hospital tx-sender))
    (asserts! (is-none (map-get? invoices { invoice-id: invoice-id })) ERR-INVOICE-EXISTS)
    (asserts! (> (len invoice-id) u0) ERR-INVALID-INPUT)
    (asserts! (is-valid-invoice-type invoice-type) ERR-INVALID-INPUT)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (> due-date block-height) ERR-INVALID-DATE)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)

    (map-set invoices
      { invoice-id: invoice-id }
      {
        invoice-type: invoice-type,
        from-hospital: from-hospital,
        to-hospital: to-hospital,
        amount: amount,
        status: STATUS-PENDING,
        due-date: due-date,
        description: description,
        reference-id: reference-id,
        allocation-method: allocation-method,
        created-at: block-height,
        updated-at: block-height,
        paid-at: u0
      }
    )

    ;; Update hospital balances
    (update-hospital-balance from-hospital (to-int amount) true) ;; Receivable
    (update-hospital-balance to-hospital (to-int amount) false) ;; Owed

    (var-set total-invoices (+ (var-get total-invoices) u1))
    (ok invoice-id)
  )
)

;; Send invoice (mark as sent)
(define-public (send-invoice (invoice-id (string-ascii 50)))
  (let (
    (invoice-data (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR-INVOICE-NOT-FOUND))
    (hospital-id tx-sender)
  )
    (asserts! (is-eq (get from-hospital invoice-data) hospital-id) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status invoice-data) STATUS-PENDING) ERR-INVALID-STATUS)

    (map-set invoices
      { invoice-id: invoice-id }
      (merge invoice-data {
        status: STATUS-SENT,
        updated-at: block-height
      })
    )

    (ok true)
  )
)

;; Make payment
(define-public (make-payment
  (payment-id (string-ascii 50))
  (invoice-id (string-ascii 50))
  (amount uint)
  (transaction-hash (string-ascii 100))
)
  (let (
    (payer tx-sender)
    (invoice-data (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR-INVOICE-NOT-FOUND))
  )
    (asserts! (is-eq (get to-hospital invoice-data) payer) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status invoice-data) STATUS-SENT) ERR-INVALID-STATUS)
    (asserts! (is-eq amount (get amount invoice-data)) ERR-INVALID-AMOUNT)
    (asserts! (> (len payment-id) u0) ERR-INVALID-INPUT)

    ;; Record payment
    (map-set payments
      { payment-id: payment-id }
      {
        invoice-id: invoice-id,
        payer: payer,
        amount: amount,
        payment-date: block-height,
        status: PAYMENT-COMPLETED,
        transaction-hash: transaction-hash,
        notes: ""
      }
    )

    ;; Update invoice status
    (map-set invoices
      { invoice-id: invoice-id }
      (merge invoice-data {
        status: STATUS-PAID,
        paid-at: block-height,
        updated-at: block-height
      })
    )

    ;; Update hospital balances
    (update-hospital-balance (get from-hospital invoice-data) (to-int (- amount)) true) ;; Reduce receivable
    (update-hospital-balance payer (to-int (- amount)) false) ;; Reduce owed

    (var-set total-payments (+ (var-get total-payments) u1))
    (ok payment-id)
  )
)

;; File payment dispute
(define-public (file-dispute
  (dispute-id (string-ascii 50))
  (invoice-id (string-ascii 50))
  (dispute-reason (string-ascii 300))
  (disputed-amount uint)
)
  (let (
    (disputing-hospital tx-sender)
    (invoice-data (unwrap! (map-get? invoices { invoice-id: invoice-id }) ERR-INVOICE-NOT-FOUND))
  )
    (asserts! (is-eq (get to-hospital invoice-data) disputing-hospital) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? payment-disputes { dispute-id: dispute-id })) ERR-DISPUTE-EXISTS)
    (asserts! (> (len dispute-id) u0) ERR-INVALID-INPUT)
    (asserts! (> (len dispute-reason) u0) ERR-INVALID-INPUT)
    (asserts! (<= disputed-amount (get amount invoice-data)) ERR-INVALID-AMOUNT)

    (map-set payment-disputes
      { dispute-id: dispute-id }
      {
        invoice-id: invoice-id,
        disputing-hospital: disputing-hospital,
        dispute-reason: dispute-reason,
        disputed-amount: disputed-amount,
        status: STATUS-DISPUTED,
        filed-at: block-height,
        resolved-at: u0,
        resolution: ""
      }
    )

    ;; Update invoice status
    (map-set invoices
      { invoice-id: invoice-id }
      (merge invoice-data {
        status: STATUS-DISPUTED,
        updated-at: block-height
      })
    )

    (var-set total-disputes (+ (var-get total-disputes) u1))
    (ok dispute-id)
  )
)

;; Resolve dispute
(define-public (resolve-dispute
  (dispute-id (string-ascii 50))
  (resolution (string-ascii 300))
  (adjustment-amount uint)
)
  (let (
    (dispute-data (unwrap! (map-get? payment-disputes { dispute-id: dispute-id }) ERR-PAYMENT-NOT-FOUND))
    (invoice-data (unwrap! (map-get? invoices { invoice-id: (get invoice-id dispute-data) }) ERR-INVOICE-NOT-FOUND))
    (resolver tx-sender)
  )
    ;; For simplicity, allowing the invoice creator to resolve disputes
    (asserts! (is-eq (get from-hospital invoice-data) resolver) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status dispute-data) STATUS-DISPUTED) ERR-INVALID-STATUS)
    (asserts! (> (len resolution) u0) ERR-INVALID-INPUT)

    (map-set payment-disputes
      { dispute-id: dispute-id }
      (merge dispute-data {
        status: STATUS-PAID, ;; Resolved
        resolved-at: block-height,
        resolution: resolution
      })
    )

    ;; Adjust invoice amount if needed
    (if (> adjustment-amount u0)
      (map-set invoices
        { invoice-id: (get invoice-id dispute-data) }
        (merge invoice-data {
          amount: (- (get amount invoice-data) adjustment-amount),
          status: STATUS-SENT,
          updated-at: block-height
        })
      )
      (map-set invoices
        { invoice-id: (get invoice-id dispute-data) }
        (merge invoice-data {
          status: STATUS-SENT,
          updated-at: block-height
        })
      )
    )

    (ok true)
  )
)

;; Generate monthly statement
(define-public (generate-monthly-statement (month uint) (year uint))
  (let (
    (hospital-id tx-sender)
    (balance-data (default-to
      { total-owed: u0, total-receivable: u0, available-balance: u0, last-updated: u0 }
      (map-get? hospital-balances { hospital-id: hospital-id })
    ))
  )
    (asserts! (<= month u12) ERR-INVALID-INPUT)
    (asserts! (> year u2020) ERR-INVALID-INPUT)

    (map-set monthly-statements
      { hospital-id: hospital-id, month: month, year: year }
      {
        total-charges: (get total-owed balance-data),
        total-payments: u0, ;; Would calculate from payment history
        net-balance: (- (get total-owed balance-data) (get total-receivable balance-data)),
        generated-at: block-height
      }
    )

    (ok true)
  )
)

;; Read-only functions

;; Get invoice details
(define-read-only (get-invoice (invoice-id (string-ascii 50)))
  (map-get? invoices { invoice-id: invoice-id })
)

;; Get payment details
(define-read-only (get-payment (payment-id (string-ascii 50)))
  (map-get? payments { payment-id: payment-id })
)

;; Get hospital balance
(define-read-only (get-hospital-balance (hospital-id principal))
  (map-get? hospital-balances { hospital-id: hospital-id })
)

;; Get cost sharing rule
(define-read-only (get-cost-sharing-rule (rule-id (string-ascii 50)))
  (map-get? cost-sharing-rules { rule-id: rule-id })
)

;; Get usage record
(define-read-only (get-usage-record (record-id (string-ascii 50)))
  (map-get? usage-records { record-id: record-id })
)

;; Get dispute details
(define-read-only (get-dispute (dispute-id (string-ascii 50)))
  (map-get? payment-disputes { dispute-id: dispute-id })
)

;; Get monthly statement
(define-read-only (get-monthly-statement (hospital-id principal) (month uint) (year uint))
  (map-get? monthly-statements { hospital-id: hospital-id, month: month, year: year })
)

;; Get total counts
(define-read-only (get-total-invoices)
  (var-get total-invoices)
)

(define-read-only (get-total-payments)
  (var-get total-payments)
)

(define-read-only (get-total-disputes)
  (var-get total-disputes)
)

;; Get system fund balance
(define-read-only (get-system-fund)
  (var-get system-fund)
)

;; Get late payment fee rate
(define-read-only (get-late-payment-fee-rate)
  (var-get late-payment-fee-rate)
)
