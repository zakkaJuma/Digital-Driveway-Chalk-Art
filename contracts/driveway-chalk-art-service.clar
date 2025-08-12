;; contracts/chalk-art-registry.clar
;; Digital Driveway Chalk Art - Neighborhood creativity coordination system

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ARTWORK-NOT-FOUND (err u101))
(define-constant ERR-INVALID-LOCATION (err u102))

(define-data-var next-artwork-id uint u1)

(define-map artworks
  { artwork-id: uint }
  {
    artist: principal,
    location: (string-ascii 100),
    description: (string-utf8 200),
    image-uri: (string-ascii 200),
    created-at: uint,
    weather-protected: bool,
    safety-verified: bool
  }
)

(define-map location-artworks
  { location: (string-ascii 100) }
  { artwork-ids: (list 50 uint) }
)

(define-public (register-artwork (location (string-ascii 100))
                               (description (string-utf8 200))
                               (image-uri (string-ascii 200)))
  (let ((artwork-id (var-get next-artwork-id)))
    (try! (validate-location location))
    (map-set artworks
      { artwork-id: artwork-id }
      {
        artist: tx-sender,
        location: location,
        description: description,
        image-uri: image-uri,
        created-at: stacks-block-height,
        weather-protected: false,
        safety-verified: false
      }
    )
    (update-location-list location artwork-id)
    (var-set next-artwork-id (+ artwork-id u1))
    (ok artwork-id)
  )
)

(define-public (update-safety-status (artwork-id uint) (verified bool))
  (let ((artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) ERR-ARTWORK-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get artist artwork)) ERR-NOT-AUTHORIZED)
    (map-set artworks
      { artwork-id: artwork-id }
      (merge artwork { safety-verified: verified })
    )
    (ok true)
  )
)

(define-public (update-weather-protection (artwork-id uint) (protected bool))
  (let ((artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) ERR-ARTWORK-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get artist artwork)) ERR-NOT-AUTHORIZED)
    (map-set artworks
      { artwork-id: artwork-id }
      (merge artwork { weather-protected: protected })
    )
    (ok true)
  )
)

(define-read-only (get-artwork (artwork-id uint))
  (map-get? artworks { artwork-id: artwork-id })
)

(define-read-only (get-artworks-by-location (location (string-ascii 100)))
  (default-to { artwork-ids: (list) } (map-get? location-artworks { location: location }))
)

(define-private (validate-location (location (string-ascii 100)))
  (if (> (len location) u0)
    (ok true)
    ERR-INVALID-LOCATION
  )
)

(define-private (update-location-list (location (string-ascii 100)) (artwork-id uint))
  (begin
    (let ((current-list (default-to { artwork-ids: (list) }
                                   (map-get? location-artworks { location: location })))
          (new-list (default-to (get artwork-ids current-list)
                               (as-max-len? (append (get artwork-ids current-list) artwork-id) u50))))
      (map-set location-artworks
        { location: location }
        { artwork-ids: new-list }
      )
    )
    true
  )
)

;; contracts/safety-guidelines.clar
;; Safety guidelines and tips for chalk art activities

(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-GUIDELINE-NOT-FOUND (err u201))

(define-data-var contract-owner principal tx-sender)
(define-data-var next-guideline-id uint u1)

(define-map safety-guidelines
  { guideline-id: uint }
  {
    title: (string-utf8 100),
    content: (string-utf8 500),
    category: (string-ascii 20),
    priority: uint,
    active: bool
  }
)

(define-public (add-guideline (title (string-utf8 100))
                             (content (string-utf8 500))
                             (category (string-ascii 20))
                             (priority uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
    (let ((guideline-id (var-get next-guideline-id)))
      (map-set safety-guidelines
        { guideline-id: guideline-id }
        {
          title: title,
          content: content,
          category: category,
          priority: priority,
          active: true
        }
      )
      (var-set next-guideline-id (+ guideline-id u1))
      (ok guideline-id)
    )
  )
)

(define-public (toggle-guideline (guideline-id uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
    (let ((guideline (unwrap! (map-get? safety-guidelines { guideline-id: guideline-id })
                             ERR-GUIDELINE-NOT-FOUND)))
      (map-set safety-guidelines
        { guideline-id: guideline-id }
        (merge guideline { active: (not (get active guideline)) })
      )
      (ok true)
    )
  )
)

(define-read-only (get-guideline (guideline-id uint))
  (map-get? safety-guidelines { guideline-id: guideline-id })
)

(define-read-only (get-guidelines-by-category (category (string-ascii 20)))
  (ok category)
)
