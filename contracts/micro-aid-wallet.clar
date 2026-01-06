;; AidFi - Decentralized Micro-Aid Wallets
;; A peer-to-peer emergency assistance platform for creating aid wallets,
;; requesting emergency help, and contributing to others in need.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-request-inactive (err u106))
(define-constant err-request-expired (err u107))
(define-constant err-wallet-frozen (err u108))
(define-constant err-invalid-params (err u109))
(define-constant err-goal-reached (err u110))
(define-constant err-active-request (err u111))

;; Data Variables
(define-data-var total-wallets uint u0)
(define-data-var total-requests uint u0)
(define-data-var total-contributions uint u0)
(define-data-var platform-fee-percentage uint u2) ;; 2% platform fee
(define-data-var minimum-contribution uint u1000000) ;; 1 STX minimum

;; Data Maps

;; Aid Wallet Storage
(define-map aid-wallets
  principal
  {
    owner: principal,
    balance: uint,
    total-received: uint,
    total-requested: uint,
    requests-made: uint,
    contributions-made: uint,
    reputation-score: uint,
    max-request-amount: uint,
    is-frozen: bool,
    created-at: uint,
    last-request-at: uint
  }
)

;; Aid Request Storage
(define-map aid-requests
  uint
  {
    request-id: uint,
    requester: principal,
    amount-requested: uint,
    amount-received: uint,
    reason: (string-ascii 256),
    verification-data: (string-ascii 128),
    status: (string-ascii 20),
    contributors-count: uint,
    created-at: uint,
    expires-at: uint,
    fulfilled-at: uint
  }
)

;; Contribution Storage
(define-map contributions
  { request-id: uint, contributor: principal }
  {
    amount: uint,
    timestamp: uint,
    message: (string-ascii 128)
  }
)

;; User Request Tracking
(define-map user-requests
  { user: principal, index: uint }
  uint
)

;; User Contribution Tracking
(define-map user-contributions
  { user: principal, index: uint }
  { request-id: uint, amount: uint }
)

;; Request Status Tracking
(define-map active-requests
  principal
  uint
)

;; Read-only Functions

(define-read-only (get-wallet (user principal))
  (map-get? aid-wallets user)
)

(define-read-only (get-request (request-id uint))
  (map-get? aid-requests request-id)
)

(define-read-only (get-contribution (request-id uint) (contributor principal))
  (map-get? contributions { request-id: request-id, contributor: contributor })
)

(define-read-only (get-user-request (user principal) (index uint))
  (map-get? user-requests { user: user, index: index })
)

(define-read-only (get-user-contribution (user principal) (index uint))
  (map-get? user-contributions { user: user, index: index })
)

(define-read-only (get-active-request (user principal))
  (map-get? active-requests user)
)

(define-read-only (get-total-wallets)
  (var-get total-wallets)
)

(define-read-only (get-total-requests)
  (var-get total-requests)
)

(define-read-only (get-total-contributions)
  (var-get total-contributions)
)

(define-read-only (get-platform-fee-percentage)
  (var-get platform-fee-percentage)
)

(define-read-only (get-minimum-contribution)
  (var-get minimum-contribution)
)

(define-read-only (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-read-only (is-wallet-registered (user principal))
  (is-some (map-get? aid-wallets user))
)

(define-read-only (is-request-active (request-id uint))
  (match (map-get? aid-requests request-id)
    request (is-eq (get status request) "active")
    false
  )
)

(define-read-only (get-request-progress (request-id uint))
  (match (map-get? aid-requests request-id)
    request {
      requested: (get amount-requested request),
      received: (get amount-received request),
      percentage: (/ (* (get amount-received request) u100) (get amount-requested request)),
      remaining: (- (get amount-requested request) (get amount-received request))
    }
    { requested: u0, received: u0, percentage: u0, remaining: u0 }
  )
)

;; Public Functions

;; Register a new aid wallet
(define-public (register-wallet (max-request-amount uint))
  (let
    (
      (caller tx-sender)
      (current-block stacks-block-height)
    )
    (asserts! (is-none (map-get? aid-wallets caller)) err-already-exists)
    (asserts! (> max-request-amount u0) err-invalid-amount)
    (map-set aid-wallets caller {
      owner: caller,
      balance: u0,
      total-received: u0,
      total-requested: u0,
      requests-made: u0,
      contributions-made: u0,
      reputation-score: u100,
      max-request-amount: max-request-amount,
      is-frozen: false,
      created-at: current-block,
      last-request-at: u0
    })
    (var-set total-wallets (+ (var-get total-wallets) u1))
    (ok true)
  )
)

;; Create an emergency aid request
(define-public (create-aid-request 
  (amount uint) 
  (reason (string-ascii 256)) 
  (verification-data (string-ascii 128))
  (duration-blocks uint)
)
  (let
    (
      (caller tx-sender)
      (current-block stacks-block-height)
      (wallet (unwrap! (map-get? aid-wallets caller) err-not-found))
      (request-id (var-get total-requests))
    )
    (asserts! (not (get is-frozen wallet)) err-wallet-frozen)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount (get max-request-amount wallet)) err-invalid-params)
    (asserts! (> duration-blocks u0) err-invalid-params)
    (asserts! (is-none (map-get? active-requests caller)) err-active-request)
    
    (map-set aid-requests request-id {
      request-id: request-id,
      requester: caller,
      amount-requested: amount,
      amount-received: u0,
      reason: reason,
      verification-data: verification-data,
      status: "active",
      contributors-count: u0,
      created-at: current-block,
      expires-at: (+ current-block duration-blocks),
      fulfilled-at: u0
    })
    
    (map-set user-requests 
      { user: caller, index: (get requests-made wallet) }
      request-id
    )
    
    (map-set active-requests caller request-id)
    
    (map-set aid-wallets caller (merge wallet {
      requests-made: (+ (get requests-made wallet) u1),
      total-requested: (+ (get total-requested wallet) amount),
      last-request-at: current-block
    }))
    
    (var-set total-requests (+ request-id u1))
    (ok request-id)
  )
)

