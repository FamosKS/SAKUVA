# SAKUVA — Plan 012 Revision 6
## Blocker 5 — Formal Manifest Schema & Validator Proposal

- **Document:** Blocker 5 — Formal Manifest Schema & Validator Proposal
- **Revision:** 2
- **Status:** `DRAFT — FOR PROJECT OWNER REVIEW`
- **Authorization Reference:** `None`
- **Approval Status:** `NOT APPROVED`
- **Implementation Status:** `NOT AUTHORIZED`
- **Governance Scope:** `Documentation-only proposal`

> **Mandatory Governance Notice:**
> - Decisions `B5-D01` through `B5-D05` remain **`PENDING`**.
> - **Blocker 5** remains **`BLOCKED`** until the Project Owner explicitly approves all five formalization elements.
> - **Layer 3 — Stage 2 Evidence Acceptance** remains **`NOT GRANTED`**.
> - **Layer 2 — Operational Authorization** remains **`NOT GRANTED`**.
> - **Stage 3** remains **`NOT AUTHORIZED`**.
> - No approval, operational authorization, or evidence acceptance may be inferred from the preparation or review of this document.

---

## Section 1 — Document Control & Governance Status

### 1.1 Document Metadata

| Control Field | Value |
|---|---|
| **Document Title** | Blocker 5 — Formal Manifest Schema & Validator Proposal |
| **Governing Baseline** | SAKUVA Plan 012 Revision 6 (Renewed Layer 1 Approved — governance document only) |
| **Revision** | 2 (supersedes Revision 1 draft for review purposes; Revision 1 remains unmodified) |
| **Document Status** | `DRAFT — FOR PROJECT OWNER REVIEW` |
| **Authorization Reference** | `None` |
| **Approval Status** | `NOT APPROVED` |
| **Implementation Status** | `NOT AUTHORIZED` |
| **Preparation Context** | Antigravity / Gemini 4 Neon (documentation-only proposal) |
| **Governance Scope** | Documentation-only proposal for Mandatory Pre-Stage-3 Gate (Blocker 5) |

### 1.2 Governance Boundaries & Non-Inference Rules

1. **Normative vs. Proposed Separation:** Every provision in this document is explicitly labeled either as a **Normative Requirement (Supplied Source Excerpt)** or as a **Proposed Technical Design (`PROPOSED — NOT APPROVED`)**. Proposed designs MUST NOT be treated as approved Plan 012 requirements.
2. **Strict Non-Inference:** Preparing, reviewing, or discussing this Revision 2 proposal does NOT grant:
   - Approval of `B5-D01` through `B5-D05`;
   - Closure of Blocker 5;
   - Layer 3 Evidence Acceptance for Stage 2;
   - Layer 2 Operational Authorization for Stage 3 or any other stage;
   - Permission to create or edit Plan 012 Revision 6, Revision 1, JSON Schema files, validator code, manifests, or `LOCAL_PATH_MAP.json`; or
   - Permission to access, inspect, hash, scan, or collect metadata from Class III paths.
3. **Fail-Closed Governance Principle:** Any unresolved requirement, unverified verbatim field definition, or unapproved decision remains **`PENDING`** and **`BLOCKED`** until explicitly decided by the Project Owner.

---

## Section 2 — Executive Summary

### 2.1 Why Blocker 5 Exists

Plan 012 Revision 6 established the **three-way logical manifest architecture** as a governance principle (`Master Compliance Section 8`) and confirmed **Class III strict non-interference** (`Policy Decisions A & B`), while deliberately deferring five formal technical specifications prior to Stage 3 manifest freeze:

1. Exact top-level JSON keys;
2. Path-exclusion register field definitions;
3. Formal JSON Schema;
4. Validator design specification; and
5. Automated exclusion validation procedure.

Without explicit Project Owner approval of all five formalization elements, there is no approved, machine-verifiable contract capable of enforcing logical separation across Class I/II, Class IV, and Class III entries before freezing the Stage 3 backup manifest.

### 2.2 Why Formal Schema & Validator Design Are Mandatory

A formal schema and a filesystem-independent validator specification are mandatory to ensure that:

- Class I / Class II eligible manifest entries conform strictly to Plan 012 Revision 6 normative fields and `security_scan_status` rules (`§1.2 point 2.1`);
- Class IV exclusion entries remain structurally separated from eligible entries and faithfully reflect individual Project Owner decisions (`DEC-P12-10`) rather than raw Stage 2 inventory recommendations (`§1.3.A`);
- Class III sensitive paths remain strictly path-only with zero filesystem metadata or content exposure (`Policy Decisions A & B`); and
- Public repository metadata hygiene (`DEC-P12-09`) is deterministically enforced without depending on or generating `LOCAL_PATH_MAP.json`.

### 2.3 Why Stage 3 Cannot Proceed

Under `Source 7 (Blocker 5 / Stage 3 Gate)`, manifest freeze and Stage 3 backup execution MUST remain blocked until:

1. The Project Owner explicitly approves all five Blocker 5 formalization elements (`B5-D01`–`B5-D05`);
2. All prerequisite decisions (including Layer 3 Stage 2 Evidence Acceptance and individual `DEC-P12-10` dispositions) are explicitly resolved; and
3. A separate, explicit Layer 2 Operational Authorization for Stage 3 is granted by the Project Owner.

### 2.4 Summary of Revision 2 Changes vs. Revision 1

Revision 2 corrects factual and structural gaps identified after Revision 1:

- Integrates all **12 verbatim Stage 2 inventory fields** (`§1.3.A`) while maintaining strict conceptual separation between the Stage 2 inventory artifact and the formal manifest schema;
- Removes the unsupported **18 Class IV container directories** assumption (`Correction A` — `18` pertains to iOS PNG icon assets in `§4.A`, not Class IV container directories);
- Corrects source attribution for the **six `security_scan_status` values** to **`§1.2 point 2.1`** (`Correction B`);
- Separates the **six `security_scan_status` states**, the **four asset verification states**, diagnostic results (`PARSER_UNAVAILABLE`), and governance decisions into distinct non-merged domains (`Correction B`, `Correction C`);
- Adds an explicit **Class IV → Class III Reclassification Safeguard** (`Section 8`);
- Formalizes a **filesystem-independent validator boundary** (`Section 10`) that prohibits any Class III filesystem operation by design; and
- Tightens `DEC-P12-09` deterministic local-path redaction and `LOCAL_PATH_MAP.json` prohibition constraints.

---

## Section 3 — Normative Source Register

> **Source Verification Distinction:** Rows marked `Supplied Excerpt — Reconciled` are grounded strictly in the verbatim source summaries and corrections supplied by the Project Owner for Revision 2. Provisions located in un-supplied portions of Plan 012 Revision 6 (such as the remaining five verbatim field names/types of the six-field Class I/II eligible manifest entry) are explicitly marked `Not Supplied in Revision 2 Excerpts — Requires Verbatim Verification` and are **not** reconstructed from assumptions.

