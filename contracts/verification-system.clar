;; PaperX Verification System Contract
;; Manages peer review, citations, and academic reputation scoring

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-found (err u200))
(define-constant err-unauthorized (err u201))
(define-constant err-invalid-score (err u202))
(define-constant err-already-reviewed (err u203))
(define-constant err-self-review (err u204))
(define-constant err-not-reviewer (err u205))
(define-constant min-review-score u1)
(define-constant max-review-score u10)

;; Data Variables
(define-data-var review-counter uint u0)
(define-data-var total-reviewers uint u0)

;; Data Maps
(define-map peer-reviews
  { review-id: uint }
  {
    paper-id: uint,
    reviewer: principal,
    score: uint,
    comments: (string-ascii 1000),
    methodology-score: uint,
    originality-score: uint,
    clarity-score: uint,
    significance-score: uint,
    reviewed-at: uint,
    status: (string-ascii 20)
  }
)

(define-map paper-reviews
  { paper-id: uint, reviewer: principal }
  {
    review-id: uint,
    submitted-at: uint
  }
)

(define-map reviewer-credentials
  { reviewer: principal }
  {
    institution: (string-ascii 100),
    expertise-areas: (string-ascii 200),
    verified: bool,
    total-reviews: uint,
    average-review-quality: uint,
    reputation-points: uint
  }
)

(define-map paper-citations
  { citing-paper-id: uint, cited-paper-id: uint }
  {
    citation-type: (string-ascii 30),
    page-reference: (string-ascii 20),
    added-at: uint,
    verified: bool
  }
)

(define-map paper-citation-count
  { paper-id: uint }
  {
    total-citations: uint,
    h-index-contribution: uint,
    last-updated: uint
  }
)

(define-map plagiarism-reports
  { report-id: uint }
  {
    reported-paper-id: uint,
    original-paper-id: uint,
    reporter: principal,
    similarity-score: uint,
    evidence: (string-ascii 500),
    reported-at: uint,
    status: (string-ascii 20),
    reviewed-by: (optional principal)
  }
)

(define-data-var plagiarism-counter uint u0)

;; Helper Functions
(define-private (is-valid-review-score (score uint))
  (and (>= score min-review-score) (<= score max-review-score))
)

(define-private (calculate-overall-score (methodology uint) (originality uint) (clarity uint) (significance uint))
  (/ (+ methodology originality clarity significance) u4)
)

(define-private (update-reviewer-stats (reviewer principal) (review-quality uint))
  (let
    (
      (current-stats (default-to
        { institution: "", expertise-areas: "", verified: false, total-reviews: u0, average-review-quality: u0, reputation-points: u0 }
        (map-get? reviewer-credentials { reviewer: reviewer })
      ))
      (new-total (+ (get total-reviews current-stats) u1))
      (new-avg (/ (+ (* (get average-review-quality current-stats) (get total-reviews current-stats)) review-quality) new-total))
    )
    (map-set reviewer-credentials
      { reviewer: reviewer }
      (merge current-stats {
        total-reviews: new-total,
        average-review-quality: new-avg,
        reputation-points: (+ (get reputation-points current-stats) u10)
      })
    )
  )
)

;; Public Functions

;; Register as Reviewer
(define-public (register-reviewer
  (institution (string-ascii 100))
  (expertise-areas (string-ascii 200))
)
  (let
    (
      (reviewer tx-sender)
    )
    (map-set reviewer-credentials
      { reviewer: reviewer }
      {
        institution: institution,
        expertise-areas: expertise-areas,
        verified: false,
        total-reviews: u0,
        average-review-quality: u0,
        reputation-points: u0
      }
    )
    (var-set total-reviewers (+ (var-get total-reviewers) u1))
    (ok true)
  )
)