;; Contribute to an aid request
(define-public (contribute-to-request (request-id uint) (amount uint) (message (string-ascii 128)))
  (let
    (
      (caller tx-sender)
      (current-block stacks-block-height)
      (request (unwrap! (map-get? aid-requests request-id) err-not-found))
      (requester (get requester request))
      (requester-wallet (unwrap! (map-get? aid-wallets requester) err-not-found))
      (contributor-wallet (unwrap! (map-get? aid-wallets caller) err-not-found))
      (platform-fee (calculate-platform-fee amount))
      (net-amount (- amount platform-fee))
      (new-amount-received (+ (get amount-received request) net-amount))
    )
    (asserts! (is-eq (get status request) "active") err-request-inactive)
    (asserts! (<= current-block (get expires-at request)) err-request-expired)
    (asserts! (>= amount (var-get minimum-contribution)) err-invalid-amount)
    (asserts! (not (is-eq caller requester)) err-invalid-params)
    (asserts! (<= new-amount-received (get amount-requested request)) err-goal-reached)
    
    ;; Transfer STX from contributor to contract
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    
    ;; Record contribution
    (map-set contributions
      { request-id: request-id, contributor: caller }
      {
        amount: amount,
        timestamp: current-block,
        message: message
      }
    )
    
    ;; Update contributor tracking
    (map-set user-contributions
      { user: caller, index: (get contributions-made contributor-wallet) }
      { request-id: request-id, amount: amount }
    )
    
    ;; Update contributor wallet
    (map-set aid-wallets caller (merge contributor-wallet {
      contributions-made: (+ (get contributions-made contributor-wallet) u1),
      reputation-score: (+ (get reputation-score contributor-wallet) u5)
    }))
    
    ;; Update request
    (map-set aid-requests request-id (merge request {
      amount-received: new-amount-received,
      contributors-count: (+ (get contributors-count request) u1)
    }))
    
    ;; Update requester wallet balance
    (map-set aid-wallets requester (merge requester-wallet {
      balance: (+ (get balance requester-wallet) net-amount),
      total-received: (+ (get total-received requester-wallet) net-amount)
    }))
    
    (var-set total-contributions (+ (var-get total-contributions) u1))
    
    ;; Check if goal is reached and complete request
    (if (>= new-amount-received (get amount-requested request))
      (begin
        (map-set aid-requests request-id (merge request {
          status: "fulfilled",
          fulfilled-at: current-block,
          amount-received: new-amount-received
        }))
        (map-delete active-requests requester)
        (map-set aid-wallets requester (merge requester-wallet {
          reputation-score: (+ (get reputation-score requester-wallet) u10)
        }))
        (ok true)
      )
      (ok true)
    )
  )
)

;; Withdraw funds from wallet
(define-public (withdraw-funds (amount uint))
  (let
    (
      (caller tx-sender)
      (wallet (unwrap! (map-get? aid-wallets caller) err-not-found))
    )
    (asserts! (>= (get balance wallet) amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX from contract to user
    (try! (as-contract (stx-transfer? amount tx-sender caller)))
    
    ;; Update wallet balance
    (map-set aid-wallets caller (merge wallet {
      balance: (- (get balance wallet) amount)
    }))
    
    (ok true)
  )
)

;; Cancel an active request
(define-public (cancel-request (request-id uint))
  (let
    (
      (caller tx-sender)
      (current-block stacks-block-height)
      (request (unwrap! (map-get? aid-requests request-id) err-not-found))
    )
    (asserts! (is-eq caller (get requester request)) err-unauthorized)
    (asserts! (is-eq (get status request) "active") err-request-inactive)
    (asserts! (is-eq (get amount-received request) u0) err-invalid-params)
    
    (map-set aid-requests request-id (merge request {
      status: "cancelled"
    }))
    
    (map-delete active-requests caller)
    (ok true)
  )
)

;; Update wallet max request amount
(define-public (update-max-request-amount (new-max uint))
  (let
    (
      (caller tx-sender)
      (wallet (unwrap! (map-get? aid-wallets caller) err-not-found))
    )
    (asserts! (> new-max u0) err-invalid-amount)
    (map-set aid-wallets caller (merge wallet {
      max-request-amount: new-max
    }))
    (ok true)
  )
)

;; Freeze wallet (owner only)
(define-public (freeze-wallet (user principal))
  (let
    (
      (wallet (unwrap! (map-get? aid-wallets user) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set aid-wallets user (merge wallet {
      is-frozen: true
    }))
    (ok true)
  )
)

;; Unfreeze wallet (owner only)
(define-public (unfreeze-wallet (user principal))
  (let
    (
      (wallet (unwrap! (map-get? aid-wallets user) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set aid-wallets user (merge wallet {
      is-frozen: false
    }))
    (ok true)
  )
)

;; Update platform fee (owner only)
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u10) err-invalid-params)
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

;; Update minimum contribution (owner only)
(define-public (update-minimum-contribution (new-minimum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-minimum u0) err-invalid-amount)
    (var-set minimum-contribution new-minimum)
    (ok true)
  )
)

;; title: micro-aid-wallet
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

