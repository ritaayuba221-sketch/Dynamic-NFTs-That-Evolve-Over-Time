(define-non-fungible-token evolving-nft uint)

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-OWNER (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-MINTED (err u102))
(define-constant ERR-NOT-TOKEN-OWNER (err u103))
(define-constant ERR-INVALID-TOKEN-ID (err u104))

(define-constant ERR-SAME-PARENTS (err u110))
(define-constant ERR-INVALID-STAGE (err u111))
(define-constant ERR-NOT-BOTH-OWNERS (err u112))

(define-constant STAGE-1-BOOST u200)
(define-constant STAGE-2-BOOST u600)
(define-constant STAGE-3-BOOST u1500)
(define-constant STAGE-4-BOOST u3500)
(define-constant STAGE-5-BOOST u8000)
(define-constant ERR-CANNOT-BURN-SAME (err u120))

(define-constant ERR-RENTAL-ACTIVE (err u130))
(define-constant ERR-NOT-LENDER (err u131))
(define-constant ERR-RENTAL-NOT-EXPIRED (err u132))
(define-constant ERR-NO-RENTAL (err u133))


(define-data-var last-token-id uint u0)
(define-data-var base-uri (string-ascii 256) "")

(define-map token-metadata 
  uint 
  {
    owner: principal,
    name: (string-ascii 64),
    description: (string-ascii 256),
    image: (string-ascii 256),
    created-at: uint,
    evolution-stage: uint,
    last-evolved: uint
  }
)

(define-map token-rentals
  uint
  {
    lender: principal,
    borrower: principal,
    expires-at: uint
  }
)

(define-map evolution-stages
  uint
  {
    stage-name: (string-ascii 32),
    blocks-required: uint,
    image-url: (string-ascii 256),
    description: (string-ascii 256)
  }
)

(define-private (get-current-evolution-stage (token-id uint))
  (let (
    (token-data (unwrap! (map-get? token-metadata token-id) u0))
    (created-block (get created-at token-data))
    (current-block stacks-block-height)
    (blocks-passed (- current-block created-block))
  )
    (if (<= blocks-passed u1000) u1
      (if (<= blocks-passed u5000) u2
        (if (<= blocks-passed u10000) u3
          (if (<= blocks-passed u25000) u4
            u5
          )
        )
      )
    )
  )
)

(define-private (should-evolve (token-id uint))
  (let (
    (token-data (unwrap! (map-get? token-metadata token-id) false))
    (current-stage (get-current-evolution-stage token-id))
    (token-stage (get evolution-stage token-data))
  )
    (> current-stage token-stage)
  )
)

(define-public (mint-nft (recipient principal) (name (string-ascii 64)) (description (string-ascii 256)))
  (let (
    (new-token-id (+ (var-get last-token-id) u1))
  )
    (try! (nft-mint? evolving-nft new-token-id recipient))
    (var-set last-token-id new-token-id)
    (map-set token-metadata new-token-id {
      owner: recipient,
      name: name,
      description: description,
      image: "stage1.png",
      created-at: stacks-block-height,
      evolution-stage: u1,
      last-evolved: stacks-block-height
    })
    (ok new-token-id)
  )
)

(define-public (evolve-nft (token-id uint))
  (let (
    (token-data (unwrap! (map-get? token-metadata token-id) ERR-NOT-FOUND))
    (token-owner (unwrap! (nft-get-owner? evolving-nft token-id) ERR-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender token-owner) ERR-NOT-TOKEN-OWNER)
    (asserts! (should-evolve token-id) (err u105))
    
    (let (
      (new-stage (get-current-evolution-stage token-id))
      (stage-info (unwrap! (map-get? evolution-stages new-stage) (err u106)))
    )
      (map-set token-metadata token-id (merge token-data {
        evolution-stage: new-stage,
        last-evolved: stacks-block-height,
        image: (get image-url stage-info),
        description: (get description stage-info)
      }))
      (ok true)
    )
  )
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) ERR-NOT-TOKEN-OWNER)
    (asserts! (is-some (nft-get-owner? evolving-nft token-id)) ERR-NOT-FOUND)
    (try! (nft-transfer? evolving-nft token-id sender recipient))
    (match (map-get? token-metadata token-id)
      token-data (map-set token-metadata token-id (merge token-data {owner: recipient}))
      false
    )
    (ok true)
  )
)

