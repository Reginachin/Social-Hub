;; SocialHub: Decentralized Community Content Platform Smart Contract
;;
;; A blockchain-powered social media ecosystem enabling users to create, share, 
;; and monetize content through community voting, reputation-based governance, 
;; and STX economic incentives. Features democratic content curation, transparent 
;; reputation scoring, premium content promotion, and decentralized platform 
;; governance with community-driven monetization systems.

;; Error handling constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u1000))
(define-constant ERR-DUPLICATE-VOTE-ATTEMPT (err u1001))
(define-constant ERR-CONTENT-NOT-FOUND (err u1002))
(define-constant ERR-SELF-VOTING-PROHIBITED (err u1003))
(define-constant ERR-VOTE-WINDOW-CLOSED (err u1004))
(define-constant ERR-INVALID-INPUT-VALUE (err u1005))
(define-constant ERR-TRANSACTION-FAILED (err u1006))
(define-constant ERR-CONTENT-TOO-LONG (err u1007))
(define-constant ERR-DESCRIPTION-LIMIT-EXCEEDED (err u1008))
(define-constant ERR-INVALID-CONTENT-ID (err u1009))
(define-constant ERR-REQUIRED-FIELD-EMPTY (err u1010))

;; Platform configuration constants
(define-constant default-fee-rate u5)
(define-constant min-reputation-for-promotion u10)
(define-constant vote-window-duration u10)
(define-constant max-platform-fee u20)
(define-constant max-user-reputation u1000)
(define-constant min-boost-amount u100000)
(define-constant max-category-length u20)
(define-constant max-description-length u50)

;; Content metadata storage
(define-map published-content
  { content-id: uint }
  {
    author: principal,
    created-at: uint,
    upvotes: uint,
    category: (string-ascii 20),
    is-active: bool
  }
)

;; User voting activity tracking
(define-map user-votes
  { voter: principal, content-id: uint }
  { voted-at: uint }
)

;; User profile and statistics
(define-map user-profiles
  { user-address: principal }
  {
    reputation-score: uint,
    content-count: uint,
    votes-cast: uint,
    joined-at: uint
  }
)

;; Featured content showcase
(define-map featured-content
  { content-id: uint }
  {
    featured-at: uint,
    description: (string-ascii 50)
  }
)

;; Platform state variables
(define-data-var platform-admin principal tx-sender)
(define-data-var next-content-id uint u0)
(define-data-var platform-fee-rate uint default-fee-rate)
(define-data-var promotion-reputation-threshold uint min-reputation-for-promotion)

;; Content validation helper function
(define-private (get-active-content (content-id uint))
  (let ((content-data (map-get? published-content { content-id: content-id })))
    (if (is-some content-data)
      (let ((content-info (unwrap-panic content-data)))
        (if (get is-active content-info)
          (ok content-info)
          ERR-CONTENT-NOT-FOUND
        )
      )
      ERR-CONTENT-NOT-FOUND
    )
  )
)

;; User profile initialization helper
(define-private (ensure-user-profile (user-address principal))
  (if (is-none (map-get? user-profiles { user-address: user-address }))
    (map-set user-profiles
      { user-address: user-address }
      {
        reputation-score: u0,
        content-count: u0,
        votes-cast: u0,
        joined-at: block-height
      }
    )
    true
  )
)

;; Content information retrieval
(define-read-only (get-content-details (content-id uint))
  (map-get? published-content { content-id: content-id })
)

;; Check if user has voted on content
(define-read-only (has-user-voted (voter principal) (content-id uint))
  (is-some (map-get? user-votes { voter: voter, content-id: content-id }))
)

;; User profile information retrieval
(define-read-only (get-user-profile (user-address principal))
  (default-to
    {
      reputation-score: u0,
      content-count: u0,
      votes-cast: u0,
      joined-at: block-height
    }
    (map-get? user-profiles { user-address: user-address })
  )
)

;; Total platform content count
(define-read-only (get-total-content-count)
  (var-get next-content-id)
)

;; Check if content is featured
(define-read-only (is-content-featured (content-id uint))
  (is-some (map-get? featured-content { content-id: content-id }))
)

