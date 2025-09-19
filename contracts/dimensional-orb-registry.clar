;; dimensional-orb-catalog

;; Core system administrator established at contract genesis
(define-constant NEXUS_ARCHITECT tx-sender)

;; System response indicators for operational states
(define-constant ERR_ARTIFACT_NONEXISTENT (err u301))
(define-constant ERR_ACCESS_FORBIDDEN (err u308))
(define-constant ERR_DUPLICATE_ARTIFACT (err u302))
(define-constant ERR_INVALID_RECIPIENT (err u306))
(define-constant ERR_UNAUTHORIZED_ACTION (err u307))
(define-constant ERR_POWER_LEVEL_INVALID (err u304))
(define-constant ERR_INSUFFICIENT_PRIVILEGES (err u305))
(define-constant ERR_IDENTIFIER_MALFORMED (err u303))

;; Quantum artifact sequential identifier tracker
(define-data-var artifact_sequence_tracker uint u0)

;; Core artifact data structure containing all essential properties
(define-map quantum_artifact_registry
  { artifact_id: uint }
  {
    identifier_string: (string-ascii 64),
    guardian_principal: principal,
    power_magnitude: uint,
    creation_block_height: uint,
    historical_record: (string-ascii 128),
    category_tags: (list 10 (string-ascii 32))
  }
)

;; Access permission matrix for artifact observation rights
(define-map observer_access_matrix
  { artifact_id: uint, viewer_principal: principal }
  { access_granted: bool }
)

;; Internal validation function for category tag format compliance
(define-private (validate_single_category (tag (string-ascii 32)))
  (and 
    (> (len tag) u0)
    (< (len tag) u33)
  )
)

;; Comprehensive category list validation with length and format checks
(define-private (validate_category_list (tag_list (list 10 (string-ascii 32))))
  (and
    (> (len tag_list) u0)
    (<= (len tag_list) u10)
    (is-eq (len (filter validate_single_category tag_list)) (len tag_list))
  )
)

;; String boundary validation utility for content length enforcement
(define-private (check_string_limits (text (string-ascii 64)) (min_len uint) (max_len uint))
  (and 
    (>= (len text) min_len)
    (<= (len text) max_len)
  )
)

;; Artifact existence verification in the quantum registry
(define-private (artifact_registered? (id uint))
  (is-some (map-get? quantum_artifact_registry { artifact_id: id }))
)

;; Guardian authorization verification for artifact management
(define-private (verify_guardian_status? (id uint) (principal_addr principal))
  (match (map-get? quantum_artifact_registry { artifact_id: id })
    artifact_data (is-eq (get guardian_principal artifact_data) principal_addr)
    false
  )
)

;; Power level extraction utility for artifact assessment
(define-private (get_artifact_power (id uint))
  (default-to u0 
    (get power_magnitude 
      (map-get? quantum_artifact_registry { artifact_id: id })
    )
  )
)

;; Sequential ID generation and counter advancement
(define-private (increment_artifact_counter)
  (let ((current_count (var-get artifact_sequence_tracker)))
    (var-set artifact_sequence_tracker (+ current_count u1))
    (ok current_count)
  )
)

;; Primary artifact registration interface with comprehensive validation
(define-public (forge_quantum_artifact (name (string-ascii 64)) (power_level uint) (lore (string-ascii 128)) (tags (list 10 (string-ascii 32))))
  (let
    (
      (next_artifact_id (+ (var-get artifact_sequence_tracker) u1))
    )
    ;; Comprehensive input parameter validation suite
    (asserts! (and (> (len name) u0) (< (len name) u65)) ERR_IDENTIFIER_MALFORMED)
    (asserts! (and (> power_level u0) (< power_level u1000000000)) ERR_POWER_LEVEL_INVALID)
    (asserts! (and (> (len lore) u0) (< (len lore) u129)) ERR_IDENTIFIER_MALFORMED)
    (asserts! (validate_category_list tags) ERR_IDENTIFIER_MALFORMED)

    ;; Registry insertion with complete artifact metadata
    (map-insert quantum_artifact_registry
      { artifact_id: next_artifact_id }
      {
        identifier_string: name,
        guardian_principal: tx-sender,
        power_magnitude: power_level,
        creation_block_height: block-height,
        historical_record: lore,
        category_tags: tags
      }
    )

    ;; Initialize guardian access permissions automatically
    (map-insert observer_access_matrix
      { artifact_id: next_artifact_id, viewer_principal: tx-sender }
      { access_granted: true }
    )

    ;; Update global artifact counter
    (var-set artifact_sequence_tracker next_artifact_id)
    (ok next_artifact_id)
  )
)