(define-public (set-base-uri (uri (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    (var-set base-uri uri)
    (ok true)
  )
)

(define-public (set-evolution-stage (stage uint) (name (string-ascii 32)) (blocks uint) (image (string-ascii 256)) (desc (string-ascii 256)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-OWNER)
    (map-set evolution-stages stage {
      stage-name: name,
      blocks-required: blocks,
      image-url: image,
      description: desc
    })
    (ok true)
  )
)

(define-read-only (get-last-token-id)
  (var-get last-token-id)
)

(define-read-only (get-token-uri (token-id uint))
  (match (map-get? token-metadata token-id)
    token-data (ok (some (concat (var-get base-uri) (get image token-data))))
    (ok none)
  )
)

(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? evolving-nft token-id))
)

(define-read-only (get-token-metadata (token-id uint))
  (map-get? token-metadata token-id)
)

(define-read-only (get-evolution-info (token-id uint))
  (let (
    (current-stage (get-current-evolution-stage token-id))
    (token-data (map-get? token-metadata token-id))
  )
    {
      current-evolution-stage: current-stage,
      can-evolve: (should-evolve token-id),
      token-data: token-data
    }
  )
)

(define-read-only (get-stage-info (stage uint))
  (map-get? evolution-stages stage)
)

(define-read-only (get-blocks-until-evolution (token-id uint))
  (let (
    (token-data (unwrap! (map-get? token-metadata token-id) none))
    (created-block (get created-at token-data))
    (current-block stacks-block-height)
    (blocks-passed (- current-block created-block))
    (current-stage (get evolution-stage token-data))
  )
    (if (is-eq current-stage u1)
      (some (if (>= blocks-passed u1000) u0 (- u1000 blocks-passed)))
      (if (is-eq current-stage u2)
        (some (if (>= blocks-passed u5000) u0 (- u5000 blocks-passed)))
        (if (is-eq current-stage u3)
          (some (if (>= blocks-passed u10000) u0 (- u10000 blocks-passed)))
          (if (is-eq current-stage u4)
            (some (if (>= blocks-passed u25000) u0 (- u25000 blocks-passed)))
            (some u0)
          )
        )
      )
    )
  )
)

(map-set evolution-stages u1 {stage-name: "Seed", blocks-required: u0, image-url: "seed.png", description: "A tiny seed ready to grow"})
(map-set evolution-stages u2 {stage-name: "Sprout", blocks-required: u1000, image-url: "sprout.png", description: "First leaves emerging from soil"})
(map-set evolution-stages u3 {stage-name: "Sapling", blocks-required: u5000, image-url: "sapling.png", description: "Young tree growing strong"})
(map-set evolution-stages u4 {stage-name: "Tree", blocks-required: u10000, image-url: "tree.png", description: "Mature tree with full branches"})
(map-set evolution-stages u5 {stage-name: "Ancient", blocks-required: u25000, image-url: "ancient.png", description: "Wise ancient tree with mystical powers"})


(define-map token-ancestry
  uint
  { parent1: uint, parent2: uint }
)

(define-read-only (get-ancestry (token-id uint))
  (map-get? token-ancestry token-id)
)

(define-public (fuse-nfts (token-id-a uint) (token-id-b uint))
  (begin
    (asserts! (not (is-eq token-id-a token-id-b)) ERR-SAME-PARENTS)
    (let (
      (owner-a (unwrap! (nft-get-owner? evolving-nft token-id-a) ERR-NOT-FOUND))
      (owner-b (unwrap! (nft-get-owner? evolving-nft token-id-b) ERR-NOT-FOUND))
    )
      (asserts! (and (is-eq owner-a tx-sender) (is-eq owner-b tx-sender))
                ERR-NOT-BOTH-OWNERS)
      (let (
        (meta-a (unwrap! (map-get? token-metadata token-id-a) ERR-NOT-FOUND))
        (meta-b (unwrap! (map-get? token-metadata token-id-b) ERR-NOT-FOUND))
      )
        (asserts!
          (and (>= (get evolution-stage meta-a) u4)
               (>= (get evolution-stage meta-b) u4))
          ERR-INVALID-STAGE)
        (let ((new-id (+ (var-get last-token-id) u1)))
          (try! (nft-mint? evolving-nft new-id tx-sender))
          (var-set last-token-id new-id)
          (map-set token-metadata new-id {
            owner: tx-sender,
            name: "Mystic Seed",
            description: "A rare seed born from fusion",
            image: "mystic-seed.png",
            created-at: stacks-block-height,
            evolution-stage: u1,
            last-evolved: stacks-block-height
          })
          (map-set token-ancestry new-id { parent1: token-id-a, parent2: token-id-b })
          (ok new-id)
        )
      )
    )
  )
)

(define-map evolution-boost-points uint uint)