;; Get current platform fee rate
(define-read-only (get-platform-fee-rate)
  (var-get platform-fee-rate)
)

;; Get platform administrator
(define-read-only (get-platform-admin)
  (var-get platform-admin)
)

;; Get reputation threshold for promotions
(define-read-only (get-promotion-threshold)
  (var-get promotion-reputation-threshold)
)

;; Content discovery placeholder
(define-read-only (discover-trending-content (category (string-ascii 20)) (limit uint))
  (err "Content discovery requires external indexing service")
)

;; Create new content post
(define-public (create-content (content-category (string-ascii 20)))
  (begin
    ;; Input validation
    (asserts! (> (len content-category) u0) ERR-REQUIRED-FIELD-EMPTY)
    (asserts! (<= (len content-category) max-category-length) ERR-CONTENT-TOO-LONG)
    
    (let
      (
        (new-content-id (var-get next-content-id))
        (author tx-sender)
        (current-time block-height)
        (author-profile (get-user-profile author))
      )
      
      ;; Initialize author profile
      (ensure-user-profile author)
      
      ;; Increment content ID counter
      (var-set next-content-id (+ new-content-id u1))
      
      ;; Store content metadata
      (map-set published-content
        { content-id: new-content-id }
        {
          author: author,
          created-at: current-time,
          upvotes: u0,
          category: content-category,
          is-active: true
        }
      )
      
      ;; Update author statistics
      (map-set user-profiles
        { user-address: author }
        {
          reputation-score: (get reputation-score author-profile),
          content-count: (+ (get content-count author-profile) u1),
          votes-cast: (get votes-cast author-profile),
          joined-at: (get joined-at author-profile)
        }
      )
      
      (ok new-content-id)
    )
  )
)

;; Deactivate content
(define-public (deactivate-content (content-id uint))
  (begin
    ;; Validate content ID
    (asserts! (and (>= content-id u0) 
                  (< content-id (var-get next-content-id))) 
              ERR-INVALID-CONTENT-ID)
    
    (let
      (
        (requester tx-sender)
        (content-info (unwrap! (get-content-details content-id) ERR-CONTENT-NOT-FOUND))
        (is-author (is-eq requester (get author content-info)))
        (is-admin (is-eq requester (var-get platform-admin)))
      )
      
      ;; Authorization check
      (asserts! (or is-author is-admin) ERR-UNAUTHORIZED-ACCESS)
      
      ;; Update content status
      (map-set published-content
        { content-id: content-id }
        (merge content-info { is-active: false })
      )
      
      ;; Remove from featured content if necessary
      (if (is-content-featured content-id)
        (map-delete featured-content { content-id: content-id })
        true
      )
      
      (ok true)
    )
  )
)

;; Reactivate content (author only)
(define-public (reactivate-content (content-id uint))
  (begin
    ;; Validate content ID
    (asserts! (and (>= content-id u0) 
                  (< content-id (var-get next-content-id))) 
              ERR-INVALID-CONTENT-ID)
    
    (let
      (
        (requester tx-sender)
        (content-info (unwrap! (get-content-details content-id) ERR-CONTENT-NOT-FOUND))
      )
      
      ;; Author authorization check
      (asserts! (is-eq requester (get author content-info)) ERR-UNAUTHORIZED-ACCESS)
      
      ;; Reactivate content
      (map-set published-content
        { content-id: content-id }
        (merge content-info { is-active: true })
      )
      
      (ok true)
    )
  )
)