;; Verify Reviewer (only contract owner)
(define-public (verify-reviewer (reviewer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    
    (match (map-get? reviewer-credentials { reviewer: reviewer })
      reviewer-data
      (begin
        (map-set reviewer-credentials
          { reviewer: reviewer }
          (merge reviewer-data { verified: true })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Submit Peer Review
(define-public (submit-review
  (paper-id uint)
  (methodology-score uint)
  (originality-score uint)
  (clarity-score uint)
  (significance-score uint)
  (comments (string-ascii 1000))
)
  (let
    (
      (reviewer tx-sender)
      (review-id (+ (var-get review-counter) u1))
      (overall-score (calculate-overall-score methodology-score originality-score clarity-score significance-score))
    )
    ;; Validation
    (asserts! (is-valid-review-score methodology-score) err-invalid-score)
    (asserts! (is-valid-review-score originality-score) err-invalid-score)
    (asserts! (is-valid-review-score clarity-score) err-invalid-score)
    (asserts! (is-valid-review-score significance-score) err-invalid-score)
    (asserts! (is-none (map-get? paper-reviews { paper-id: paper-id, reviewer: reviewer })) err-already-reviewed)
    
    ;; Store review
    (map-set peer-reviews
      { review-id: review-id }
      {
        paper-id: paper-id,
        reviewer: reviewer,
        score: overall-score,
        comments: comments,
        methodology-score: methodology-score,
        originality-score: originality-score,
        clarity-score: clarity-score,
        significance-score: significance-score,
        reviewed-at: stacks-block-height,
        status: "submitted"
      }
    )
    
    ;; Link review to paper
    (map-set paper-reviews
      { paper-id: paper-id, reviewer: reviewer }
      {
        review-id: review-id,
        submitted-at: stacks-block-height
      }
    )
    
    ;; Update reviewer statistics
    (update-reviewer-stats reviewer overall-score)
    
    (var-set review-counter review-id)
    (ok review-id)
  )
)

;; Add Citation
(define-public (add-citation
  (citing-paper-id uint)
  (cited-paper-id uint)
  (citation-type (string-ascii 30))
  (page-reference (string-ascii 20))
)
  (let
    (
      (caller tx-sender)
    )
    ;; Store citation
    (map-set paper-citations
      { citing-paper-id: citing-paper-id, cited-paper-id: cited-paper-id }
      {
        citation-type: citation-type,
        page-reference: page-reference,
        added-at: stacks-block-height,
        verified: false
      }
    )
    
    ;; Update citation count for cited paper
    (let
      (
        (current-count (default-to
          { total-citations: u0, h-index-contribution: u0, last-updated: u0 }
          (map-get? paper-citation-count { paper-id: cited-paper-id })
        ))
      )
      (map-set paper-citation-count
        { paper-id: cited-paper-id }
        {
          total-citations: (+ (get total-citations current-count) u1),
          h-index-contribution: (get h-index-contribution current-count),
          last-updated: stacks-block-height
        }
      )
    )
    
    (ok true)
  )
)

;; Report Plagiarism
(define-public (report-plagiarism
  (reported-paper-id uint)
  (original-paper-id uint)
  (similarity-score uint)
  (evidence (string-ascii 500))
)
  (let
    (
      (reporter tx-sender)
      (report-id (+ (var-get plagiarism-counter) u1))
    )
    (asserts! (<= similarity-score u100) err-invalid-score)
    
    (map-set plagiarism-reports
      { report-id: report-id }
      {
        reported-paper-id: reported-paper-id,
        original-paper-id: original-paper-id,
        reporter: reporter,
        similarity-score: similarity-score,
        evidence: evidence,
        reported-at: stacks-block-height,
        status: "pending",
        reviewed-by: none
      }
    )
    
    (var-set plagiarism-counter report-id)
    (ok report-id)
  )
)

;; Review Plagiarism Report (only contract owner or verified reviewers)
(define-public (review-plagiarism-report
  (report-id uint)
  (new-status (string-ascii 20))
)
  (let
    (
      (reviewer tx-sender)
    )
    ;; Check if reviewer is authorized (contract owner or verified reviewer)
    (asserts! 
      (or 
        (is-eq reviewer contract-owner)
        (default-to false (get verified (map-get? reviewer-credentials { reviewer: reviewer })))
      ) 
      err-not-reviewer
    )
    
    (match (map-get? plagiarism-reports { report-id: report-id })
      report-data
      (begin
        (map-set plagiarism-reports
          { report-id: report-id }
          (merge report-data {
            status: new-status,
            reviewed-by: (some reviewer)
          })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Verify Citation
(define-public (verify-citation
  (citing-paper-id uint)
  (cited-paper-id uint)
)
  (let
    (
      (verifier tx-sender)
    )
    ;; Only verified reviewers can verify citations
    (asserts! 
      (default-to false (get verified (map-get? reviewer-credentials { reviewer: verifier })))
      err-not-reviewer
    )
    
    (match (map-get? paper-citations { citing-paper-id: citing-paper-id, cited-paper-id: cited-paper-id })
      citation-data
      (begin
        (map-set paper-citations
          { citing-paper-id: citing-paper-id, cited-paper-id: cited-paper-id }
          (merge citation-data { verified: true })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Read-Only Functions

;; Get Review Information
(define-read-only (get-review-info (review-id uint))
  (map-get? peer-reviews { review-id: review-id })
)

;; Get Paper Review by Reviewer
(define-read-only (get-paper-review (paper-id uint) (reviewer principal))
  (map-get? paper-reviews { paper-id: paper-id, reviewer: reviewer })
)

;; Get Reviewer Credentials
(define-read-only (get-reviewer-info (reviewer principal))
  (map-get? reviewer-credentials { reviewer: reviewer })
)

;; Get Citation Information
(define-read-only (get-citation-info (citing-paper-id uint) (cited-paper-id uint))
  (map-get? paper-citations { citing-paper-id: citing-paper-id, cited-paper-id: cited-paper-id })
)

;; Get Paper Citation Count
(define-read-only (get-citation-count (paper-id uint))
  (map-get? paper-citation-count { paper-id: paper-id })
)

;; Get Plagiarism Report
(define-read-only (get-plagiarism-report (report-id uint))
  (map-get? plagiarism-reports { report-id: report-id })
)

;; Get Total Reviews Count
(define-read-only (get-total-reviews)
  (var-get review-counter)
)

;; Get Total Reviewers Count
(define-read-only (get-total-reviewers)
  (var-get total-reviewers)
)

;; Calculate Paper Score (average of all reviews)
(define-read-only (calculate-paper-average-score (paper-id uint))
  ;; Simplified calculation - would iterate through all reviews in full implementation
  u0
)

;; Check if User is Verified Reviewer
(define-read-only (is-verified-reviewer (reviewer principal))
  (default-to false (get verified (map-get? reviewer-credentials { reviewer: reviewer })))
)