;; Historical record retrieval interface for artifact lore access
(define-public (retrieve_artifact_lore (id uint))
  (let
    (
      (artifact_metadata (unwrap! (map-get? quantum_artifact_registry { artifact_id: id }) ERR_ARTIFACT_NONEXISTENT))
    )
    (ok (get historical_record artifact_metadata))
  )
)

;; Observer permission verification system for access control
(define-public (check_observer_permissions (id uint) (viewer principal))
  (let
    (
      (permission_data (map-get? observer_access_matrix { artifact_id: id, viewer_principal: viewer }))
    )
    (ok (is-some permission_data))
  )
)

;; Category tag enumeration function for artifact classification
(define-public (count_artifact_categories (id uint))
  (let
    (
      (artifact_metadata (unwrap! (map-get? quantum_artifact_registry { artifact_id: id }) ERR_ARTIFACT_NONEXISTENT))
    )
    (ok (len (get category_tags artifact_metadata)))
  )
)

;; Identifier string format validation utility function
(define-public (verify_identifier_structure (name (string-ascii 64)))
  (ok (and (> (len name) u0) (<= (len name) u64)))
)

;; Guardian succession protocol for artifact custody transfer
(define-public (transfer_artifact_guardianship (id uint) (new_guardian principal))
  (let
    (
      (current_artifact_data (unwrap! (map-get? quantum_artifact_registry { artifact_id: id }) ERR_ARTIFACT_NONEXISTENT))
    )
    (asserts! (artifact_registered? id) ERR_ARTIFACT_NONEXISTENT)
    (asserts! (is-eq (get guardian_principal current_artifact_data) tx-sender) ERR_INSUFFICIENT_PRIVILEGES)

    ;; Execute guardianship transfer with data persistence
    (map-set quantum_artifact_registry
      { artifact_id: id }
      (merge current_artifact_data { guardian_principal: new_guardian })
    )
    (ok true)
  )
)

;; Comprehensive artifact metadata modification system
(define-public (modify_artifact_properties (id uint) (updated_name (string-ascii 64)) (updated_power uint) (updated_lore (string-ascii 128)) (updated_tags (list 10 (string-ascii 32))))
  (let
    (
      (current_artifact_data (unwrap! (map-get? quantum_artifact_registry { artifact_id: id }) ERR_ARTIFACT_NONEXISTENT))
    )
    ;; Multi-layer validation for modification authorization and data integrity
    (asserts! (artifact_registered? id) ERR_ARTIFACT_NONEXISTENT)
    (asserts! (is-eq (get guardian_principal current_artifact_data) tx-sender) ERR_INSUFFICIENT_PRIVILEGES)
    (asserts! (and (> (len updated_name) u0) (< (len updated_name) u65)) ERR_IDENTIFIER_MALFORMED)
    (asserts! (and (> updated_power u0) (< updated_power u1000000000)) ERR_POWER_LEVEL_INVALID)
    (asserts! (and (> (len updated_lore) u0) (< (len updated_lore) u129)) ERR_IDENTIFIER_MALFORMED)
    (asserts! (validate_category_list updated_tags) ERR_IDENTIFIER_MALFORMED)

    ;; Apply comprehensive metadata updates to registry
    (map-set quantum_artifact_registry
      { artifact_id: id }
      (merge current_artifact_data { 
        identifier_string: updated_name, 
        power_magnitude: updated_power, 
        historical_record: updated_lore, 
        category_tags: updated_tags 
      })
    )
    (ok true)
  )
)

;; Artifact removal protocol with authorization verification
(define-public (dissolve_quantum_artifact (id uint))
  (let
    (
      (target_artifact_data (unwrap! (map-get? quantum_artifact_registry { artifact_id: id }) ERR_ARTIFACT_NONEXISTENT))
    )
    (asserts! (artifact_registered? id) ERR_ARTIFACT_NONEXISTENT)
    (asserts! (is-eq (get guardian_principal target_artifact_data) tx-sender) ERR_INSUFFICIENT_PRIVILEGES)

    ;; Execute permanent artifact dissolution from registry
    (map-delete quantum_artifact_registry { artifact_id: id })
    (ok true)
  )
)