;; Submit upvote for content
(define-public (upvote-content (content-id uint))
  (begin
    ;; Validate content ID
    (asserts! (and (>= content-id u0) 
                  (< content-id (var-get next-content-id))) 
              ERR-INVALID-CONTENT-ID)
    
    ;; Verify content is active
    (let ((content-check (get-active-content content-id)))
      (match content-check
        content-info
        (let
          (
            (voter tx-sender)
            (author (get author content-info))
            (current-time block-height)
            (voter-profile (get-user-profile voter))
            (author-profile (get-user-profile author))
          )
          
          ;; Prevent self-voting
          (asserts! (not (is-eq voter author)) ERR-SELF-VOTING-PROHIBITED)
          
          ;; Prevent duplicate voting
          (asserts! (not (has-user-voted voter content-id)) ERR-DUPLICATE-VOTE-ATTEMPT)
          
          ;; Initialize profiles
          (ensure-user-profile voter)
          (ensure-user-profile author)
          
          ;; Record vote
          (map-set user-votes
            { voter: voter, content-id: content-id }
            { voted-at: current-time }
          )
          
          ;; Increment upvote count
          (map-set published-content
            { content-id: content-id }
            (merge content-info { upvotes: (+ (get upvotes content-info) u1) })
          )
          
          ;; Increase author reputation
          (map-set user-profiles
            { user-address: author }
            {
              reputation-score: (+ (get reputation-score author-profile) u1),
              content-count: (get content-count author-profile),
              votes-cast: (get votes-cast author-profile),
              joined-at: (get joined-at author-profile)
            }
          )
          
          ;; Update voter statistics
          (map-set user-profiles
            { user-address: voter }
            {
              reputation-score: (get reputation-score voter-profile),
              content-count: (get content-count voter-profile),
              votes-cast: (+ (get votes-cast voter-profile) u1),
              joined-at: (get joined-at voter-profile)
            }
          )
          
          (ok true)
        )
        error (err error)
      )
    )
  )
)

;; Remove upvote from content
(define-public (remove-upvote (content-id uint))
  (begin
    ;; Validate content ID
    (asserts! (and (>= content-id u0) 
                  (< content-id (var-get next-content-id))) 
              ERR-INVALID-CONTENT-ID)
    
    ;; Verify content is active
    (let ((content-check (get-active-content content-id)))
      (match content-check
        content-info
        (let
          (
            (voter tx-sender)
            (author (get author content-info))
            (vote-record (unwrap! (map-get? user-votes { voter: voter, content-id: content-id }) ERR-CONTENT-NOT-FOUND))
            (current-time block-height)
            (voter-profile (get-user-profile voter))
            (author-profile (get-user-profile author))
          )
          
          ;; Check vote window
          (asserts! (< (- current-time (get voted-at vote-record)) vote-window-duration) ERR-VOTE-WINDOW-CLOSED)
          
          ;; Remove vote record
          (map-delete user-votes { voter: voter, content-id: content-id })
          
          ;; Decrease upvote count
          (map-set published-content
            { content-id: content-id }
            (merge content-info { upvotes: (- (get upvotes content-info) u1) })
          )
          
          ;; Decrease author reputation
          (map-set user-profiles
            { user-address: author }
            {
              reputation-score: (- (get reputation-score author-profile) u1),
              content-count: (get content-count author-profile),
              votes-cast: (get votes-cast author-profile),
              joined-at: (get joined-at author-profile)
            }
          )
          
          ;; Update voter statistics
          (map-set user-profiles
            { user-address: voter }
            {
              reputation-score: (get reputation-score voter-profile),
              content-count: (get content-count voter-profile),
              votes-cast: (- (get votes-cast voter-profile) u1),
              joined-at: (get joined-at voter-profile)
            }
          )
          
          (ok true)
        )
        error (err error)
      )
    )
  )
)

;; Feature content with reputation check
(define-public (feature-content (content-id uint) (feature-description (string-ascii 50)))
  (begin
    ;; Input validation
    (asserts! (and (>= content-id u0) 
                  (< content-id (var-get next-content-id))) 
              ERR-INVALID-CONTENT-ID)
    (asserts! (> (len feature-description) u0) ERR-REQUIRED-FIELD-EMPTY)
    (asserts! (<= (len feature-description) max-description-length) ERR-DESCRIPTION-LIMIT-EXCEEDED)
    
    ;; Verify content is active
    (let ((content-check (get-active-content content-id)))
      (match content-check
        content-info
        (let
          (
            (requester tx-sender)
            (is-admin (is-eq requester (var-get platform-admin)))
            (user-profile (get-user-profile requester))
            (user-reputation (get reputation-score user-profile))
          )
          
          ;; Check authorization
          (asserts! (or is-admin (>= user-reputation (var-get promotion-reputation-threshold))) ERR-UNAUTHORIZED-ACCESS)
          
          ;; Add to featured content
          (map-set featured-content
            { content-id: content-id }
            {
              featured-at: block-height,
              description: feature-description
            }
          )
          
          (ok true)
        )
        error (err error)
      )
    )
  )
)