(define-private (calculate-boost-value (stage uint))
  (if (is-eq stage u1) STAGE-1-BOOST
    (if (is-eq stage u2) STAGE-2-BOOST
      (if (is-eq stage u3) STAGE-3-BOOST
        (if (is-eq stage u4) STAGE-4-BOOST
          (if (is-eq stage u5) STAGE-5-BOOST u0)
        )
      )
    )
  )
)

(define-public (burn-for-boost (sacrifice-token-id uint) (target-token-id uint))
  (begin
    (asserts! (not (is-eq sacrifice-token-id target-token-id)) ERR-CANNOT-BURN-SAME)
    (let (
      (sacrifice-owner (unwrap! (nft-get-owner? evolving-nft sacrifice-token-id) ERR-NOT-FOUND))
      (target-owner (unwrap! (nft-get-owner? evolving-nft target-token-id) ERR-NOT-FOUND))
      (sacrifice-meta (unwrap! (map-get? token-metadata sacrifice-token-id) ERR-NOT-FOUND))
    )
      (asserts! (and (is-eq sacrifice-owner tx-sender) (is-eq target-owner tx-sender)) ERR-NOT-TOKEN-OWNER)
      (let (
        (sacrifice-stage (get evolution-stage sacrifice-meta))
        (boost-value (calculate-boost-value sacrifice-stage))
        (current-boost (default-to u0 (map-get? evolution-boost-points target-token-id)))
      )
        (try! (nft-burn? evolving-nft sacrifice-token-id tx-sender))
        (map-delete token-metadata sacrifice-token-id)
        (map-set evolution-boost-points target-token-id (+ current-boost boost-value))
        (ok boost-value)
      )
    )
  )
)

(define-read-only (get-boost-points (token-id uint))
  (default-to u0 (map-get? evolution-boost-points token-id))
)

(define-read-only (get-blocks-until-evolution-with-boost (token-id uint))
  (let (
    (token-data (unwrap! (map-get? token-metadata token-id) none))
    (created-block (get created-at token-data))
    (current-block stacks-block-height)
    (blocks-passed (- current-block created-block))
    (current-stage (get evolution-stage token-data))
    (boost-points (get-boost-points token-id))
    (effective-blocks (+ blocks-passed boost-points))
  )
    (if (is-eq current-stage u1)
      (some (if (>= effective-blocks u1000) u0 (- u1000 effective-blocks)))
      (if (is-eq current-stage u2)
        (some (if (>= effective-blocks u5000) u0 (- u5000 effective-blocks)))
        (if (is-eq current-stage u3)
          (some (if (>= effective-blocks u10000) u0 (- u10000 effective-blocks)))
          (if (is-eq current-stage u4)
            (some (if (>= effective-blocks u25000) u0 (- u25000 effective-blocks)))
            (some u0)
          )
        )
      )
    )
  )
)


(define-public (lend-nft (token-id uint) (borrower principal) (duration-blocks uint))
  (let (
    (token-owner (unwrap! (nft-get-owner? evolving-nft token-id) ERR-NOT-FOUND))
    (existing-rental (map-get? token-rentals token-id))
  )
    (asserts! (is-eq tx-sender token-owner) ERR-NOT-TOKEN-OWNER)
    (asserts! (is-none existing-rental) ERR-RENTAL-ACTIVE)
    (map-set token-rentals token-id {
      lender: tx-sender,
      borrower: borrower,
      expires-at: (+ stacks-block-height duration-blocks)
    })
    (ok true)
  )
)

(define-public (claim-back-nft (token-id uint))
  (let (
    (rental-data (unwrap! (map-get? token-rentals token-id) ERR-NO-RENTAL))
  )
    (asserts! (is-eq tx-sender (get lender rental-data)) ERR-NOT-LENDER)
    (asserts! (>= stacks-block-height (get expires-at rental-data)) ERR-RENTAL-NOT-EXPIRED)
    (map-delete token-rentals token-id)
    (ok true)
  )
)

(define-public (cancel-rental (token-id uint))
  (let (
    (rental-data (unwrap! (map-get? token-rentals token-id) ERR-NO-RENTAL))
  )
    (asserts! (is-eq tx-sender (get lender rental-data)) ERR-NOT-LENDER)
    (map-delete token-rentals token-id)
    (ok true)
  )
)

(define-read-only (get-rental-info (token-id uint))
  (map-get? token-rentals token-id)
)

(define-read-only (is-rented (token-id uint))
  (let (
    (rental-data (map-get? token-rentals token-id))
  )
    (if (is-some rental-data)
      (let ((rental (unwrap-panic rental-data)))
        (< stacks-block-height (get expires-at rental))
      )
      false
    )
  )
)