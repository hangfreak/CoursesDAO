;; title: CoursesDAO
;; version: 1.0.0
;; summary: Educational voting platform for course content selection and academic standards governance
;; description: Enables student-faculty collaboration and curriculum evolution voting through decentralized governance

;; ============================================
;; CONSTANTS
;; ============================================

;; Contract owner
(define-constant CONTRACT_OWNER tx-sender)

;; Error codes
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_ALREADY_MEMBER (err u101))
(define-constant ERR_NOT_MEMBER (err u102))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u103))
(define-constant ERR_VOTING_CLOSED (err u104))
(define-constant ERR_ALREADY_VOTED (err u105))
(define-constant ERR_INVALID_PROPOSAL (err u106))
(define-constant ERR_VOTING_ACTIVE (err u107))
(define-constant ERR_INVALID_ROLE (err u108))
(define-constant ERR_INSUFFICIENT_STAKE (err u109))

;; Member roles
(define-constant ROLE_STUDENT u1)
(define-constant ROLE_FACULTY u2)
(define-constant ROLE_ADMIN u3)

;; Proposal types
(define-constant PROPOSAL_COURSE_CONTENT u1)
(define-constant PROPOSAL_ACADEMIC_STANDARD u2)
(define-constant PROPOSAL_CURRICULUM_CHANGE u3)

;; Voting weight multipliers (faculty votes count more for academic standards)
(define-constant STUDENT_VOTE_WEIGHT u1)
(define-constant FACULTY_VOTE_WEIGHT u2)

;; Minimum stake required to participate (in microSTX)
(define-constant MIN_STAKE u1000000)

;; Voting duration in blocks (approximately 7 days at ~10 min/block)
(define-constant VOTING_DURATION u1008)

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Total number of proposals created
(define-data-var proposal-count uint u0)

;; Total number of members
(define-data-var member-count uint u0)

;; ============================================
;; DATA MAPS
;; ============================================

;; Member information
(define-map members
    principal
    {
        role: uint,
        joined-at: uint,
        stake: uint,
        proposals-created: uint,
        votes-cast: uint,
        is-active: bool
    }
)

;; Proposal information
(define-map proposals
    uint
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: uint,
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        passed: bool
    }
)

;; Track individual votes
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, weight: uint }
)

;; Course catalog for approved courses
(define-map courses
    uint
    {
        name: (string-ascii 100),
        description: (string-ascii 500),
        approved-by-proposal: uint,
        is-active: bool
    }
)

;; Course counter
(define-data-var course-count uint u0)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is a member
(define-private (is-member (account principal))
    (match (map-get? members account)
        member (get is-active member)
        false
    )
)

;; Get member role
(define-private (get-member-role (account principal))
    (match (map-get? members account)
        member (get role member)
        u0
    )
)

;; Calculate vote weight based on role and proposal type
(define-private (calculate-vote-weight (voter-role uint) (proposal-type uint))
    (if (is-eq voter-role ROLE_FACULTY)
        (if (is-eq proposal-type PROPOSAL_ACADEMIC_STANDARD)
            (* FACULTY_VOTE_WEIGHT u2) ;; Faculty gets 4x weight on academic standards
            FACULTY_VOTE_WEIGHT
        )
        STUDENT_VOTE_WEIGHT
    )
)