;; Remove content from featured status (admin only)
(define-public (unfeature-content (content-id uint))
  (begin
    ;; Validate content ID
    (asserts! (and (>= content-id u0) 
                  (< content-id (var-get next-content-id))) 
              ERR-INVALID-CONTENT-ID)
    
    ;; Admin authorization check
    (asserts! (is-eq tx-sender (var-get platform-admin)) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Verify content exists
    (asserts! (is-some (get-content-details content-id)) ERR-CONTENT-NOT-FOUND)
    
    ;; Remove from featured content
    (map-delete featured-content { content-id: content-id })
    
    (ok true)
  )
)

;; Boost content with STX payment
(define-public (boost-content (content-id uint) (boost-amount uint))
  (begin
    ;; Input validation
    (asserts! (and (>= content-id u0) 
                  (< content-id (var-get next-content-id))) 
              ERR-INVALID-CONTENT-ID)
    (asserts! (>= boost-amount min-boost-amount) ERR-INVALID-INPUT-VALUE)
    
    ;; Verify content is active
    (let ((content-check (get-active-content content-id)))
      (match content-check
        content-info
        (let
          (
            (booster tx-sender)
            (platform-fee (/ (* boost-amount (var-get platform-fee-rate)) u100))
            (author-share (- boost-amount platform-fee))
            (author (get author content-info))
          )
          
          ;; Transfer author share
          (unwrap! (stx-transfer? author-share booster author) ERR-TRANSACTION-FAILED)
          
          ;; Transfer platform fee
          (unwrap! (stx-transfer? platform-fee booster (var-get platform-admin)) ERR-TRANSACTION-FAILED)
          
          ;; Auto-feature boosted content
          (map-set featured-content
            { content-id: content-id }
            {
              featured-at: block-height,
              description: "Boosted premium content"
            }
          )
          
          (ok true)
        )
        error (err error)
      )
    )
  )
)

;; Update platform fee rate (admin only)
(define-public (set-platform-fee-rate (new-fee-rate uint))
  (begin
    ;; Admin authorization check
    (asserts! (is-eq tx-sender (var-get platform-admin)) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate fee rate
    (asserts! (<= new-fee-rate max-platform-fee) ERR-INVALID-INPUT-VALUE)
    
    ;; Update fee rate
    (var-set platform-fee-rate new-fee-rate)
    
    (ok true)
  )
)

;; Update promotion reputation threshold (admin only)
(define-public (set-promotion-threshold (new-threshold uint))
  (begin
    ;; Admin authorization check
    (asserts! (is-eq tx-sender (var-get platform-admin)) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate threshold
    (asserts! (<= new-threshold max-user-reputation) ERR-INVALID-INPUT-VALUE)
    
    ;; Update threshold
    (var-set promotion-reputation-threshold new-threshold)
    
    (ok true)
  )
)

;; Transfer admin privileges (admin only)
(define-public (transfer-admin (new-admin principal))
  (begin
    ;; Admin authorization check
    (asserts! (is-eq tx-sender (var-get platform-admin)) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate new admin address
    (asserts! (not (is-eq new-admin 'SP000000000000000000002Q6VF78)) ERR-INVALID-INPUT-VALUE)
    
    ;; Transfer admin privileges
    (var-set platform-admin new-admin)
    
    (ok true)
  )
)

;; Initialize platform with custom admin
(define-public (initialize-platform (initial-admin principal))
  (begin
    ;; Current admin authorization check
    (asserts! (is-eq tx-sender (var-get platform-admin)) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate admin address
    (asserts! (not (is-eq initial-admin 'SP000000000000000000002Q6VF78)) ERR-INVALID-INPUT-VALUE)
    
    ;; Set initial admin if different from deployer
    (if (not (is-eq (var-get platform-admin) initial-admin))
      (var-set platform-admin initial-admin)
      true
    )
    
    (ok true)
  )
)