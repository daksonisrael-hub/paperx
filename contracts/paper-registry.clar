;; PaperX Paper Registry Core Contract
;; Manages research paper NFT creation, authorship verification, and metadata

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-paper (err u104))
(define-constant err-not-author (err u105))
(define-constant err-invalid-hash (err u106))

;; Data Variables
(define-data-var paper-counter uint u0)
(define-data-var total-authors uint u0)

;; NFT Definition
(define-non-fungible-token research-paper uint)

;; Data Maps
(define-map papers
  { paper-id: uint }
  {
    title: (string-ascii 200),
    primary-author: principal,
    content-hash: (buff 32),
    abstract: (string-ascii 1000),
    keywords: (string-ascii 200),
    created-at: uint,
    updated-at: uint,
    doi: (string-ascii 100),
    journal: (string-ascii 150),
    publication-date: (optional uint),
    category: (string-ascii 50),
    version: uint,
    status: (string-ascii 20)
  }
)

(define-map paper-co-authors
  { paper-id: uint, author: principal }
  {
    added-at: uint,
    role: (string-ascii 50),
    confirmed: bool
  }
)

(define-map author-stats
  { author: principal }
  {
    total-papers: uint,
    verified-papers: uint,
    citation-count: uint,
    reputation-score: uint,
    institution: (string-ascii 100)
  }
)

(define-map paper-versions
  { paper-id: uint, version: uint }
  {
    content-hash: (buff 32),
    updated-by: principal,
    update-notes: (string-ascii 500),
    updated-at: uint
  }
)

(define-map content-hashes
  { content-hash: (buff 32) }
  {
    paper-id: uint,
    registered-at: uint
  }
)

;; Helper Functions
(define-private (is-valid-hash (hash (buff 32)))
  (> (len hash) u0)
)

(define-private (is-paper-author (paper-id uint) (author principal))
  (match (map-get? papers { paper-id: paper-id })
    paper-data
    (or 
      (is-eq (get primary-author paper-data) author)
      (is-some (map-get? paper-co-authors { paper-id: paper-id, author: author }))
    )
    false
  )
)

(define-private (update-author-stats (author principal) (increment-papers bool) (increment-verified bool))
  (let
    (
      (current-stats (default-to 
        { total-papers: u0, verified-papers: u0, citation-count: u0, reputation-score: u0, institution: "" }
        (map-get? author-stats { author: author })
      ))
    )
    (map-set author-stats
      { author: author }
      {
        total-papers: (if increment-papers (+ (get total-papers current-stats) u1) (get total-papers current-stats)),
        verified-papers: (if increment-verified (+ (get verified-papers current-stats) u1) (get verified-papers current-stats)),
        citation-count: (get citation-count current-stats),
        reputation-score: (get reputation-score current-stats),
        institution: (get institution current-stats)
      }
    )
  )
)

;; Public Functions

;; Mint New Research Paper NFT
(define-public (mint-paper
  (title (string-ascii 200))
  (content-hash (buff 32))
  (abstract (string-ascii 1000))
  (keywords (string-ascii 200))
  (doi (string-ascii 100))
  (journal (string-ascii 150))
  (category (string-ascii 50))
)
  (let
    (
      (paper-id (+ (var-get paper-counter) u1))
      (author tx-sender)
    )
    (asserts! (is-valid-hash content-hash) err-invalid-hash)
    (asserts! (is-none (map-get? content-hashes { content-hash: content-hash })) err-already-exists)
    
    ;; Mint NFT
    (try! (nft-mint? research-paper paper-id author))
    
    ;; Store paper metadata
    (map-set papers
      { paper-id: paper-id }
      {
        title: title,
        primary-author: author,
        content-hash: content-hash,
        abstract: abstract,
        keywords: keywords,
        created-at: stacks-block-height,
        updated-at: stacks-block-height,
        doi: doi,
        journal: journal,
        publication-date: none,
        category: category,
        version: u1,
        status: "draft"
      }
    )
    
    ;; Register content hash
    (map-set content-hashes
      { content-hash: content-hash }
      {
        paper-id: paper-id,
        registered-at: stacks-block-height
      }
    )
    
    ;; Store initial version
    (map-set paper-versions
      { paper-id: paper-id, version: u1 }
      {
        content-hash: content-hash,
        updated-by: author,
        update-notes: "Initial version",
        updated-at: stacks-block-height
      }
    )
    
    ;; Update author statistics
    (update-author-stats author true false)
    
    (var-set paper-counter paper-id)
    (ok paper-id)
  )
)

;; Add Co-author to Paper
(define-public (add-co-author
  (paper-id uint)
  (co-author principal)
  (role (string-ascii 50))
)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-paper-author paper-id caller) err-not-author)
    (asserts! (is-some (map-get? papers { paper-id: paper-id })) err-not-found)
    (asserts! (is-none (map-get? paper-co-authors { paper-id: paper-id, author: co-author })) err-already-exists)
    
    (map-set paper-co-authors
      { paper-id: paper-id, author: co-author }
      {
        added-at: stacks-block-height,
        role: role,
        confirmed: false
      }
    )
    
    (ok true)
  )
)