;; Check if voting is still active
(define-private (is-voting-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (>= stacks-block-height (get start-block proposal))
            (<= stacks-block-height (get end-block proposal))
            (not (get executed proposal))
        )
        false
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - MEMBERSHIP
;; ============================================

;; Register as a member (anyone can join as student, faculty needs admin approval)
(define-public (register-member (stake uint))
    (let
        (
            (caller tx-sender)
        )
        ;; Check not already a member
        (asserts! (not (is-member caller)) ERR_ALREADY_MEMBER)
        ;; Check minimum stake
        (asserts! (>= stake MIN_STAKE) ERR_INSUFFICIENT_STAKE)

        ;; Transfer stake to contract
        (try! (stx-transfer? stake caller (as-contract tx-sender)))

        ;; Add member with student role
        (map-set members caller {
            role: ROLE_STUDENT,
            joined-at: stacks-block-height,
            stake: stake,
            proposals-created: u0,
            votes-cast: u0,
            is-active: true
        })

        (var-set member-count (+ (var-get member-count) u1))
        (ok true)
    )
)

;; Admin function to promote member to faculty
(define-public (promote-to-faculty (member-principal principal))
    (let
        (
            (caller tx-sender)
            (caller-role (get-member-role caller))
        )
        ;; Only admin can promote
        (asserts! (or (is-eq caller CONTRACT_OWNER) (is-eq caller-role ROLE_ADMIN)) ERR_NOT_AUTHORIZED)
        ;; Target must be a member
        (asserts! (is-member member-principal) ERR_NOT_MEMBER)

        (match (map-get? members member-principal)
            member (begin
                (map-set members member-principal (merge member { role: ROLE_FACULTY }))
                (ok true)
            )
            ERR_NOT_MEMBER
        )
    )
)

;; Admin function to promote member to admin
(define-public (promote-to-admin (member-principal principal))
    (let
        (
            (caller tx-sender)
        )
        ;; Only contract owner can create admins
        (asserts! (is-eq caller CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        ;; Target must be a member
        (asserts! (is-member member-principal) ERR_NOT_MEMBER)

        (match (map-get? members member-principal)
            member (begin
                (map-set members member-principal (merge member { role: ROLE_ADMIN }))
                (ok true)
            )
            ERR_NOT_MEMBER
        )
    )
)

;; Leave membership and withdraw stake
(define-public (leave-membership)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-member caller) ERR_NOT_MEMBER)

        (match (map-get? members caller)
            member (begin
                ;; Return stake
                (try! (as-contract (stx-transfer? (get stake member) tx-sender caller)))
                ;; Deactivate member
                (map-set members caller (merge member { is-active: false, stake: u0 }))
                (var-set member-count (- (var-get member-count) u1))
                (ok true)
            )
            ERR_NOT_MEMBER
        )
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - PROPOSALS
;; ============================================

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type uint)
)
    (let
        (
            (caller tx-sender)
            (proposal-id (+ (var-get proposal-count) u1))
            (caller-role (get-member-role caller))
        )
        ;; Must be a member
        (asserts! (is-member caller) ERR_NOT_MEMBER)
        ;; Valid proposal type
        (asserts! (and (>= proposal-type u1) (<= proposal-type u3)) ERR_INVALID_PROPOSAL)
        ;; Only faculty/admin can create academic standard proposals
        (asserts!
            (or
                (not (is-eq proposal-type PROPOSAL_ACADEMIC_STANDARD))
                (>= caller-role ROLE_FACULTY)
            )
            ERR_NOT_AUTHORIZED
        )

        ;; Create proposal
        (map-set proposals proposal-id {
            creator: caller,
            title: title,
            description: description,
            proposal-type: proposal-type,
            votes-for: u0,
            votes-against: u0,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height VOTING_DURATION),
            executed: false,
            passed: false
        })

        ;; Update member stats
        (match (map-get? members caller)
            member (map-set members caller
                (merge member { proposals-created: (+ (get proposals-created member) u1) })
            )
            false
        )

        (var-set proposal-count proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (caller-role (get-member-role caller))
        )
        ;; Must be a member
        (asserts! (is-member caller) ERR_NOT_MEMBER)
        ;; Proposal must exist and be active
        (asserts! (is-voting-active proposal-id) ERR_VOTING_CLOSED)
        ;; Cannot vote twice
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: caller })) ERR_ALREADY_VOTED)

        (match (map-get? proposals proposal-id)
            proposal (let
                (
                    (vote-weight (calculate-vote-weight caller-role (get proposal-type proposal)))
                )
                ;; Record vote
                (map-set votes
                    { proposal-id: proposal-id, voter: caller }
                    { vote: vote-for, weight: vote-weight }
                )

                ;; Update proposal tallies
                (map-set proposals proposal-id
                    (merge proposal {
                        votes-for: (if vote-for
                            (+ (get votes-for proposal) vote-weight)
                            (get votes-for proposal)
                        ),
                        votes-against: (if vote-for
                            (get votes-against proposal)
                            (+ (get votes-against proposal) vote-weight)
                        )
                    })
                )

                ;; Update member stats
                (match (map-get? members caller)
                    member (map-set members caller
                        (merge member { votes-cast: (+ (get votes-cast member) u1) })
                    )
                    false
                )

                (ok true)
            )
            ERR_PROPOSAL_NOT_FOUND
        )
    )
)

;; Execute a proposal after voting ends
(define-public (execute-proposal (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (begin
            ;; Voting must be over
            (asserts! (> stacks-block-height (get end-block proposal)) ERR_VOTING_ACTIVE)
            ;; Not already executed
            (asserts! (not (get executed proposal)) ERR_INVALID_PROPOSAL)

            (let
                (
                    (passed (> (get votes-for proposal) (get votes-against proposal)))
                )
                ;; Mark as executed
                (map-set proposals proposal-id
                    (merge proposal { executed: true, passed: passed })
                )

                ;; If passed and is curriculum change, add to courses
                (if (and passed (is-eq (get proposal-type proposal) PROPOSAL_CURRICULUM_CHANGE))
                    (let
                        (
                            (new-course-id (+ (var-get course-count) u1))
                        )
                        (map-set courses new-course-id {
                            name: (get title proposal),
                            description: (get description proposal),
                            approved-by-proposal: proposal-id,
                            is-active: true
                        })
                        (var-set course-count new-course-id)
                        (ok passed)
                    )
                    (ok passed)
                )
            )
        )
        ERR_PROPOSAL_NOT_FOUND
    )
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

;; Get member information
(define-read-only (get-member (account principal))
    (map-get? members account)
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get vote information
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get course information
(define-read-only (get-course (course-id uint))
    (map-get? courses course-id)
)

;; Get total proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-count)
)

;; Get total member count
(define-read-only (get-member-count)
    (var-get member-count)
)

;; Get total course count
(define-read-only (get-course-count)
    (var-get course-count)
)

;; Check if account is a member
(define-read-only (check-is-member (account principal))
    (is-member account)
)

;; Check if voting is still active for a proposal
(define-read-only (check-voting-active (proposal-id uint))
    (is-voting-active proposal-id)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    CONTRACT_OWNER
)

;; Get minimum stake requirement
(define-read-only (get-min-stake)
    MIN_STAKE
)

;; Get voting duration in blocks
(define-read-only (get-voting-duration)
    VOTING_DURATION
)
