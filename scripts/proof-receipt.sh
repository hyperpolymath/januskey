#!/usr/bin/env bash
# SPDX-License-Identifier: MPL-2.0
# SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
#
# proof-receipt.sh: the proof receipt of this repository,
# verification/receipts/januskey_praxis.deed (PROOF-POLICY §8.5.1, profile
# proof-receipt), written and checked by the estate's shared generator
# (standards scripts/proof-receipt.sh).  This file holds only what is
# januskey's own: the claim list, the run scopes, and the hooks that name
# each leg's invocation and input set.  The run ledger is the data file
# verification/receipts/runs.ledger.  The generator, the reader, the
# reference digest and the §8.5.3 git checker are fetched below at one
# standards commit, each checked against its sha256.
#
#   --write   write the receipt from the ledgers and git
#   --check   regenerate it and refuse any difference, run the §8.5.3 git
#             checks, check that the ledger only grew against main, and run
#             the pinned reader with its negative control
#   --run-row PROVER --run URL --commit SHA --checker TEXT --reported TEXT
#             --axioms none [--image NAME@sha256:<64 hex>]
#             print the ledger row of a run that just passed.  --axioms is
#             what the run's own report listed ("none" when it listed
#             none).  Without --image the row cannot count toward PWG-1
#   --record ROWS
#             check those rows against the tree, write the receipt they
#             give, and append them to the ledger file
#
# What is typed and what is derived.  The claim list is typed here.  Each
# ledger row is printed by --run-row from the CI log of its run, and
# --record appends it.  A receipt that is no longer current is derived as
# such: stale once its leg's inputs change, superseded once a newer run of
# the leg is recorded.  Every digest is a git fact: a current row's digest
# is rechecked against the tree by the generator, and a superseded row's
# digest is the reference digest of its leg's input set at that row's
# commit (scripts/proof-inputs-sha256.sh COMMIT PATHS...).  The grade is
# never typed: the generator derives it and the pinned reader derives it
# again, refusing a receipt that overstates it.
#
# Needs: git, sha256sum, curl, bun.
# The receipt_* hooks below are called by the sourced generator, not here.
# shellcheck disable=SC2317
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
export LC_ALL=C.UTF-8

# ── The pinned standard ───────────────────────────────────────────────────────
RECEIPT_STANDARDS_COMMIT=b598ae88adb3abc9d67a9c1e1e023b03ff76c256
RECEIPT_STD=_build/standards
standards_raw="https://raw.githubusercontent.com/metadatastician/standards/$RECEIPT_STANDARDS_COMMIT"
pinned_files=(
  "scripts/proof-receipt.sh:f56edf5eb5c78f510f65877a7f24c1fe099b4f60873d2804427fef6a52fd6f65"
  "1-formats/deed/tools/deed_lint.js:bd276e4046066926bdfb65f474271e2ddba57467cc237e9e7ec56c894577b04d"
  "scripts/proof-inputs-sha256.sh:dfc6dde01a3a79df638eebe4cad0eae584d8f17280077e149174c0667e9508f4"
  "scripts/check-proof-receipt.sh:f2375747238464535d1b4a61f658f07cb2f8504c69bfb1812311c79429a4e23e"
)
fetch_standard() {
  local pair rel sha f
  for pair in "${pinned_files[@]}"; do
    rel="${pair%%:*}"; sha="${pair#*:}"; f="$RECEIPT_STD/$rel"
    if [ ! -f "$f" ] || ! printf '%s  %s\n' "$sha" "$f" | sha256sum -c --quiet - 2>/dev/null; then
      mkdir -p "$(dirname "$f")"
      curl --proto '=https' --tlsv1.2 -sSfL -o "$f" "$standards_raw/$rel"
    fi
    printf '%s  %s\n' "$sha" "$f" | sha256sum -c --quiet - \
      || { printf 'ERROR: %s does not match its pinned sha256\n' "$f" >&2; exit 1; }
  done
}
fetch_standard