;; Confirm Co-authorship
(define-public (confirm-co-authorship (paper-id uint))
  (let
    (
      (author tx-sender)
    )
    (match (map-get? paper-co-authors { paper-id: paper-id, author: author })
      co-author-data
      (begin
        (map-set paper-co-authors
          { paper-id: paper-id, author: author }
          (merge co-author-data { confirmed: true })
        )
        (update-author-stats author true false)
        (ok true)
      )
      err-not-found
    )
  )
)

;; Update Paper Version
(define-public (update-paper-version
  (paper-id uint)
  (new-content-hash (buff 32))
  (update-notes (string-ascii 500))
)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-paper-author paper-id caller) err-not-author)
    (asserts! (is-valid-hash new-content-hash) err-invalid-hash)
    (asserts! (is-none (map-get? content-hashes { content-hash: new-content-hash })) err-already-exists)
    
    (match (map-get? papers { paper-id: paper-id })
      paper-data
      (let
        (
          (new-version (+ (get version paper-data) u1))
        )
        ;; Update paper metadata
        (map-set papers
          { paper-id: paper-id }
          (merge paper-data {
            content-hash: new-content-hash,
            updated-at: stacks-block-height,
            version: new-version
          })
        )
        
        ;; Store new version
        (map-set paper-versions
          { paper-id: paper-id, version: new-version }
          {
            content-hash: new-content-hash,
            updated-by: caller,
            update-notes: update-notes,
            updated-at: stacks-block-height
          }
        )
        
        ;; Register new content hash
        (map-set content-hashes
          { content-hash: new-content-hash }
          {
            paper-id: paper-id,
            registered-at: stacks-block-height
          }
        )
        
        (ok new-version)
      )
      err-not-found
    )
  )
)

;; Update Paper Status
(define-public (update-paper-status
  (paper-id uint)
  (new-status (string-ascii 20))
)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-paper-author paper-id caller) err-not-author)
    
    (match (map-get? papers { paper-id: paper-id })
      paper-data
      (begin
        (map-set papers
          { paper-id: paper-id }
          (merge paper-data {
            status: new-status,
            updated-at: stacks-block-height
          })
        )
        
        ;; Update verified papers count if status is published
        (if (is-eq new-status "published")
          (update-author-stats (get primary-author paper-data) false true)
          true
        )
        
        (ok true)
      )
      err-not-found
    )
  )
)

;; Set Publication Date
(define-public (set-publication-date
  (paper-id uint)
  (pub-date uint)
)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-paper-author paper-id caller) err-not-author)
    
    (match (map-get? papers { paper-id: paper-id })
      paper-data
      (begin
        (map-set papers
          { paper-id: paper-id }
          (merge paper-data {
            publication-date: (some pub-date),
            updated-at: stacks-block-height
          })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Transfer Paper Ownership
(define-public (transfer-paper (paper-id uint) (new-owner principal))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-eq caller (unwrap! (nft-get-owner? research-paper paper-id) err-not-found)) err-unauthorized)
    
    (match (nft-transfer? research-paper paper-id caller new-owner)
      success
      (begin
        ;; Update primary author in paper metadata
        (match (map-get? papers { paper-id: paper-id })
          paper-data
          (map-set papers
            { paper-id: paper-id }
            (merge paper-data {
              primary-author: new-owner,
              updated-at: stacks-block-height
            })
          )
          false
        )
        (ok true)
      )
      error (err error)
    )
  )
)

;; Read-Only Functions

;; Get Paper Information
(define-read-only (get-paper-info (paper-id uint))
  (map-get? papers { paper-id: paper-id })
)

;; Get Paper Owner
(define-read-only (get-paper-owner (paper-id uint))
  (nft-get-owner? research-paper paper-id)
)

;; Get Co-authors
(define-read-only (get-co-author-info (paper-id uint) (author principal))
  (map-get? paper-co-authors { paper-id: paper-id, author: author })
)

;; Get Author Statistics
(define-read-only (get-author-stats (author principal))
  (map-get? author-stats { author: author })
)

;; Get Paper Version
(define-read-only (get-paper-version (paper-id uint) (version uint))
  (map-get? paper-versions { paper-id: paper-id, version: version })
)

;; Check Content Hash
(define-read-only (get-hash-info (content-hash (buff 32)))
  (map-get? content-hashes { content-hash: content-hash })
)

;; Get Total Papers Count
(define-read-only (get-total-papers)
  (var-get paper-counter)
)

;; Check if Principal is Paper Author
(define-read-only (is-author (paper-id uint) (author principal))
  (is-paper-author paper-id author)
)

;; Get Papers by Author (simplified version)
(define-read-only (get-author-paper-count (author principal))
  (default-to u0 (get total-papers (map-get? author-stats { author: author })))
)