| Source ID | Exact Supplied Source Location | Normative Requirement (Supplied Basis) | Affected B5 Decision(s) | Reconciliation Status |
|---|---|---|---|---|
| **SRC-01** | Master Compliance Section 5 (clarified by Correction C) | Four objective asset verification states: `VERIFIED`, `NOT VERIFIED`, `SUSPICIOUS`, `OWNER REVIEW REQUIRED`. If a trusted local image decoder is unavailable during structural validation, record `PARSER_UNAVAILABLE` verbatim as a diagnostic result and automatically retain the file in fail-closed `NOT VERIFIED`. | `B5-D03`, `B5-D04`, `B5-D05` | Supplied Excerpt — Reconciled |
| **SRC-02** | Master Compliance Section 8 | Manifest architecture MUST maintain three-way logical separation. Five formalization elements MUST be submitted and explicitly approved: (1) exact top-level JSON keys, (2) path-exclusion register field definitions, (3) formal JSON Schema, (4) validator design specification, (5) automated exclusion validation procedure. | `B5-D01`, `B5-D02`, `B5-D03`, `B5-D04`, `B5-D05` | Supplied Excerpt — Reconciled |
| **SRC-03** | Policy Decisions A & B | Class III sensitive files (including `.env`, `.pem`, and credential directories) MUST be excluded exclusively through a path-only exclusion register. Strict prohibitions: no opening, no content reading, no hashing, no content scanning, no filesystem metadata collection, no `size_bytes`, no timestamps, no `stat()`. Class III path exclusion has highest precedence and MUST be applied before Class IV metadata inventory procedures. | `B5-D01`, `B5-D02`, `B5-D03`, `B5-D04`, `B5-D05` | Supplied Excerpt — Reconciled |
| **SRC-04** | `DEC-P12-09` | Public Repository Metadata Hygiene requires deterministic redaction of local absolute paths (e.g., `D:\Backups\sakuva-p12\` MUST be represented as `<LOCAL_BACKUP_ROOT>`). Creation of `LOCAL_PATH_MAP.json` is `NOT AUTHORIZED` unless explicitly overridden by a new, separate Layer 2 authorization. Schema and validator MUST NOT depend on, generate, or require `LOCAL_PATH_MAP.json`. | `B5-D01`, `B5-D03`, `B5-D04`, `B5-D05` | Supplied Excerpt — Reconciled |
| **SRC-05** | `DEC-P12-10` | Project Owner MUST individually review all 40 ephemeral files; approval based solely on aggregate counts is prohibited. Owner may: approve an exclusion, retain `OWNER REVIEW REQUIRED`, or reclassify an item as `Class II — Eligible` (which MUST undergo fail-closed security scanning). Technical recommendation MUST remain distinct from actual Owner decision. | `B5-D02`, `B5-D03`, `B5-D04`, `B5-D05` | Supplied Excerpt — Reconciled |
| **SRC-06** | `§1.3.A` Inventory Before Acceptance | Stage 2 inventory requires 12 specific fields (unique ID `C4-01`–`C4-40` or exact enumeration through final proposed classification). These 12 fields belong to the Stage 2 inventory, MUST NOT automatically become mandatory formal manifest fields, and MUST NEVER apply to Class III. | `B5-D02`, `B5-D03`, `B5-D05` | Supplied Excerpt — Reconciled |
| **SRC-07** | Blocker 5 / Stage 3 Gate | Mandatory Pre-Stage-3 Gate: manifest freeze and Stage 3 backup execution remain blocked until Project Owner explicitly approves a separate proposal covering all five formalization elements. | `B5-D01`–`B5-D05` | Supplied Excerpt — Reconciled |
| **COR-A** | Project Owner Correction A (referencing `§4.A`) | Plan 012 does NOT define 18 Class IV container directories (`18` refers to iOS PNG icon assets in `§4.A`). Preserve only the documented 40-file inventory and specifically identified preservation-sensitive paths. | `B5-D02`, `B5-D03`, `B5-D05` | Supplied Correction — Applied |
| **COR-B** | Project Owner Correction B (`§1.2 point 2.1`) | Exact six allowed values for `security_scan_status` on Class I / Class II manifest entries: `PASS`, `FINDING`, `NOT VERIFIED`, `VERIFIED`, `SUSPICIOUS`, `OWNER REVIEW REQUIRED`. MUST NOT be attributed to Section 5 or applied indiscriminately to Class III, Class IV, or global validator execution. | `B5-D02`, `B5-D03`, `B5-D04` | Supplied Correction — Applied |
| **COR-C** | Project Owner Correction C | Four asset verification states (`VERIFIED`, `NOT VERIFIED`, `SUSPICIOUS`, `OWNER REVIEW REQUIRED`) form a separate domain from `security_scan_status`. `PARSER_UNAVAILABLE` is a diagnostic result (not a fifth state) whose required consequence is `NOT VERIFIED`. | `B5-D03`, `B5-D04`, `B5-D05` | Supplied Correction — Applied |
| **GAP-01** | Plan 012 Rev 6 `§1.2` (un-supplied full excerpt) | Verbatim names, data types, and format rules of the remaining five fields (other than `security_scan_status`) in the approved six-field Class I / Class II eligible entry, plus any normative root-level header requirements. | `B5-D01`, `B5-D02`, `B5-D03` | Not Supplied in Revision 2 Excerpts — Requires Verbatim Verification Before Final Schema Freeze |

---

## Section 4 — Formal Manifest Architecture

### 4.1 Normative Three-Way Logical Separation (`SRC-02`, `SRC-03`)

The formal manifest architecture MUST maintain strict three-way logical and operational separation:

| Logical Collection | Governed Classification | Purpose | Security & Processing Boundary |
|---|---|---|---|
| **Collection 1 — Eligible Entries** | Class I and Class II (`ELIGIBLE`) | Records repository files eligible for Stage 3 backup preservation and integrity verification. | Uses the normative six-field Class I/II structure including `security_scan_status` (`§1.2 point 2.1`). Manifest inclusion alone NEVER implies verification or Layer 3 acceptance. |
| **Collection 2 — Class IV Exclusion Register** | Class IV (40 ephemeral / gitignored files under `§1.3.A` & `DEC-P12-10`) | Records individually reviewed exclusion decisions (and tracks pending Owner dispositions) separately from eligible files. | Strictly distinct from Collection 1 and Collection 3. Technical Stage 2 inventory recommendations MUST NOT be treated as approved exclusions without individual Project Owner disposition (`DEC-P12-10`). |
| **Collection 3 — Class III Path-Only Exclusion Register** | Class III (sensitive files, including `.env`, `.pem`, and credential directories) | Records path-only exclusion entries ensuring sensitive paths are never processed by backup, inventory, hashing, or scanning workflows. | **Strict non-interference (`Policy Decisions A & B`).** Zero opening, reading, hashing, scanning, `size_bytes`, timestamps, `stat()`, or filesystem metadata. **Highest precedence:** MUST be applied before any Class IV metadata inventory or Collection 1/2 processing. |

### 4.2 Architectural Constraints

1. **Disjointness:** A single repository-relative path MUST NOT appear simultaneously in more than one of the three collections.
2. **Non-Propagation:** An entry's status in one collection MUST NOT automatically reclassify or approve an entry in another collection.
3. **No Container-Directory Collection (`COR-A`):** This architecture intentionally omits any "18 container directories" structure; only the documented 40-file Class IV inventory and explicitly identified preservation-sensitive paths are modeled.
4. **Candidate Key Disclaimer:** All root JSON key names presented in Section 5 are **`PROPOSED`** design candidates only and have **NOT** been approved by the Project Owner.

---

## Section 5 — Candidate Top-Level JSON Structure

> **Status:** `PROPOSED — PENDING PROJECT OWNER DECISION (B5-D01)`

### 5.1 Illustrative Candidate Root Structure (`PROPOSED`)

The following three root keys are **design candidates only**, not approved normative identifiers:

```json
{
  "eligible_entries": [],
  "class_iv_exclusions": [],
  "class_iii_path_exclusions": []
}
```

| Proposed Root Key (`PROPOSED`) | Expected Type (`PROPOSED`) | Mapped Logical Collection | Approval Status |
|---|---|---|---|
| `eligible_entries` | `array` of Class I/II entry objects | Collection 1 — Class I / Class II Eligible Entries | `PENDING (B5-D01)` |
| `class_iv_exclusions` | `array` of Class IV exclusion-register objects | Collection 2 — Class IV Exclusion Register | `PENDING (B5-D01)` |
| `class_iii_path_exclusions` | `array` of Class III path-only entries (string or restricted object; see Section 6C) | Collection 3 — Class III Path-Only Exclusion Register | `PENDING (B5-D01)` |

### 5.2 Provenance & Additional Top-Level Metadata Evaluation (Unresolved)

A root JSON object containing only the three collection arrays maximizes minimalism and prevents unauthorized root fields (`additionalProperties: false`). However, operational auditability and `DEC-P12-09` redaction governance raise the question of whether top-level provenance metadata should be explicitly authorized or excluded.

Because no supplied excerpt establishes final root provenance keys, **all of the following remain unresolved decisions (`PENDING PROJECT OWNER DECISION`)** and are **NOT** decided or added in this proposal:

| Potential Top-Level Metadata Topic | Governance Consideration | Decision Status |
|---|---|---|
| **Manifest schema version** | Supports explicit contract versioning during Stage 3 freeze and validator matching. | `UNRESOLVED — PENDING (B5-D01)` |
| **Plan revision metadata** | Links the manifest explicitly to Plan 012 Revision 6. | `UNRESOLVED — PENDING (B5-D01)` |
| **Commit reference (`HEAD`)** | Binds the frozen manifest to a single point-in-time Git commit. | `UNRESOLVED — PENDING (B5-D01)` |
| **Generation timestamp** | Records point-in-time freshness (with timezone). | `UNRESOLVED — PENDING (B5-D01)` |
| **Redaction indicator (`DEC-P12-09`)** | Records explicit compliance with `<LOCAL_BACKUP_ROOT>` redaction and absence of `LOCAL_PATH_MAP.json`. | `UNRESOLVED — PENDING (B5-D01)` |
| **Any additional top-level keys** | MUST be rejected by strict schema validation unless explicitly approved by the Project Owner. | `UNRESOLVED — PENDING (B5-D01)` |

---

## Section 6 — Candidate Entry Definitions

> **Status:** Normative constraints are cited explicitly; all candidate object shapes and field names not verbatim in supplied excerpts remain **`PROPOSED — PENDING PROJECT OWNER DECISION (B5-D02)`**.

### 6A. Class I / Class II Eligible Entries

- **Normative Requirements (Supplied Basis):**
  - Governed by the Plan 012 Revision 6 six-field Class I / Class II eligible entry contract.
  - **`security_scan_status` (`§1.2 point 2.1` — Normative):** MUST accept ONLY one of the exact six permitted values:
    - `PASS`
    - `FINDING`
    - `NOT VERIFIED`
    - `VERIFIED`
    - `SUSPICIOUS`
    - `OWNER REVIEW REQUIRED`
- **Distinction From Other Verification Domains:**
  - `security_scan_status` reflects the Class I/II security-scan outcome under `§1.2 point 2.1`.
  - It MUST NOT be conflated with:
    1. The four objective asset verification states (`VERIFIED`, `NOT VERIFIED`, `SUSPICIOUS`, `OWNER REVIEW REQUIRED`) used for structural asset verification (`SRC-01` / `COR-C`);
    2. The verbatim diagnostic result `PARSER_UNAVAILABLE` (which is a diagnostic output, not a seventh `security_scan_status` value); or
    3. Project Owner governance acceptance (Layer 3).
- **Verbatim Gap Notice (`GAP-01`):** The verbatim field names, data types, and format patterns for the **remaining five fields** of the six-field Class I / Class II manifest entry were not included in the supplied Revision 2 excerpts. Those five fields MUST be reconciled verbatim against authoritative Plan 012 Revision 6 `§1.2` before finalizing `B5-D02` and `B5-D03` and are **not** invented here.

### 6B. Class IV Exclusion Entries (`PROPOSED`)

- **Relationship to the 12-Field Stage 2 Inventory (`§1.3.A`):**
  - The 12 fields specified in `§1.3.A` (documented in full in Section 7) define the **Stage 2 Inventory Before Acceptance**—an evidence and decision-support artifact produced to inform individual Project Owner review under `DEC-P12-10`.
  - The formal manifest's Class IV exclusion register is a **distinct governance artifact** recording the exclusion register state for Stage 3 manifest freeze. The 12 inventory fields MUST NOT be blindly copied as mandatory fields of every formal manifest entry.
- **Candidate Class IV Exclusion-Register Fields (`PROPOSED — PENDING B5-D02`):**

| Candidate Field (`PROPOSED`) | Proposed Type | Purpose | Normative Link / Constraint |
|---|---|---|---|
| `inventory_id` | `string` | Deterministic link back to Stage 2 inventory item (`C4-01`–`C4-40`). | Traceability to `§1.3.A` Field #1 & `DEC-P12-10` individual review. |
| `path` | `string` | Normalized exact repository-relative path. | Traceability to `§1.3.A` Field #2; MUST obey `DEC-P12-09` redaction. |
| `sha256` | `string` (64 lowercase hex) | Full SHA-256 digest from authorized inventory evidence. | Traceability to `§1.3.A` Field #4 (applicable ONLY while item remains Class IV; see Section 8). |
| `proposed_classification` | `string` (enum) | Technical recommendation recorded in Stage 2 inventory (`Class IV — Proposed Exclusion`, `Class II — Reclassify Eligible`, or `OWNER REVIEW REQUIRED`). | Traceability to `§1.3.A` Field #12; MUST NEVER be treated as an approved disposition. |
| `owner_decision` | `string` (enum — exact values `PENDING B5-D02`) | Explicit individual Project Owner disposition (`DEC-P12-10`): approved exclusion, retained `OWNER REVIEW REQUIRED`, or reclassified `Class II — Eligible` (or explicit pending state prior to decision). | Required by `DEC-P12-10` individual-review mandate; aggregate-count approval prohibited. |
| `exclusion_rationale` | `string` | Concise reference/justification linked to Stage 2 inventory rationale. | Traceability to `§1.3.A` Field #8. |

> **Design Note:** Whether additional `§1.3.A` evidence fields (such as `size_bytes`) are retained in the formal Class IV exclusion register or kept solely in the immutable Stage 2 inventory evidence artifact requires explicit Project Owner determination under `B5-D02`. No 18-container-directory fields are included (`COR-A`).

### 6C. Class III Path-Only Exclusions (`PROPOSED`)

- **Non-Negotiable Normative Invariants (`Policy Decisions A & B` / Rule A):**
  - A Class III entry MUST NOT contain `sha256`, `size_bytes`, filesystem timestamps, `stat()` outputs, filesystem metadata, scan results, or any content-derived information.
  - Class III entries MUST NEVER use the 12-field `§1.3.A` inventory structure or the Class I/II `security_scan_status` enum.
- **Two Candidate Representations (`PROPOSED — PENDING B5-D02`):**

| Option (`PROPOSED`) | Illustrative Representation (`PROPOSED`) | Pros | Trade-offs |
|---|---|---|---|
| **Option 6C-1: Bare Repository-Relative Path String** | `"frontend/.env.local"` | Structurally impossible to attach forbidden metadata fields; minimal surface area; maximum simplicity. | Cannot carry a static non-filesystem rule reference inline alongside the path. |
| **Option 6C-2: Restricted Path-Only Object** | `{ "path": "frontend/.env.local", "exclusion_rule": "<approved-static-rule-id>" }` | Preserves explicit traceability to the static path-matching rule that triggered Class III precedence while forbidding all filesystem/content keys via `additionalProperties: false`. | Slightly richer object schema requiring explicit Owner approval of the exact allowed static key(s). |

Both options strictly exclude all filesystem metadata and content-derived fields, and **both remain `PROPOSED` until the Project Owner selects one under `B5-D02`**.

---

## Section 7 — Class IV Inventory and Owner Decision Traceability

### 7.1 Normative 12-Field Stage 2 Inventory (`§1.3.A` — Supplied Excerpt)

The Stage 2 Inventory Before Acceptance requires all 12 fields below for each of the 40 ephemeral files. These fields belong to the **Stage 2 inventory artifact** and MUST NEVER be applied to Class III paths.

| # | Normative Inventory Field (`§1.3.A`) | Exact Supplied Requirement |
|---|---|---|
| **1** | **Unique file ID** | Deterministic identifier from `C4-01` through `C4-40`, or exact observed enumeration. |
| **2** | **Exact path** | Normalized, exact repository-relative path. |
| **3** | **File size** | Exact file size in bytes on disk. |
| **4** | **SHA-256** | Full hexadecimal SHA-256 digest calculated directly from disk bytes. |
| **5** | **File type** | Detected type or format, such as text, XML, JSON, shell script, JAR, or binary cache. |
| **6** | **Ownership / generation context** | Creating or owning tool, SDK, IDE, or agent, together with the matching `.gitignore` rule identified through `git check-ignore -v`. |
| **7** | **Last-modified information** | Filesystem last-modified timestamp, including timezone, when available. |
| **8** | **Proposed exclusion rationale** | Concrete, item-specific justification for the proposed exclusion. |
| **9** | **May contain unique project information?** | Explicit `YES`, `NO`, or `UNCERTAIN`. |
| **10** | **Is reproducible?** | Explicit `YES` with exact regeneration command or mechanism, `NO`, or `UNCERTAIN`. |
| **11** | **Referenced by any mandatory document or workflow?** | Explicit `YES` with exact reference citation, `NO`, or `UNCERTAIN`. |
| **12** | **Final proposed classification** | Exactly one of: `Class IV — Proposed Exclusion`, `Class II — Reclassify Eligible`, or `OWNER REVIEW REQUIRED`. |

### 7.2 Individual Review & Decision Traceability Model (`DEC-P12-10`)

1. **Individual File Review Mandatory:** Every one of the 40 ephemeral files (`C4-01`–`C4-40`) MUST receive an individual Project Owner review and disposition. Approval based solely on aggregate counts (e.g., "approve all 26" without item-level linkage, or auto-approving `Class IV — Proposed Exclusion`) is **prohibited**.
2. **Deterministic Traceability:** Each Class IV manifest entry links back to its immutable Stage 2 inventory record via deterministic `inventory_id` (`C4-01`–`C4-40`) and normalized exact repository-relative `path`.
3. **Separation of Recommendation vs. Owner Decision:** Field #12 (`Final proposed classification`) is a technical recommendation only. An item's formal disposition exists ONLY when the Project Owner explicitly records one of the permitted `DEC-P12-10` outcomes:
   - **Approve exclusion** → item remains in Collection 2 (`Class IV Exclusion Register`) with explicit approved-exclusion status;
   - **Retain `OWNER REVIEW REQUIRED`** → item remains unresolved and blocks final exclusion approval until resolved;
   - **Reclassify as `Class II — Eligible`** → item moves out of Collection 2 and MUST undergo **fail-closed security scanning** before inclusion in Collection 1 (`Class I / Class II Eligible Entries`) with a valid `§1.2 point 2.1` `security_scan_status`.
4. **Preservation of Original Inventory History:** The Stage 2 12-field inventory MUST be preserved unmodified as historical audit evidence. Subsequent Owner decisions or reclassifications record new governance state without erasing or rewriting the original Stage 2 inventory record.
5. **No Invented Decisions:** No Project Owner disposition under `DEC-P12-10` is assumed or recorded in this proposal.

---

## Section 8 — Class IV to Class III Reclassification Safeguard

> **Status:** `PROPOSED SAFEGUARD — NOT YET APPROVED BY PROJECT OWNER (B5-D02 / B5-D05)`

### 8.1 Risk Addressed

If an ephemeral file initially inventoried under Stage 2 Class IV (for example, an ephemeral `.env`-suffixed file escalated for Owner review) is subsequently determined by the Project Owner to be sensitive **Class III**, a naive manifest transfer could leak previously recorded `sha256`, `size_bytes`, or filesystem timestamps into the Class III path-only exclusion register—directly violating `Policy Decisions A & B`.

### 8.2 Proposed Transition Safeguard Rules (`PROPOSED`)

When any item is reclassified from Class IV to Class III:

1. **Complete Stripping in the Class III Manifest Entry:**
   - Previously collected `sha256` MUST NOT appear in the Class III manifest entry.
   - Previously collected `size_bytes` MUST NOT appear in the Class III manifest entry.
   - Previously collected filesystem timestamps MUST NOT appear in the Class III manifest entry.
   - No `file_type`, `ownership`, or content-derived detail from Stage 2 inventory MAY be copied into the Class III manifest entry.
2. **Zero New Access:**
   - No new filesystem metadata MAY be collected on the reclassified path.
   - No Class III content access, opening, reading, hashing, scanning, or `stat()` MAY occur after reclassification.
3. **Removal From Collection 2:** The path MUST be removed from Collection 2 (`Class IV Exclusion Register`) and placed exclusively in Collection 3 (`Class III Path-Only Exclusion Register`) under Class III-first precedence so no cross-collection duplication exists.
4. **Historical Record vs. Active Manifest Separation:**
   - **Existing Stage 2 historical evidence** (already produced prior to reclassification under authorized read-only inspection) is governed as a frozen historical audit record—its retention or redaction handling is a separate Project Owner governance matter and MUST NOT be silently mutated without authorization.
   - **Transferring prohibited metadata from that historical record into the Class III manifest entry** is strictly prohibited. The Class III manifest entry MUST contain ONLY the approved path-only representation (Section 6C).

---

## Section 9 — Candidate JSON Schema Design

> **Status:** `PROPOSED — ILLUSTRATIVE FRAGMENTS ONLY — NOT AN APPROVED OR EXECUTABLE ARTIFACT (B5-D03)`  
> Because top-level keys (`B5-D01`), exact Class III/IV entry shapes (`B5-D02`), and verbatim remaining five fields of the six-field Class I/II entry (`GAP-01`) are not yet finalized, the fragments below are **illustrative design drafts only** and MUST NOT be deployed or executed as a final JSON Schema.

### 9.1 Proposed Schema Design Principles (`PROPOSED`)

1. **Strict Object Validation:** All manifest objects SHOULD enforce explicit `type: "object"`, explicit `required` arrays, and `additionalProperties: false` to prevent unauthorized fields.
2. **Explicit Data Types & Formats:** Paths MUST be normalized repository-relative strings (forward-slash normalized, no leading drive letters or local absolute paths); SHA-256 hashes (where permitted in Collections 1 and 2 ONLY) MUST match 64 lowercase hexadecimal characters (`^[0-9a-f]{64}$`).
3. **Supported Enumerations Only:**
   - Collection 1 `security_scan_status` MUST enforce the exact six normative values from `§1.2 point 2.1`.
   - No unapproved merged enum MAY combine `security_scan_status`, asset verification states, diagnostics, and governance decisions.
4. **Class III Anti-Metadata Enforcement:** Collection 3 item schema MUST structurally forbid `sha256`, `size_bytes`, timestamps, and all other filesystem/content keys (either via `type: "string"` for Option 6C-1 or strict `additionalProperties: false` with only approved static path-only keys for Option 6C-2).
5. **`DEC-P12-09` Redaction & Zero `LOCAL_PATH_MAP.json` Dependency:**
   - Schema constraints MUST reject unredacted local absolute backup paths (e.g., Windows drive-letter paths such as `D:\Backups\sakuva-p12\` or raw local filesystem roots) in applicable public manifest fields, requiring deterministic `<LOCAL_BACKUP_ROOT>` redaction wherever a backup-root reference is permitted.
   - Schema definitions MUST NOT reference, require, or validate against `LOCAL_PATH_MAP.json`.

### 9.2 Illustrative Schema Fragments (`PROPOSED — NON-EXECUTABLE`)

```json
{
  "$comment": "ILLUSTRATIVE FRAGMENT ONLY — DRAFT REV 2 — NOT APPROVED, NOT EXECUTABLE. Draft version ($schema) and $id remain UNRESOLVED pending B5-D03.",
  "type": "object",
  "additionalProperties": false,
  "required": [
    "eligible_entries",
    "class_iv_exclusions",
    "class_iii_path_exclusions"
  ],
  "properties": {
    "eligible_entries": {
      "type": "array",
      "items": {
        "$ref": "#/$defs/proposed_class_i_ii_entry"
      }
    },
    "class_iv_exclusions": {
      "type": "array",
      "items": {
        "$ref": "#/$defs/proposed_class_iv_exclusion_entry"
      }
    },
    "class_iii_path_exclusions": {
      "type": "array",
      "items": {
        "$ref": "#/$defs/proposed_class_iii_path_only_entry"
      }
    }
  },
  "$defs": {
    "normative_security_scan_status": {
      "$comment": "NORMATIVE ENUM — Plan 012 Rev 6 §1.2 point 2.1 (Class I/II ONLY)",
      "type": "string",
      "enum": [
        "PASS",
        "FINDING",
        "NOT VERIFIED",
        "VERIFIED",
        "SUSPICIOUS",
        "OWNER REVIEW REQUIRED"
      ]
    },
    "proposed_repo_relative_path": {
      "$comment": "PROPOSED — rejects Windows drive letters, UNC paths, leading slashes, and unredacted local backup roots per DEC-P12-09",
      "type": "string",
      "minLength": 1,
      "not": {
        "pattern": "(^[A-Za-z]:[\\\\/]|^\\\\\\\\|^/|LOCAL_PATH_MAP\\.json)"
      }
    },
    "proposed_class_i_ii_entry": {
      "$comment": "ILLUSTRATIVE PLACEHOLDER — Remaining 5 verbatim field names/types from Plan 012 Rev 6 §1.2 MUST be verified verbatim (GAP-01) before finalizing B5-D03",
      "type": "object",
      "additionalProperties": false,
      "required": [
        "security_scan_status"
      ],
      "properties": {
        "security_scan_status": {
          "$ref": "#/$defs/normative_security_scan_status"
        }
      }
    },
    "proposed_class_iv_exclusion_entry": {
      "$comment": "PROPOSED — Exact field set and owner_decision enum remain PENDING B5-D02",
      "type": "object",
      "additionalProperties": false,
      "required": [
        "inventory_id",
        "path",
        "sha256",
        "proposed_classification",
        "owner_decision"
      ],
      "properties": {
        "inventory_id": {
          "type": "string",
          "pattern": "^C4-(0[1-9]|[1-3][0-9]|40)$"
        },
        "path": {
          "$ref": "#/$defs/proposed_repo_relative_path"
        },
        "sha256": {
          "type": "string",
          "pattern": "^[0-9a-f]{64}$"
        },
        "proposed_classification": {
          "type": "string",
          "enum": [
            "Class IV — Proposed Exclusion",
            "Class II — Reclassify Eligible",
            "OWNER REVIEW REQUIRED"
          ]
        },
        "owner_decision": {
          "$comment": "PROPOSED — exact approved disposition strings PENDING B5-D02 / DEC-P12-10",
          "type": "string",
          "minLength": 1
        },
        "exclusion_rationale": {
          "type": "string",
          "minLength": 1
        }
      }
    },
    "proposed_class_iii_path_only_entry": {
      "$comment": "PROPOSED — Illustrates Option 6C-1 (bare path string). If Option 6C-2 (restricted path-only object) is selected under B5-D02, it MUST still use additionalProperties:false and forbid sha256, size_bytes, timestamps, and all filesystem/content fields.",
      "$ref": "#/$defs/proposed_repo_relative_path"
    }
  }
}
```

---

## Section 10 — Validator Design Specification

> **Status:** `PROPOSED ARCHITECTURAL SPECIFICATION — NOT IMPLEMENTED, NOT EXECUTED, NOT AUTHORIZED (B5-D04)`

### 10.1 Filesystem-Independent Validator Architecture (`PROPOSED`)

The manifest validator is proposed as a **pure, deterministic, filesystem-independent document-and-policy verifier**. It MUST NOT act as a repository inventory tool, file scanner, or manifest generator.

### 10.2 Strictly Bounded Permitted Inputs (`PROPOSED`)

The validator MUST accept **only** the following three inputs:

1. **Manifest JSON input** (the candidate manifest document under evaluation);
2. **Approved formal JSON Schema** (once approved under `B5-D03`); and
3. **Approved static path-matching ruleset** (the Owner-approved Class III path-exclusion patterns and redaction patterns).

### 10.3 Explicit Prohibitions on Class III Paths (Non-Negotiable Invariant)

By architectural design, the validator MUST NEVER perform filesystem operations against Class III paths. The following operations are explicitly prohibited:

- `stat()` or `lstat()` calls;
- File opening (`open()`);
- Directory traversal (`listdir`, `walk`, `glob`, `scandir`);
- File content reads;
- Hash calculations (`sha256` or any other digest);
- Filesystem timestamp collection (`mtime`, `ctime`, `atime`);
- File size collection (`size_bytes`); and
- Any other filesystem metadata inspection or derivative metadata generation.

### 10.4 Proposed Validator Responsibilities & Fail-Closed Behavior (`PROPOSED`)

1. **Structural Validation:** Verify the manifest JSON document against the approved JSON Schema (rejecting missing required fields, wrong types, invalid enums, and unauthorized additional properties).
2. **Collection Separation & Precedence Verification:** Verify that every path matching the approved static Class III ruleset appears ONLY in Collection 3 (`Class III Path-Only Exclusions`), never in Collection 1 or Collection 2, and that no path appears in multiple collections.
3. **Class III Non-Interference Audit:** Confirm that zero Class III entries contain `sha256`, `size_bytes`, timestamps, or any filesystem/content-derived fields.
4. **Class IV Governance Consistency:** Confirm that Class IV entries do not conflate technical recommendations (`proposed_classification`) with Project Owner dispositions (`owner_decision`), and flag any unresolved `OWNER REVIEW REQUIRED` items without auto-approving them.
5. **`DEC-P12-09` Hygiene Enforcement:** Reject unredacted local absolute backup paths (requiring `<LOCAL_BACKUP_ROOT>`) and reject any reference to or dependency on `LOCAL_PATH_MAP.json`.
6. **Read-Only Immutability:** The validator MUST NEVER auto-fix, auto-reclassify, mutate, or rewrite the input manifest.
7. **Fail-Closed Handling:** If the approved schema or static ruleset is missing/unreadable, if the input JSON is malformed, if a security-boundary invariant is violated, or if classification is ambiguous, the validator MUST fail closed and MUST NOT emit a technical `PASS`.

---

## Section 11 — Validation Status and Diagnostic Semantics

Per `Rule E`, `Correction B`, and `Correction C`, the following four domains MUST remain strictly separated and MUST NOT be merged into a single enumeration:

### 11.1 Domain A — Class I / Class II `security_scan_status` (Normative — `§1.2 point 2.1`)

Applies **exclusively** to Class I / Class II eligible manifest entries:

- `PASS`
- `FINDING`
- `NOT VERIFIED`
- `VERIFIED`
- `SUSPICIOUS`
- `OWNER REVIEW REQUIRED`

> **Strict Rule:** A seventh `security_scan_status` value MUST NOT be introduced. This enum MUST NOT be applied indiscriminately to Class III entries, Class IV exclusion records, or global validator execution outcomes.

### 11.2 Domain B — Asset Verification States (Normative — `SRC-01` / `COR-C`)

Applies strictly to objective structural asset verification:

- `VERIFIED`
- `NOT VERIFIED`
- `SUSPICIOUS`
- `OWNER REVIEW REQUIRED`

### 11.3 Domain C — Diagnostic Results (`SRC-01` / `COR-C`)

- Includes verbatim **`PARSER_UNAVAILABLE`** when a trusted local image decoder is unavailable during structural validation.
- `PARSER_UNAVAILABLE` is a **diagnostic result**, NOT an additional verification state and NOT a `security_scan_status` value.
- **Required Fail-Closed Consequence:** Any asset encountering `PARSER_UNAVAILABLE` MUST automatically remain in the fail-closed **`NOT VERIFIED`** state and MUST NEVER be converted to `VERIFIED` or `PASS`.

### 11.4 Domain D — Governance Decisions (`DEC-P12-10`, Layer 2, Layer 3)

- Includes `OWNER REVIEW REQUIRED` (where an item awaits Project Owner disposition) and explicit Project Owner decisions (approve exclusion, retain `OWNER REVIEW REQUIRED`, reclassify to `Class II — Eligible`, approve `B5-D01`–`B5-D05`, grant Layer 3 acceptance, grant Layer 2 authorization).
- Governance decisions MUST remain strictly separate from automated validator technical outputs.

### 11.5 Global Halt Concept (`PROPOSED — PENDING PROJECT OWNER DECISION`)

- When a mandatory global safety boundary fails (e.g., missing approved schema, Class III path leaked into Collection 1/2, forbidden metadata present on a Class III entry, or unredacted local path violating `DEC-P12-09`), validation of the entire manifest SHOULD stop fail-closed rather than reporting partial success.
- Because Plan 012 Revision 6 does not define an approved global validator execution status taxonomy in the supplied excerpts, any global halt indicator (e.g., an execution-level halt flag separate from all entry-level states) is **`PROPOSED — PENDING PROJECT OWNER DECISION (B5-D04 / B5-D05)`**. It is explicitly distinct from entry-level `security_scan_status` (Domain A) and asset verification states (Domain B) and MUST NEVER be added to either enum.

---

## Section 12 — Automated Exclusion Validation Procedure

> **Status:** `PROPOSED CONCEPTUAL SEQUENCE — NOT AN EXECUTION AUTHORIZATION (B5-D05)`

The proposed filesystem-independent validation sequence operates strictly on the three permitted inputs (Section 10.2) in the following deterministic order:

1. **Step 1 — Input & Structural Validation:**
   - Parse the manifest JSON input and verify presence/integrity of the approved schema and approved static path-matching ruleset. Fail closed immediately if any required input is missing or malformed.
   - Validate the manifest document against the approved JSON Schema (root keys, required fields, types, formats, enums, `additionalProperties: false`).
2. **Step 2 — Class III-First Precedence Enforcement (`Policy Decisions A & B`):**
   - Evaluate every path string appearing anywhere in Collections 1, 2, and 3 against the approved static Class III path-matching ruleset **first** (pure string/pattern matching; zero filesystem calls).
   - If any path matching a Class III rule appears in Collection 1 (`eligible_entries`) or Collection 2 (`class_iv_exclusions`), immediately fail closed as a Class III boundary violation.
3. **Step 3 — Class III Path-Only Non-Interference Validation:**
   - Verify every Collection 3 entry conforms strictly to the approved path-only representation (Option 6C-1 or Option 6C-2) and contains zero forbidden fields (`sha256`, `size_bytes`, timestamps, filesystem metadata, or content-derived values).
   - Verify no Stage 2 Class IV metadata was carried over for any Class IV → Class III reclassified path (Section 8).
4. **Step 4 — Cross-Collection Disjointness & Class IV Structural Validation:**
   - Verify zero path overlap across Collections 1, 2, and 3.
   - Validate all Collection 2 (`class_iv_exclusions`) entries against the approved Class IV register fields without requiring or inventing any 18-container-directory entries (`COR-A`).
5. **Step 5 — Individual Project Owner Decision Verification (`DEC-P12-10`):**
   - Verify every Class IV item (`C4-01`–`C4-40`) carries an individual traceability ID and explicit Owner disposition record.
   - Reject aggregate-count-only approvals; confirm `Class IV — Proposed Exclusion` and `OWNER REVIEW REQUIRED` recommendations are never treated as approved exclusions without explicit Owner disposition.
6. **Step 6 — Class IV → Class II Reclassification Check (`DEC-P12-10`):**
   - For any item explicitly reclassified by the Project Owner as `Class II — Eligible`, verify it resides in Collection 1 (not Collection 2) and carries a valid `§1.2 point 2.1` `security_scan_status` evidencing fail-closed security scanning (not missing or bypassed).
7. **Step 7 — `DEC-P12-09` Redaction & Zero `LOCAL_PATH_MAP.json` Verification:**
   - Scan all manifest string fields for prohibited unredacted local absolute backup paths (e.g., `D:\Backups\sakuva-p12\` or raw local drive paths), confirming deterministic `<LOCAL_BACKUP_ROOT>` redaction wherever applicable.
   - Confirm zero references to or schema/input dependencies on `LOCAL_PATH_MAP.json`.
8. **Step 8 — Structured Validation Report Emission:**
   - Emit an auditable report separating structural, policy, security, diagnostic, governance, and overall execution sections (Section 15), failing closed on any unresolved error or boundary violation.

---

## Section 13 — Explicit Security Invariants

The following invariants are **non-negotiable** across all five Blocker 5 elements:

| Invariant ID | Security / Governance Invariant | Normative Rule | Source Basis |
|---|---|---|---|
| **INV-01** | **Class III Strict Non-Interference** | Class III sensitive files MUST remain completely untouched and excluded solely via path-only register. | Policy Decisions A & B |
| **INV-02** | **Class III-First Precedence** | Class III path-matching exclusion MUST execute before any Class IV inventory/validation or Class I/II processing. | Policy Decisions A & B |
| **INV-03** | **No Class III Filesystem Metadata** | Zero `size_bytes`, timestamps, `stat()`, or filesystem metadata MAY be collected or stored for Class III paths. | Policy Decisions A & B |
| **INV-04** | **No Class III Content Access** | Zero file opening, content reading, hashing, scanning, or directory traversal MAY occur on Class III paths. | Policy Decisions A & B |
| **INV-05** | **No `LOCAL_PATH_MAP.json`** | `LOCAL_PATH_MAP.json` MUST NOT be generated, required, or referenced by schema or validator unless overridden by a new, separate Layer 2 authorization. | `DEC-P12-09` |
| **INV-06** | **Deterministic Local Path Redaction** | Unredacted local absolute backup paths (e.g., `D:\Backups\sakuva-p12\`) MUST be rejected in public manifest fields in favor of `<LOCAL_BACKUP_ROOT>`. | `DEC-P12-09` |
| **INV-07** | **Individual Project Owner Review** | All 40 ephemeral Class IV files MUST be individually reviewed by the Project Owner. | `DEC-P12-10` |
| **INV-08** | **No Aggregate-Count Approval** | Approval based solely on aggregate counts or automatic promotion of proposed exclusions is strictly prohibited. | `DEC-P12-10` |
| **INV-09** | **Class II Fail-Closed Scanning** | Any Class IV item reclassified as `Class II — Eligible` MUST undergo fail-closed security scanning before eligible manifest inclusion. | `DEC-P12-10` |
| **INV-10** | **No Automatic Stage 3 Authorization** | Schema design, schema approval, or technical validation NEVER authorizes manifest freeze or Stage 3 execution. | Blocker 5 / Stage 3 Gate |
| **INV-11** | **No Conflation With Evidence Acceptance** | Technical schema validity MUST NEVER be conflated with Project Owner approval or Layer 3 Evidence Acceptance. | Master Compliance §2, §5, §8 |
| **INV-12** | **Strict Domain Separation of Statuses** | The six `§1.2 point 2.1` `security_scan_status` values, four asset verification states, `PARSER_UNAVAILABLE` diagnostic, and governance decisions MUST NEVER be merged into one enum; `PARSER_UNAVAILABLE` MUST retain `NOT VERIFIED`. | Corrections B & C; Master Compliance §5 |

---

## Section 14 — Unresolved Decisions Register

Approval of one decision below does **NOT** imply approval of any other decision.

| Decision ID | Decision Question | Current Proposal (`PROPOSED`) | Supporting Source(s) | Unresolved Issue(s) | Required Project Owner Decision | Status |
|---|---|---|---|---|---|---|
| **B5-D01** | What are the exact approved top-level JSON keys and root provenance metadata policy? | Three-collection root object (`eligible_entries`, `class_iv_exclusions`, `class_iii_path_exclusions`) with `additionalProperties: false`. | `SRC-02`, `SRC-03`, `SRC-04`, `GAP-01` | Final root key names; whether optional/required root provenance keys (manifest version, plan revision, commit ref, generation timestamp, redaction indicator) are approved or excluded. | Explicitly approve exact top-level key list and provenance policy (or specify revisions). | `PENDING` |
| **B5-D02** | What are the exact approved entry schemas for Class I/II, Class IV exclusions, and Class III path-only exclusions? | Class I/II six-field schema (with normative `§1.2 point 2.1` `security_scan_status`); separate Class IV exclusion register linked to `C4-01`–`C4-40` (without copying all 12 `§1.3.A` fields); Class III Option 6C-1 (bare path string) vs. Option 6C-2 (restricted path-only object); Class IV → Class III stripping safeguard (Section 8). | `SRC-02`, `SRC-03`, `SRC-05`, `SRC-06`, `COR-A`, `COR-B`, `GAP-01` | Verbatim verification of remaining 5 Class I/II fields (`GAP-01`); exact Class IV register fields & `owner_decision` enum; selection between Option 6C-1 vs. Option 6C-2 for Class III; approval of Section 8 reclassification safeguard. | Explicitly approve exact Class I/II, Class IV, and Class III entry definitions and Section 8 safeguard. | `PENDING` |
| **B5-D03** | What is the complete approved formal JSON Schema and redaction constraint set? | Strict schema with explicit types, `additionalProperties: false`, normative 6-value `security_scan_status`, Class III anti-metadata enforcement, `<LOCAL_BACKUP_ROOT>` redaction regex, and zero `LOCAL_PATH_MAP.json` dependency (Section 9). | `SRC-02`, `SRC-03`, `SRC-04`, `COR-B`, `GAP-01` | JSON Schema specification version (`$schema`), `$id`, finalized property definitions dependent on `B5-D01`/`B5-D02`/`GAP-01`, and exact approved redaction regexes. | Explicitly approve complete formal JSON Schema specification once `B5-D01`/`B5-D02`/`GAP-01` are resolved. | `PENDING` |
| **B5-D04** | What is the approved filesystem-independent validator design and status/diagnostic semantics? | Pure document+schema+static-ruleset validator with zero Class III filesystem I/O (`stat()`, open, traversal, hashing, reads prohibited) and strict four-domain status separation (Sections 10–11). | `SRC-01`, `SRC-02`, `SRC-03`, `SRC-04`, `COR-B`, `COR-C` | Formal approval of filesystem-independent boundary, approved static Class III ruleset format, and exact global execution/halt outcome taxonomy (Section 11.5). | Explicitly approve validator architecture specification and global execution/halt semantics. | `PENDING` |
| **B5-D05** | What is the approved automated exclusion-validation procedure and validation report model? | Eight-step deterministic procedure enforcing Class III-first precedence, Class IV individual Owner review checks, Class II reclassification scan checks, `DEC-P12-09` hygiene, and 6-part report model (Sections 12 & 15). | `SRC-02`, `SRC-03`, `SRC-04`, `SRC-05`, `SRC-06`, `SRC-07` | Formal approval of the 8-step validation sequence, exact error-handling behavior per step, and approved validation report schema/global outcome labels. | Explicitly approve automated exclusion-validation procedure and report model. | `PENDING` |

---

## Section 15 — Validation Report Model

> **Status:** `PROPOSED MODEL — NO APPROVED GLOBAL STATUS TAXONOMY INVENTED (B5-D04 / B5-D05)`

To prevent conflation between technical validation checks, diagnostic conditions, and human governance decisions, the validator output SHOULD be structured into six distinct, non-overlapping sections:

| Report Section (`PROPOSED`) | Contents Reported | Strict Separation Rule |
|---|---|---|
| **1. Structural Validation** | JSON parse validity, root key compliance, required fields, types, formats, enum membership, and `additionalProperties` checks. | Technical schema conformance only; does NOT assert policy compliance or Owner approval. |
| **2. Policy Validation** | Cross-collection disjointness, Class IV `C4-01`–`C4-40` traceability completeness, Class IV → Class II scan prerequisite verification, and `DEC-P12-09` redaction / zero `LOCAL_PATH_MAP.json` checks. | Evaluates adherence to documented Plan 012 policies without modifying the manifest. |
| **3. Security Validation** | Class III-first precedence check, zero Class III presence in Collections 1/2, zero prohibited metadata (`sha256`, `size_bytes`, timestamps) in Collection 3, and Class IV → Class III stripping verification. | Any security validation violation MUST fail closed and prevent a passing execution outcome. |
| **4. Diagnostic Results** | Tooling and parser diagnostics, including verbatim `PARSER_UNAVAILABLE` occurrences and affected asset IDs/paths (confirming automatic `NOT VERIFIED` retention). | Diagnostics are NEVER promoted into `security_scan_status` or `PASS`. |
| **5. Project Owner Decisions** | Item-by-item summary of recorded `DEC-P12-10` Owner dispositions vs. unresolved `OWNER REVIEW REQUIRED` counts (for visibility only—never auto-resolved). | Reflects external Project Owner governance state; validator CANNOT grant or infer approval. |
| **6. Overall Validator Execution Outcome** | Summary execution outcome for the validation run (including whether a global safety-boundary halt occurred). | **Exact approved global status taxonomy remains `PENDING PROJECT OWNER DECISION (B5-D04 / B5-D05)`.** NEVER equivalent to Layer 3 Evidence Acceptance or Stage 3 authorization. |

---

## Section 16 — Approval Requirements and Stage 3 Gate

### 16.1 Mandatory Approval Conditions for Blocker 5 Closure

Blocker 5 (`Mandatory Pre-Stage-3 Formal Manifest Schema & Validator Gate`) MUST remain **`BLOCKED`** until **all** of the following occur:

1. Verbatim verification of `GAP-01` (remaining five fields of the six-field Class I/II eligible entry and any normative root header requirements in Plan 012 Revision 6 `§1.2`);
2. Separate, explicit Project Owner approval for each of the five decisions:
   - `B5-D01` — Exact top-level JSON keys & provenance metadata;
   - `B5-D02` — Exact Class I/II, Class IV, and Class III entry definitions & reclassification safeguard;
   - `B5-D03` — Complete formal JSON Schema & `DEC-P12-09` redaction constraints;
   - `B5-D04` — Filesystem-independent validator specification & status/diagnostic semantics;
   - `B5-D05` — Automated exclusion-validation procedure & validation report model; and
3. Explicit Project Owner confirmation that Blocker 5 is satisfied.

### 16.2 Non-Equivalence of Technical Validity and Governance Authorization

Even after Blocker 5 is closed and a future authorized validator emits a clean technical validation report, technical schema validity alone **NEVER** establishes:

- Project Owner approval of individual `DEC-P12-10` dispositions;
- **Layer 3 Evidence Acceptance** (for Stage 2 or any future stage);
- **Layer 2 Operational Authorization** (to implement/run the validator, freeze the manifest, or execute backups); or
- **Stage 3 authorization**.

Each requires its own explicit, separate Project Owner decision under Plan 012 Revision 6.

---

## Section 17 — Revision 1 to Revision 2 Change Log

| Change ID | Area Changed | Revision 1 State | Revision 2 Correction / Enhancement | Governing Basis |
|---|---|---|---|---|
| **CHG-01** | Stage 2 Class IV Inventory Definition | Referenced 12 inventory columns conceptually without enumerating all 12 normative fields. | Enumerates all **12 normative `§1.3.A` fields** in full (Section 7.1) while preserving strict separation between the Stage 2 inventory and the formal manifest schema. | Source 6 (`§1.3.A`) |
| **CHG-02** | Removal of 18 Container Directories Assumption | Referenced "40 individual files and 18 container directories" as part of the Class IV baseline. | Completely removes the unsupported **18-container-directory** requirement and schema assumption; clarifies `18` pertains to iOS PNG icon assets in `§4.A`, preserving only the documented 40-file inventory. | Correction A (`§4.A`) |
| **CHG-03** | `security_scan_status` Source Attribution | Did not pinpoint `§1.2 point 2.1` or enumerate the exact six normative values. | Explicitly cites **`§1.2 point 2.1`** and lists all six normative values (`PASS`, `FINDING`, `NOT VERIFIED`, `VERIFIED`, `SUSPICIOUS`, `OWNER REVIEW REQUIRED`) strictly for Class I/II eligible entries. | Correction B (`§1.2 point 2.1`) |
| **CHG-04** | Status Domain Separation | Combined validation report statuses without cleanly separating `security_scan_status`, asset verification states, diagnostics, and governance decisions. | Establishes four strictly non-merged domains (Section 11) and explicitly forbids inventing a 7th `security_scan_status` value or an unapproved global status taxonomy. | Corrections B & C; Rule E |
| **CHG-05** | `PARSER_UNAVAILABLE` Handling | Omitted explicit diagnostic-to-state semantics for unavailable image decoders. | Explicitly defines `PARSER_UNAVAILABLE` as a verbatim diagnostic result (not a verification state) with mandatory fail-closed consequence `NOT VERIFIED`. | Source 1; Correction C |
| **CHG-06** | Class III Non-Interference & Representation | Listed Class III exclusions generally without explicitly contrasting bare path string vs. restricted path-only object or enumerating all prohibited operations in a dedicated invariant register. | Strengthens Class III non-interference into non-negotiable security invariants (`INV-01`–`INV-04`, Section 13), preserves Class III-first precedence, and presents Option 6C-1 vs. Option 6C-2 explicitly as `PROPOSED`. | Source 3 (Policy Decisions A & B); Rule A |
| **CHG-07** | Class IV → Class III Reclassification Safeguard | Not addressed in Revision 1. | Adds dedicated **Section 8** proposing strict stripping of prior `sha256`, `size_bytes`, and timestamps upon Class IV → Class III reclassification while distinguishing historical Stage 2 evidence from active manifest entries. | Source 3; Source 5; Section 8 requirement |
| **CHG-08** | Filesystem-Independent Validator Boundary & `DEC-P12-09` | Described validator prohibitions generally and deferred `DEC-P12-09` mainly to Section 9 reconciliation. | Specifies a strictly **filesystem-independent validator** bounded to 3 inputs (Section 10), explicitly forbids all Class III filesystem I/O, and integrates `DEC-P12-09` (`<LOCAL_BACKUP_ROOT>` redaction and zero `LOCAL_PATH_MAP.json` dependency) directly into candidate schema, validator, procedure, and invariant sections. | Source 3; Source 4 (`DEC-P12-09`); Rules C & D |

---
---

## Required Completion Report (Task Prompt Section 11)

- **Exact Output Path:** Delivered inline as a complete Markdown document in this chat response only (`no filesystem or workspace path written`). No workspace or disk destination path was explicitly authorized in the prompt or prior Project Owner decision (*"within the previously authorized chat-only scope"*, *"does not authorize workspace access, repository operations, file modifications"*), preserving zero workspace mutations and the untouched Stage 2 repository baseline. *(If you would like this Revision 2 document written to a specific path, please provide explicit destination-path authorization.)*
- **Document Revision and Status:** Revision `2` — `DRAFT — FOR PROJECT OWNER REVIEW`.
- **Sections Completed:** All **17/17** required sections (Section 1 through Section 17), plus mandatory header and governance notice.
- **Unresolved Decisions Retained:**
  - `B5-D01` (`PENDING`): Exact top-level JSON keys and provenance metadata policy.
  - `B5-D02` (`PENDING`): Verbatim remaining 5 fields of Class I/II eligible entry (`GAP-01`), exact Class IV exclusion-register fields & `owner_decision` enum, Class III Option 6C-1 vs. Option 6C-2 selection, and Section 8 Class IV → Class III safeguard.
  - `B5-D03` (`PENDING`): Formal JSON Schema draft version, `$id`, complete property definitions, and exact redaction constraints.
  - `B5-D04` (`PENDING`): Filesystem-independent validator specification, static ruleset format, and global execution/halt outcome taxonomy.
  - `B5-D05` (`PENDING`): Automated exclusion-validation procedure and validation report model.
- **Pre-Completion Quality Review (15/15 Checks):**
  1. All 17 required sections present: **PASS**.
  2. Correct source mapping (`Sources 1–7`, `Corrections A–C`, plus honest disclosure of un-supplied `GAP-01`): **PASS**.
  3. Complete 12-field `§1.3.A` inventory list preserved verbatim: **PASS**.
  4. Correct six `security_scan_status` states attributed to `§1.2 point 2.1`: **PASS**.
  5. Correct four asset verification states kept in a separate domain: **PASS**.
  6. Correct `PARSER_UNAVAILABLE` diagnostic handling → fail-closed `NOT VERIFIED`: **PASS**.
  7. Unsupported 18-container-directory assumption removed (`§4.A` iOS PNG clarification applied): **PASS**.
  8. Explicit Class III non-interference invariants documented (`INV-01`–`INV-04`, Rule A): **PASS**.
  9. Correct Class III-first precedence enforced across architecture, procedure, and invariants: **PASS**.
  10. Correct `DEC-P12-09` deterministic redaction (`<LOCAL_BACKUP_ROOT>`) and zero `LOCAL_PATH_MAP.json` restrictions: **PASS**.
  11. Explicit unresolved decisions retained in Section 14 (`B5-D01`–`B5-D05` all `PENDING`): **PASS**.
  12. No implied Project Owner approval: **PASS**.
  13. No implied Layer 2 authorization: **PASS**.
  14. No implied Layer 3 Evidence Acceptance: **PASS**.
  15. No implied Stage 3 authorization: **PASS**.
- **Deviations From Requested Structure:** Zero structural deviations across Sections 1–17. Only delivery medium note: output is provided inline in chat rather than written to a workspace `.md` file because no filesystem destination path was explicitly authorized.
- **Explicit Confirmations:**
  - Confirmed: **No** JSON Schema file or validator code was implemented or executed.
  - Confirmed: **No** Class III filesystem operation occurred (`0` tool calls, `0` workspace/repository files accessed or modified).
  - Confirmed: **No** Plan 012 Revision 6 document, Revision 1 draft, inventory artifact, or authorization state was changed.

### Final Status

`DRAFT — FOR PROJECT OWNER REVIEW`

`B5-D01–B5-D05 — PENDING`

`BLOCKER 5 — BLOCKED`

`LAYER 3 — NOT GRANTED`

`LAYER 2 — NOT GRANTED`

`STAGE 3 — NOT AUTHORIZED`