RECEIPT_OUT=verification/receipts/januskey_praxis.deed
RECEIPT_REPOSITORY=hyperpolymath/januskey
RECEIPT_DEFAULT_BRANCH=main
RECEIPT_CANONICAL_NAME=januskey-proof-receipt
RECEIPT_SCRIPT=scripts/proof-receipt.sh
# The run ledger is a data file, append-only (see its header).
RECEIPT_LEDGER=verification/receipts/runs.ledger
sibling_repo=hyperpolymath/resource-algebra
sibling_dir=_build/dependencies/resource-algebra
# The Agda gate's flags, as scripts/check-agda.sh passes them.
agda_flags='agda --safe --without-K --cubical-compatible --no-libraries --ignore-interfaces --double-check -i verification/proofs/agda -i _build/dependencies/resource-algebra/src'

# ── The claim list ────────────────────────────────────────────────────────────
# The theory theorems of PROOF-NEEDS.adoc (PROOF-POLICY §1): id | §5 token of
# the Agda proof | kind | Rocq route | Rocq §2.2 state | Lean route | Lean
# state | reasons.  Each has both recheck legs, re-proved by hand and
# reconciled statement by statement (docs/theory/PROOF-GRADES.adoc).  G-3
# names the FFI bridge, so it is engineering under §1 and has no claim here.
receipt_claims() {
  local id
  for id in G-1 T-1 T-2 T-3 E-1m; do
    printf '%s|proven|theorem|re-proved|RECONCILED|re-proved|RECONCILED||\n' "$id"
  done
}

# ── Run scopes ────────────────────────────────────────────────────────────────
# A superseded run that did not check every claim with its leg is listed
# under the claims it checked only.  The three Agda runs before
# hyperpolymath/januskey#171 predate SingleActiveLog.agda, where T-2 and T-3
# are now stated and proved: they checked the earlier statements in
# TransactionAtomicity.agda, not these claims.  The first of them also
# predates Epistemic.agda (E-1m).  The first Rocq and Lean runs re-proved
# T-1 alone (Rollback.v, Rollback.lean).
receipt_run_scope() {
  local u=https://github.com/hyperpolymath/januskey/actions/runs
  cat <<ROWS
agda|$u/42076969251|G-1 T-1 E-1m
agda|$u/41687715055|G-1 T-1 E-1m
agda|$u/40867211509|G-1 T-1
rocq|$u/43213340167|T-1
rocq|$u/42646851111|T-1
lean|$u/43213340167|T-1
lean|$u/42646851111|T-1
ROWS
}

receipt_echoes() { :; }
receipt_header() {
  cat <<'EOF'
;; SPDX-License-Identifier: CC-BY-SA-4.0
;; SPDX-FileCopyrightText: 2026 Jonathan D.A. Jewell
;; The proof receipt of januskey (PROOF-POLICY §8.5.1).
;; GENERATED by scripts/proof-receipt.sh with the shared standards generator:
;; regenerate with --write, check with --check.  Each (receipt …) is a row of
;; the run ledger verification/receipts/runs.ledger, copied from the CI log of
;; the run; every digest is computed from git objects.  The grade is derived,
;; and the pinned reader refuses a :pwg its legs do not support.  Human
;; record: PROOF-NEEDS.adoc.
EOF
}
# The prover's four universe-level primitives, each bound by its BUILTIN
# pragma; check-agda.sh checks them by name and binding on every run.
receipt_trusted_base() {
  cat <<'EOF'
Agda.Primitive|Level|BUILTIN LEVEL
Agda.Primitive|lzero|BUILTIN LEVELZERO
Agda.Primitive|lsuc|BUILTIN LEVELSUC
Agda.Primitive|_⊔_|BUILTIN LEVELMAX
EOF
}
receipt_invocation() {
  case "$1" in
    agda) printf '%s\n' "$agda_flags verification/proofs/agda/{Reversibility,TransactionAtomicity,Epistemic,SingleActiveLog}.agda (scripts/check-agda.sh)" ;;
    rocq) printf '%s\n' 'coqc -q -Q . JanusKey <leg>.v for each of Epistemic, Reversibility, Rollback, SingleActiveLog (copies of verification/proofs/rocq/*.v; scripts/check-recheck.sh)' ;;
    lean) printf '%s\n' 'lake build in a copy of verification/proofs/lean (lakefile.toml, lean-toolchain and Epistemic, Reversibility, Rollback, SingleActiveLog; scripts/check-recheck.sh)' ;;
    *) receipt_die "unknown prover: $1" ;;
  esac
}
# §8.5.1 input sets, from the tree.
#  agda: the modules of verification/proofs/agda (all four are graded roots;
#        check-agda.sh resolves the rest of the cone to the sibling or the
#        prover); scripts/fetch-siblings.sh, which holds the sibling's pin,
#        so a repin changes this digest; and scripts/check-agda.sh, the
#        gate that holds the flags, the cone and postulate scans and the
#        expected rejections, so a change to the gate re-earns the receipt.
#        No libraries file is read.
#  rocq: the .v files directly in verification/proofs/rocq (check-recheck.sh
#        copies that level only, so the pattern is a glob that stops at "/"),
#        and scripts/check-recheck.sh, the checker both recheck legs run
#        through.
#  lean: the .lean files of verification/proofs/lean, its Lake package
#        files (lakefile.toml, lean-toolchain), which the build reads, and
#        scripts/check-recheck.sh.
receipt_inputs() {
  case "$1" in
    agda) git ls-files -- 'verification/proofs/agda/*.agda'; printf '%s\n' scripts/fetch-siblings.sh scripts/check-agda.sh ;;
    rocq) git ls-files -- ':(glob)verification/proofs/rocq/*.v'; printf '%s\n' scripts/check-recheck.sh ;;
    lean) git ls-files -- ':(glob)verification/proofs/lean/*.lean' verification/proofs/lean/lakefile.toml verification/proofs/lean/lean-toolchain; printf '%s\n' scripts/check-recheck.sh ;;
    *) receipt_die "unknown prover: $1" ;;
  esac
}
# The sibling's modules in the Agda cone, at the pin scripts/fetch-siblings.sh
# holds at home commit C (check-agda.sh prints the cone: 7 first-party
# modules, the four roots and these three).
receipt_imports() {
  local pin p
  [ "$1" = agda ] || return 0
  # shellcheck disable=SC2016 # a literal ${…} in the pattern
  pin="$(git show "$2:scripts/fetch-siblings.sh" \
    | sed -n 's/^RESOURCE_ALGEBRA_COMMIT="\${RESOURCE_ALGEBRA_COMMIT:-\([0-9a-f]\{40\}\)}".*/\1/p')"
  [ -n "$pin" ] || receipt_die "no sibling pin in scripts/fetch-siblings.sh at $2"
  for p in src/ResourceAlgebra/Core.agda src/ResourceAlgebra/Instances/Loss.agda src/ResourceAlgebra/Prelude.agda; do
    printf '%s|%s|%s|%s\n' "$sibling_repo" "$pin" "$sibling_dir" "$p"
  done
}
# The claim ids PROOF-NEEDS.adoc grades: the ids its PWG census names.
receipt_status_ids() {
  sed -n '/^\*PWG census, theory theorems/,/ungraded/p' PROOF-NEEDS.adoc \
    | grep -oE '\([A-Z]-[0-9]+[a-z]*(, [A-Z]-[0-9]+[a-z]*)*\)' | tr -d '()' | tr ',' '\n' | tr -d ' ' || true
}
# The claims whose Rocq and Lean legs docs/theory/PROOF-GRADES.adoc records as
# RECONCILED: its one leg record serves every graded claim, so each graded
# claim is listed when a leg row of that record says RECONCILED, which is the
# test the generator applies to the claim list.
receipt_recorded_legs() {
  local rec
  rec="$(awk '/^==== Leg records \(PROOF-POLICY §8.5\)/{f=1} f&&/^\|===$/{n++; if(n==2) exit} f' docs/theory/PROOF-GRADES.adoc)"
  if awk '/^\| Rocq$/{l="rocq"} /^\| Lean$/{l="lean"} l && /^\| `RECONCILED`$/{ok[l]=1} END{exit !(ok["rocq"] || ok["lean"])}' <<<"$rec"; then
    receipt_status_ids
  fi
}

. "$RECEIPT_STD/scripts/proof-receipt.sh"
# With no argument, check: the shared generator would write, and a bare
# run should never replace the receipt.
if [ "$#" -eq 0 ]; then set -- --check; fi
receipt_main "$@"
