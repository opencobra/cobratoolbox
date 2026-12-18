<!--
Sync Impact Report
Version change: 1.13.0 -> 1.13.1
Modified principles: none. The constitution's text is unchanged except for this report
and the version line.
Runtime guidance corrected:
- ✅ CLAUDE.md and AGENTS.md stated the Spec Kit bypass as the phrase
  "DIRECT IMPLEMENTATION OVERRIDE: bypass Spec Kit for this change.", which Principle VI
  does not define; Principle VI's phrase is `SPECKIT OVERRIDE`. Both now state
  `SPECKIT OVERRIDE` and cite Principle VI. The drift had already caused an agent to
  refuse the correct phrase (2026-12-18); maintainer request: "CLAUDE.md should be
  brought in line through /speckit-constitution".
Templates requiring updates: none (plan-, spec-, tasks-template.md do not state the phrase).
Rationale for PATCH bump: no rule changes; the delegator files are corrected to match it.
Deferred items: none.
-->

<!--
Sync Impact Report
Version change: 1.12.0 -> 1.13.0
Modified sections: "Integration Branch `develop`" gains the rule "MATLAB follows the
working tree" (maintainer, 2026-12-18: "Matlab should always open with paths relative to
the current worktree").
Added sections: none (new paragraph in an existing section). Removed sections: none.
Templates requiring updates:
- ✅ .specify/templates/plan-template.md - MATLAB coding standards item of the
  Constitution Check now names the check of the session's toolbox root.
- ✅ .specify/templates/spec-template.md, tasks-template.md - no change.
- ⚠ ~/Documents/MATLAB/startup.m (maintainer's own file, outside the repository): it
  changes to the fixed main checkout and runs initCobraToolbox there, and removes paths
  under that fixed folder; it must take the toolbox root from the working tree MATLAB
  is started in. Proposed to the maintainer, not changed here.
- ⚠ initCobraToolbox.m: the CBT_INITIALIZED guard skips re-initialisation without
  comparing the initialised root (CBTDIR) with the calling one, so a session cannot
  switch working trees; a source fix needs its own Spec Kit feature. Until then the
  rule below requires a new session.
Runtime guidance:
- ✅ CLAUDE.md and AGENTS.md - remain thin pointers (Principle X); no change.
Rationale for MINOR bump: a new compliance requirement for every MATLAB session used
for feature work.
Deferred items: none.
-->

<!--
Sync Impact Report
Version change: 1.11.0 -> 1.12.0
Modified principles: none.
Added sections: "Integration Branch `develop`" under Development Workflow And Quality
Gates, imported from the variational kinetics repository's constitution (its section
on `devel` as integration and lead branch), at the maintainer's request of 2026-12-18
("Import the policy from the variational kinetics repo about committing and merging
into devel at the end of each feature"). Adapted: the integration branch is `develop`;
it is published to `origin` (rmtfleming/cobratoolbox) only; `upstream`
(opencobra/cobratoolbox) receives work by pull request, as this constitution already
required, never by direct push; a transition clause covers features open on
2026-12-18. The varkin examples (features 046, 057, 060, 061; the 1.69 GB cleanup) are
summarised as the reasons for each rule rather than copied as COBRA history.
Removed sections: none.
Templates requiring updates:
- ✅ .specify/templates/plan-template.md, spec-template.md, tasks-template.md - no
  change: the rule governs version control at gates and closeout, not plan content.
- ⚠ .specify/extensions.yml hook before_specify (speckit.git.feature) creates the
  feature branch from the current HEAD and takes no base; until it does, the agent
  MUST check out the updated `develop` (or create the worktree from it) before
  /speckit-specify. Follow-up, not changed here.
- ✅ .claude/skills/speckit-human-loop/SKILL.md - no change: it defers to the
  constitution at its gates (as the varkin skill does for the same rule).
Runtime guidance:
- ✅ CLAUDE.md and AGENTS.md - remain thin pointers (Principle X); no change.
Rationale for MINOR bump: a new governance section with new compliance requirements
(commit at every gate, integrate and publish at closeout, entry checks).
Deferred items: none.
-->

<!--
Sync Impact Report
Version change: 1.10.0 (upstream) + 1.9.0 (rmtfleming fork) -> 1.11.0
Merge of two lines of amendments that both started from 1.7.1 and reused the numbers
1.8.0 and 1.9.0 for different amendments:
- upstream (opencobra): 1.8.0 III-Defects quarantine, 1.8.1 quarantine reach, 1.9.0
  Principle XI, 1.10.0 Principle XI as a strong preference;
- fork: 1.8.0 VIII-Runtime (alternative runtimes and compatibility debt), 1.9.0
  VIII-Runtime scope boundary and cross-repository work.
Modified principles: none reworded. The text of every amendment of both lines is kept
as its own line wrote it; the two lines touched different sub-clauses (III and XI
against VIII and IX), so no rule of one contradicts a rule of the other.
Added sections: none. Removed sections: none.
The reports of both lines follow, upstream first; the two fork reports are marked.
Templates requiring updates:
- ✅ .specify/templates/plan-template.md - carries the Constitution Check items of both
  lines ("Alternative-runtime debt", "Dependency minimisation"); merged without conflict.
- ✅ .specify/templates/spec-template.md, tasks-template.md - no change.
Runtime guidance updated:
- ✅ CLAUDE.md and AGENTS.md - remain thin pointers (Principle X); no change.
Rationale for MINOR bump: relative to upstream 1.10.0 this document adds VIII-Runtime
(new compliance requirements); a number above both lines keeps one number from naming
two different documents again.
Deferred items: none.
-->

<!--
Sync Impact Report
Version change: 1.9.0 -> 1.10.0
Modified principles:
- XI. Minimal Dependence On Third-Party Toolboxes And Proprietary Applications (same title).
  Maintainer (2026-11-20): base MATLAB plus free components is "encouraged as much as possible";
  proprietary software is used when there is no other way, but a local version reimplemented
  from it is preferred to depending on it. The goal becomes a strongly preferred default
  (SHOULD) instead of an absolute MUST; a MUST order of preference is added (base MATLAB, a free
  component already shipped or required, an own clean reimplementation - from public
  documentation and observed behaviour, never copied or decompiled, within licence terms - and
  only then a proprietary toolbox or application); an option-4 dependency MUST be justified in
  the plan and declared so tests skip, not fail. Test rules and the commercial-solver rule are
  unchanged.
Added sections: none. Removed sections: none.
Templates requiring updates:
- ✅ .specify/templates/plan-template.md — the "Dependency minimisation" item asks for the option
  chosen in the order of preference and why each earlier option is not feasible.
- ✅ .specify/templates/spec-template.md, tasks-template.md — reviewed; no change.
Runtime guidance updated:
- ✅ CLAUDE.md and AGENTS.md — remain thin pointers; no change.
Rationale for MINOR bump: the principle is materially redefined (an absolute requirement
becomes a preference with a mandatory order and a justification duty); plans approved under
1.9.0 remain compliant, so no MAJOR bump.
Deferred items: none.
-->

<!--
Sync Impact Report
Version change: 1.8.1 -> 1.9.0
Modified principles: none redefined.
Added sections:
- XI. Minimal Dependence On Third-Party Toolboxes And Proprietary Applications. Maintainer goal
  (2026-11-20, feature 20261113-142115-test-backfill-tiers, after the pull request's CI skipped
  testLrsRun for the missing program redund): the toolbox and its tests run on base MATLAB plus
  free, open-source components COBRA ships or every supported OS provides; no new avoidable
  dependency; existing ones removed when touched; commercial solvers stay optional (IV); a test
  is not skipped for a dependency the code could avoid, every declared requirement is justified
  in the test header, and no requirement the platform already satisfies is declared.
Removed sections: none.
Templates requiring updates:
- ✅ .specify/templates/plan-template.md — Constitution Check gains a "Dependency minimisation"
  item pointing to Principle XI (no rule text duplicated, Principle X).
- ✅ .specify/templates/spec-template.md, tasks-template.md — reviewed; no dependency rules
  restated, no change.
Runtime guidance updated:
- ✅ CLAUDE.md and AGENTS.md — remain thin pointers; no change.
Rationale for MINOR bump: a new principle with new MUST obligations; no existing principle is
removed or redefined, so approved plans stay valid.
Deferred items: none. Follow-up (not part of the amendment): lrsRun's use of redund and the
c13 tests' Perl requirement on Windows are the first known cases to bring into compliance.
-->

<!--
Sync Impact Report
Version change: 1.8.0 -> 1.8.1
Modified principles:
- III-Defects, quarantine (clarification, no new obligation class): "every function that calls
  f, directly or indirectly" is stated precisely as "every function that reaches f's defective
  behaviour": through any chain of calls, including chains through already-tested functions;
  when the defect is confined to a recognisable input or call form, only calls using that form
  reach it. Maintainer decisions 2026-11-15 (feature 20261113-142115-test-backfill-tiers, on
  the getCobraSolverParams two-input defect): blocking follows reach of the defect, through any
  path, and the resulting 308 blocked functions are accepted.
Modified sections: III-Defects. Added sections: none. Removed sections: none.
Templates requiring updates:
- ✅ .specify/templates/*.md — reviewed; none restate defect handling (Principle X).
Runtime guidance updated:
- ✅ CLAUDE.md and AGENTS.md — remain thin pointers; no change.
Rationale for PATCH bump: clarifies how an existing rule is applied (which callers count as
calling f); no principle added, removed or redefined.
Deferred items: none.
-->

<!--
Sync Impact Report
Version change: 1.7.1 -> 1.8.0
Modified principles:
- III-Defects (expanded, no new principle): adds QUARANTINE, an option a test back-fill
  feature (III-Characterization) MAY adopt in its spec. When a defect is found in f, f's
  test file records the defect, exempts every line and asserts nothing about f; every
  function that calls f, directly or indirectly, gets no test in that feature and is
  listed in the feature's quarantine ledger; both are tested normally once the defect is
  fixed. Elsewhere the input-level rule is unchanged. Maintainer decision 2026-11-13.
- III-Coverage (reference only): the exemption sentence now points to III-Defects for
  defect exemptions (skipped defective input, or every line of a quarantined function).
Modified sections: III-Defects, III-Coverage. Added sections: none. Removed sections: none.
Templates requiring updates:
- ✅ .specify/templates/*.md — reviewed; spec-template.md's Characterization Mode block
  only references Principle III; no template restates defect handling (Principle X).
Runtime guidance updated:
- ✅ CLAUDE.md and AGENTS.md — remain thin pointers (Principle X); no change.
Rationale for MINOR bump: a materially expanded option within an existing sub-clause (a
new way a feature may handle defects, with its own obligations: test header, quarantine
ledger, follow-up testing); no principle removed or redefined, and the existing
input-level rule still applies by default.
Deferred items: none. How "calls f, directly or indirectly" is determined (the call graph)
is defined by the feature that adopts quarantine.
-->

<!--
Sync Impact Report
Version change: 1.8.0 -> 1.9.0 (numbering of the rmtfleming fork before the merge recorded in the 1.11.0 report; not the upstream 1.9.0 below)
Modified principles:
- VIII-Runtime (two bullets added): "Runtime scope boundary" - an alternative runtime
  such as RunMat implements only existing MATLAB built-in functions and MATLAB
  language/runtime semantics; a function that is not a MATLAB built-in (for example
  optsolver_solve, the COBRA bridge to the optSolver library) MUST NOT be requested
  as a runtime builtin and lives in this repository (solver bridges under
  src/base/solvers/, others per Principle IX). Missing or wrong built-ins are
  specified in matlab-interface-spec and implemented in the runtime's repository;
  optSolver changes are new features of the optSolver repository.
  "Cross-repository work" - with the user's authorisation, an agent here may spawn
  subagents to write those specifications and implementations in the other
  repositories; each subagent MUST follow the target repository's own constitution.
Added sections: none (bullets within VIII-Runtime). Removed sections: none.
Templates requiring updates:
- ✅ .specify/templates/plan-template.md - the "Alternative-runtime debt" item now
  also asks for the scope-boundary check (cites VIII-Runtime, does not restate it).
- ✅ .specify/templates/spec-template.md, tasks-template.md - reviewed; no change.
Runtime guidance updated:
- ✅ CLAUDE.md and AGENTS.md - remain thin pointers (Principle X); no change.
Origin: feature specs/20261115-173718-runmat-testall-optsolver (user decision
2026-11-15: optsolver_solve is not a MATLAB built-in and belongs in src/base/solvers).
Rationale for MINOR bump: materially expanded compliance requirement; no principle
removed or redefined.
Deferred items: none.
-->

<!--
Sync Impact Report
Version change: 1.7.1 -> 1.8.0 (numbering of the rmtfleming fork; not the upstream 1.8.0 above)
Modified principles:
- VIII. Polyglot Interoperability And Cross-Language Fidelity (added sub-clause
  VIII-Runtime: Alternative MATLAB-Language Runtimes And Compatibility Debt. MATLAB
  stays the reference runtime. A runtime workaround is allowed only behind a
  default-off opt-in, carries the marker % RUNTIME-DEBT(<runtime>:<defectId>), has one
  entry in test/runtimeCompatibility/<runtime>/debtRegister.md with a reproducer of at
  most 10 lines, and is covered by a re-check command that reports still-needed or
  removable entries and fails on a marker/register mismatch. A compile-time
  workaround that MATLAB evaluates identically is exempt from the opt-in but is still
  registered. No shadowing functions;
  external/, deprecated/ and submodules untouched; VII-A..VII-C still apply.)
- IX. Repository File Organization And Artifact Placement (role map: test/ now names
  test/runtimeCompatibility/<runtime>/ for the register, reproducers and re-check.)
Modified sections: VIII, IX. Added sections: VIII-Runtime. Removed sections: none.
Templates requiring updates:
- ✅ .specify/templates/plan-template.md — Constitution Check gains an
  "Alternative-runtime debt" item that references VIII-Runtime (not restated).
- ✅ .specify/templates/spec-template.md, tasks-template.md — reviewed; no change.
Runtime guidance updated:
- ✅ CLAUDE.md and AGENTS.md — remain thin pointers (Principle X); no change.
- ✅ documentation/source/guides/specDrivenDevelopment.rst — explanatory pointer only;
  does not enumerate sub-clauses; no change.
Origin: feature specs/20261104-001324-runmat-init-mode (FR-011), which supersedes
FR-008 of 20261102-153951-runmat-compat for initCobraToolbox.m and test/testAll.m.
Rationale for MINOR bump: new sub-clause with binding record format and placement;
no principle removed or redefined. MATLAB-equivalent rewrites (as in feature
20261102-153951-runmat-compat) are not debt and remain unaffected.
Deferred items: none. The first register (RunMat) is created by the originating
feature.
-->

<!--
Sync Impact Report
Version change: 1.7.0 -> 1.7.1
Modified principles:
- III-Defects (simplified, no new principle): the enforced staleness check is removed.
  The registry test/known-defects.md stays GENERATED from the test headers (never
  hand-edited) but is a reference snapshot that is NOT checked in CI. Whoever relies on
  an entry, edits a listed function, or works to resolve a defect re-checks the entry
  against the current source, updates the test header (and writes the test for any
  formerly skipped input once fixed) and regenerates the registry.
Modified sections: III-Defects. Added sections: none. Removed sections: none.
Templates requiring updates:
- ✅ .specify/templates/*.md — reviewed; no template restates defect handling.
Runtime guidance updated:
- ✅ CLAUDE.md and AGENTS.md — remain thin pointers (Principle X); no change.
Rationale for PATCH bump: relaxes and clarifies an obligation within an existing
sub-clause (a complete staleness check would need a far more complicated system; the
registry is a navigational aid and review at resolution time is sufficient); no
principle removed or redefined.
Deferred items: none.
-->

<!--
Sync Impact Report
Version change: 1.6.1 -> 1.7.0
Modified principles:
- III. Testing, Reproducibility, And Continuous Integration (added sub-clause
  III-Defects: Known-Defects Record — a test never changes a source function and
  never asserts defective behaviour; each defect is recorded in the test header in
  one standard format; a single registry at test/known-defects.md is GENERATED from
  the headers, never hand-edited, and a check fails when it is stale.)
Modified sections: III-Defects. Added sections: III-Defects. Removed sections: none.
Templates requiring updates:
- ✅ .specify/templates/*.md — reviewed; none restate defect handling, and per
  Principle X none may, so no template change is required.
Runtime guidance updated:
- ✅ CLAUDE.md and AGENTS.md — remain thin pointers (Principle X); no change.
Rationale for MINOR bump: a new, materially-expanded compliance requirement within an
existing principle (a binding record format and a generated registry); no principle
removed or redefined. The generator, the header grammar and the back-fill of existing
defects are a separate, spec-driven feature.
Deferred items: the exact entry grammar, the generator script and the staleness check
are defined by that feature, not here.
-->

<!--
Sync Impact Report
Version change: 1.6.0 -> 1.6.1
Modified principles:
- III-Coverage (clarification only, no new principle): every test file MUST open
  with a prepareTest(...) call after the `cd(fileDir)` boilerplate; a Tier 1 test
  calls prepareTest() with no arguments. Tier 1 wording "never skipped" changed to
  "declares no requirements, so it is never skipped for missing requirements".
Modified sections: III-Coverage. Added sections: none. Removed sections: none.
Templates requiring updates:
- ✅ .specify/templates/*.md — reviewed; none restate test openings, and per
  Principle X none may, so no template change is required.
Runtime guidance updated:
- ✅ CLAUDE.md and AGENTS.md — remain thin pointers (Principle X); no change.
Rationale for PATCH bump: clarifies how an existing rule (Principle III already
requires declaring requirements with prepareTest) applies to requirement-free tests;
no new obligation class, no principle removed or redefined.
Deferred items: none.
-->

<!--
Sync Impact Report
Version change: 1.5.0 -> 1.6.0
Modified principles:
- III. Testing, Reproducibility, And Continuous Integration (added sub-clause
  III-Coverage: Line-Coverage Goal, Test Tiers, Memory Efficiency, And Readability
  — 100% line-coverage goal with documented exemptions; five tiers (no-model,
  model-manipulation, optimisation, getDistributedModel loading, first-run
  reference values); one-file-per-function reaffirmed; memory-efficiency and
  human-readability rules.)
Modified sections: none. Added sections: III-Coverage. Removed sections: none.
Templates requiring updates:
- ✅ .specify/templates/*.md — reviewed; none restate test tiers or coverage
  goals, and per Principle X none may, so no template change is required.
Runtime guidance updated:
- ✅ CLAUDE.md and AGENTS.md — remain thin pointers (Principle X); no change.
Rationale for MINOR bump: materially expanded compliance requirements within an
existing principle; no principle removed or redefined, no approved plan invalidated.
Deferred items: none. Pilot batch (5 Tier-1 functions) is a separate feature.
-->

<!--
Sync Impact Report
Version change: 1.4.0 -> 1.5.0
Modified principles:
- III. Testing, Reproducibility, And Continuous Integration (added sub-clause
  III-Naming: One Test File Per Function — every test file MUST be named
  `test<FunctionName>.m`; exactly one test file per source function; new
  characterization work extends that existing file rather than creating a
  second, differently-named file such as `testCharacterize<Name>.m`.)
Modified sections: none. Added sections: none. Removed sections: none.
Retroactive application (test-suite reorganization, not a constitution section):
this amendment's own feature (018-test-naming-convention) merged the three
pre-existing `testCharacterize<Name>.m` files that collided with an already-named
conventional test of the same function into that conventional file
(`testSolveCobraLP.m`, `testOptimizeCbModel.m`,
`testEntropicFluxBalanceAnalysis.m` — no assertion lost, verified by matching
pre/post `assert(` counts) and renamed the one collision-free file
(`testCharacterizeBuildOptProblemFromModel.m` -> `testBuildOptProblemFromModel.m`).
No `src` file was changed.
Templates requiring updates:
- ✅ .specify/templates/spec-template.md, checklist-template.md, plan-template.md,
  tasks-template.md — reviewed; none hardcode a test-naming pattern, so no
  template change is required (the III-Characterization precedent required none
  for the same reason).
Runtime guidance updated:
- ✅ CLAUDE.md and AGENTS.md — reviewed; both remain a thin pointer to this file
  (Principle X), so no restatement or change is required.
Rationale for MINOR bump: a new, materially-expanded compliance requirement
(binding test-file naming convention) within an existing principle; no principle
removed or redefined, and no existing approved plan is invalidated (feature
017-buildgurobifrommodel-tests' `testBuildGurobiProblemFromModel.m` already
complies).
Companion feature: specs/018-test-naming-convention/ (research.md R5 = clause
placement rationale; data-model.md = the four file-level merge/rename
specifications this amendment's retroactive application executed).
-->
<!--
Sync Impact Report
Version change: 1.3.0 -> 1.4.0
Modified principles:
- VI. Strict Spec-Driven Development Gate — the implementation phase now recognizes TWO
  sanctioned, equivalent implementation paths: the core Spec Kit implementer
  (`/speckit-implement`) and the agent-assign pipeline (`speckit.agent-assign`), which
  runs its three commands in series — `/speckit-agent-assign-assign` (scan agents, write
  agent-assignments.yml) -> `/speckit-agent-assign-validate` (read-only completeness and
  existence check) -> `/speckit-agent-assign-execute` (spawn the assigned agent per task).
  Both paths carry identical gate prerequisites (approved spec.md/plan.md/tasks.md). The
  pipeline's steps MUST run in order and `execute` MUST NOT begin while `validate` reports
  unassigned tasks or missing agents. Selecting the pipeline grants no relief from the
  gate, and every subagent `execute` spawns is itself bound by this constitution and
  confined to its assigned task and the feature scope (Principles V, IX).
Modified sections:
- Implementation Receipt Ledger — one implementation receipt is mandatory for the run
  regardless of which path is used; when the run delegates to per-task subagents (the
  pipeline's execute step), a single receipt covers the whole run (its Diff summary
  aggregates every file changed across subagents; its Final response is the orchestrating
  command's final response).
Added sections: none. Removed sections: none.
Templates requiring updates:
- ✅ .specify/templates/plan-template.md, tasks-template.md, spec-template.md — reviewed;
  none hardcode the implementation command, so Constitution Check bullets remain valid
  with no change required.
Runtime guidance updated:
- ✅ CLAUDE.md and AGENTS.md — the Principle VI gate summary now names both sanctioned
  implementation paths (thin-pointer accuracy fix; no principle restated, Principle X).
Rationale for MINOR bump: a new sanctioned implementation path (the assign -> validate ->
execute pipeline) plus its guardrails is a materially expanded compliance allowance within
an existing principle; no principle was removed or redefined and no existing approved plan
is invalidated (plans targeting `/speckit-implement` remain valid).
Supersedes an uncommitted draft of this same 1.4.0 amendment that had named only the
`execute` step; this report reflects the full three-step pipeline that was requested.
Enabled by: the agent-assign spec-kit extension (v1.1.0) installed under
.specify/extensions/agent-assign/, providing speckit.agent-assign.assign / .validate /
.execute.
-->
<!--
Sync Impact Report
Version change: 1.2.0 -> 1.3.0
Modified principles:
- III. Testing, Reproducibility, And Continuous Integration (added sub-clause
  III-Characterization: Legacy Back-Fill Mode — sanctions the retro-spec pattern of
  bringing an untested legacy function under test by documenting its EXISTING
  contract and writing a characterization test, without changing the function under
  test. This is the single canonical description of the pattern used by hand in
  features 004 and 006.)
Added sections: none (one sub-clause within an existing principle).
Removed sections: none.
Templates requiring updates:
- ✅ .specify/templates/spec-template.md — now carries an in-template Characterization
  Mode guidance block plus an optional "Existing Contract" section that REFERENCE this
  clause (added by feature 008-sdd-workflow-grafts; single-sourced, not restated).
- ✅ .specify/templates/checklist-template.md — standing "Completion Integrity" item
  added by feature 008 (independent of this clause; no conflict).
- ✅ .specify/templates/plan-template.md, tasks-template.md — reviewed; Constitution
  Check bullets remain applicable; no change required by this clause.
Rationale for MINOR bump: a new materially-expanded compliance requirement (a
sanctioned characterization mode) within an existing principle; no principle removed
or redefined.
Companion feature: specs/008-sdd-workflow-grafts/ (data-model.md E2 = wording sketch;
research.md R2 = placement rationale).
-->
<!--
Sync Impact Report
Version change: 1.1.0 -> 1.2.0
Modified principles:
- X. Documentation Single-Sourcing And No Instruction Leakage (reframed around the
  repository as the single/primary source of truth and the website as a generated
  artefact: the openCOBRA documentation site is built from documentation/source/ via
  Sphinx `make html` and published to the gh-pages branch. Canonical guide content is
  now cited at its repo path — documentation/source/guides/*.rst and
  documentation/source/contributing.rst — not at a live URL. Added the requirement
  that the spec-driven development process itself (constitution + workflow) is
  documented in the repo AND published to the website, generated from the repo, so
  human readers can learn how the repo is developed and how to instruct an LLM.)
Modified sections:
- Scientific Computing Constraints (guide references repointed to repo paths; the
  website is described as generated output; the unified model-field spec
  (documentation/source/guides/COBRAModelFields.rst) and the issue guide
  (documentation/source/guides/issueGuide.rst) added).
Rationale for MINOR bump: materially expanded compliance requirement in Principle X
(publish-the-process mandate; repo-as-source-of-truth) and repointed references; no
principle removed or redefined.
Companion artefact: documentation/source/guides/specDrivenDevelopment.rst — the
human-readable, website-published explanation of this process, included from
documentation/source/contributing.rst so it renders in the generated site.
-->
<!--
Sync Impact Report
Version change: 1.0.0 -> 1.1.0
Modified principles:
- III. Testing, Reproducibility, And Continuous Integration (added openCOBRA
  test-guide conventions: prepareTest requirement declaration, assert-with-
  tolerance, input/output arity coverage, solution-feasibility checks, printLevel
  output control — bound by reference to the canonical test guide).
- VII. MATLAB Coding Standards And Agent Skill Discovery (added VII-G: openCOBRA
  Contribution Conventions — agents follow the same style guide, documentation/
  header-keyword format, and naming conventions as human contributors).
- IX. Repository File Organization And Artifact Placement (added the "new code goes
  in a new subfolder under the correct src/<domain>" rule and the PR-to-develop
  target from the contribution workflow).
Added principles:
- X. Documentation Single-Sourcing And No Instruction Leakage (each rule has one
  canonical home; project-authored agent-instruction files point to the constitution
  rather than restate it; agent/LLM instructions do not leak into general repository
  docs; per-agent Spec Kit command/skill mirrors are exempt generated machinery).
Modified sections:
- Scientific Computing Constraints (now cites the openCOBRA style, test, test-
  template, and documentation guides as the canonical contribution references).
- Development Workflow And Quality Gates (added Git commit-message conventions from
  the contribution guide).
Rationale for MINOR bump: one new principle plus materially expanded compliance
requirements in three principles; no principle removed or redefined.
Agent-agnostic note: this fork supports multiple Spec Kit agents (Claude via
`.claude/`, Codex and others via `.agents/`). All principles are agent-neutral;
`AGENTS.md` is the agent-neutral instruction file and `CLAUDE.md` is the Claude
surface — both are thin pointers to this constitution per Principle X.
Templates and runtime guidance:
- reviewed: .specify/templates/plan-template.md, spec-template.md, tasks-template.md
  (Constitution Check bullets remain applicable).
Follow-up TODOs:
- Consider a dedicated docs/agent-contribution-notes.md only if the by-reference
  binding below proves insufficient in review (avoid duplicating the online guide).
-->
<!--
Sync Impact Report
Version change: (VK constitution replaced) -> 1.0.0
Provenance: Spec Kit scaffolding imported from the variationalKinetics project.
The variational-kinetics-specific constitution (MOSEK exponential-cone numerics,
VarKinExp run layout) was NOT carried over. This is a fresh COBRA Toolbox
constitution authored for MATLAB-first, polyglot-bound constraint-based
reconstruction and analysis development.
Principles (initial ratification):
- I. Scientific And Numerical Correctness Of Constraint-Based Models
- II. Backward Compatibility And Public Interface Stability
- III. Testing, Reproducibility, And Continuous Integration
- IV. Solver Abstraction, Numerical Integrity, And Performance
- V. Spec-Driven Scope Control And Agent Discipline
- VI. Strict Spec-Driven Development Gate
- VII. MATLAB Coding Standards And Agent Skill Discovery
- VIII. Polyglot Interoperability And Cross-Language Fidelity
- IX. Repository File Organization And Artifact Placement
Supporting sections: Scientific Computing Constraints; Development Workflow And
Quality Gates; Implementation Receipt Ledger; Agent And Review Workflow;
Governance.
-->

# COBRA Toolbox Constitution

The COBRA Toolbox is a MATLAB library for COnstraint-Based Reconstruction and
Analysis of biochemical networks, maintained by the openCOBRA community. This
constitution governs how the toolbox — and this fork's evolution toward a
polyglot (MATLAB + Python + Julia) version with additional capabilities — is
developed under a spec-driven workflow. It is the single source of truth for how
to work in this repository and supersedes conflicting local habits.

It is agent-neutral: it binds every Spec Kit-compatible agent equally (for example
Claude via `.claude/`, Codex and others via `.agents/`) as well as human
contributors. Automated agents follow the same openCOBRA contribution conventions
as human contributors, with the additional discipline of the Spec Kit gate.

## Core Principles

### I. Scientific And Numerical Correctness Of Constraint-Based Models

All code changes MUST preserve the mathematical and biological meaning of the
constraint-based models the toolbox operates on. Implementation convenience,
shorter code, or faster runtime MUST NOT take priority over correctness.

The canonical COBRA model is a stoichiometric constraint system. The following
objects and their semantics MUST remain explicit and correct in code, comments,
specifications, and diagnostics:

* the stoichiometric matrix `S` (and coupling `C`/`d` where present) and its
  row/column correspondence to `mets` and `rxns`;
* reaction bounds `lb`/`ub`, objective `c`, right-hand side `b`, constraint sense
  `csense`, and optimization sense `osense`/`osenseStr`;
* gene–protein–reaction associations (`genes`, `rules`, `grRules`) and any
  subsystem, compartment, or annotation fields a feature touches;
* the distinction between a model's *definition* and the *result* of an analysis
  (FBA/FVA/sampling/optimization outputs), and between primal and dual quantities
  (fluxes `v`, reduced costs `w`, shadow prices `y`);
* feasibility and optimality status versus a returned candidate point.

Public model fields MUST remain consistent with the openCOBRA unified model-field
specification documented at https://opencobra.github.io/cobratoolbox/. New
mathematical objects introduced in comments, specifications, or documentation MUST
state their domain and dimensions; matrix–vector notation is preferred.

Rationale: the COBRA Toolbox is scientific software used across the metabolic
modelling community. A change that silently alters the stoichiometry, bounds,
objective sense, or status semantics is a scientific defect even if the code runs
without error.

### II. Backward Compatibility And Public Interface Stability

The COBRA Toolbox has a large installed user base and downstream dependents.
Public interfaces MUST remain backward-compatible unless a feature specification
explicitly approves and documents a breaking change with a migration path.

The following are public contract surfaces and MUST NOT change incompatibly
without explicit spec approval:

* exported function names, argument order, and documented option/parameter names;
* COBRA model structure field names and their meaning;
* solver-interface behaviour (`changeCobraSolver`, `solveCobraLP`,
  `solveCobraQP`, `solveCobraMILP`, `solveCobraMIQP`, and the solution-structure
  fields they return, including `.stat`/`.origStat`, `.full`, `.obj`);
* the initialization contract of `initCobraToolbox`.

Deprecation, not deletion, is the default: superseded functionality moves to
`deprecated/` (or is shimmed with a deprecation warning) rather than being removed
outright, so existing user scripts continue to run. New optional arguments MUST
default to the historical behaviour.

Rationale: reproducibility of published analyses depends on stable interfaces.
Silent interface drift breaks user pipelines and invalidates prior results.

### III. Testing, Reproducibility, And Continuous Integration

Every behavioural change MUST include the narrowest practical automated test
before it is considered complete, integrated into the existing harness rather than
a bespoke one. This principle adopts the openCOBRA test guide (cited in Scientific
Computing Constraints) as its binding detail; the rules below are the load-bearing
subset that agents most often need.

* New or changed behaviour MUST be covered by a test under
  `test/verifiedTests/<category>/` that runs within `test/testAll.m` and the CI
  pipelines (GitHub Actions `testAllCI_*`, `.artenolis.yml`, and `codecov.yml`
  coverage). Every new code module ships with a corresponding test.
* Tests MUST declare their requirements with `prepareTest` (for example
  `solvers = prepareTest('needsLP', true)`, `requireOneSolverOf`,
  `requiredSolvers`, `requiredToolboxes`, `needsUnix`/`needsWindows`/`needsMac`)
  so they skip gracefully when a required solver, toolbox, or OS is unavailable
  rather than failing spuriously.
* Tests MUST use `assert`-based checks; equality asserts are for integer/discrete
  values only, and floating-point comparisons MUST use a justified tolerance
  (for example `tol = 1e-9; assert(abs(a - b) < tol)`). Use
  `verifyCobraFunctionError` (or equivalent) for expected-failure paths.
* Where a function has optional inputs/outputs, tests SHOULD cover the meaningful
  input/output arities, and optimization tests MUST verify that a returned solution
  actually satisfies the imposed constraints — not merely that a call returned.
* Tests MUST keep console output minimal (gated behind `verbose`/`printLevel`),
  avoid internet access and GUI interaction, and fix random seeds so they are
  reproducible and CI-friendly (headless Linux/Docker).

Where a full automated test is not yet practical, a documented reproducibility
check (a script plus expected output/trace and the reason automation is deferred)
is the minimum acceptable substitute. After implementation the contributor MUST
report files changed, checks run, tests passed, tests failed, and behaviours not
yet verified.

#### III-Characterization: Legacy Back-Fill Mode

An untested legacy function surfaced by CI coverage MAY be brought under test with a
CHARACTERIZATION feature. The pattern is: (1) select the untested `src/<domain>/`
function from coverage; (2) document its EXISTING contract — current inputs, outputs,
invariants, and tolerances — rather than proposing new behaviour; (3) write the
narrowest characterization test that pins that existing behaviour, fixing the random
seed and using a justified tolerance wherever output is solver- or randomness-
dependent, integrated into `test/testAll.m` and the CI pipelines. A characterization
feature MUST NOT change the function under test: if it exposes a defect, fixing that
defect is a separate, spec-driven change (Principle VI). This clause is the single
canonical description of the pattern (features 004 and 006 are prior instances); the
`spec-template.md` Characterization Mode block references this clause and MUST NOT
restate it (Principle X).

Rationale: a single successful run is not evidence. The toolbox needs reproducible
CI-backed evidence that the intended behaviour changed for the intended reason and
that nothing else regressed. Declaring requirements via `prepareTest` is what keeps
the community's heterogeneous solver installations green.

#### III-Naming: One Test File Per Function

Every test file MUST be named `test<FunctionName>.m`, where `<FunctionName>` is
the source function's exact name with only its leading character capitalized
(verbatim otherwise — e.g. `solveCobraLP` -> `testSolveCobraLP.m`,
`optimizeCbModel` -> `testOptimizeCbModel.m`). Exactly one test file MUST exist
per source function. When characterization work (III-Characterization) needs to
pin behaviour of a function that already has a test, the new assertions MUST be
added to that function's existing test file; a second, differently-named file for
the same function (for example a `testCharacterize<Name>.m`-style infix) MUST NOT
be created.

Rationale: a function's test coverage is only as discoverable as its naming is
predictable. Splitting one function's coverage across two differently-named files
lets a maintainer or agent find one and reasonably believe it is complete, missing
real assertions that live in the other. One name, one file, keeps "does this
function have a test, and is it complete" a single lookup rather than a search.

#### III-Coverage: Line-Coverage Goal, Test Tiers, Memory Efficiency, And Readability

Every test file MUST aim for 100% line coverage of the single function it tests.
A line that cannot be reached (unavailable solver or toolbox, GUI, OS-specific
branch) is permitted to stay uncovered ONLY when the test file header documents the
exemption: the line number(s) and the reason. Lines left uncovered because of a known
defect are exempt as III-Defects defines (a skipped defective input, or every line of a
quarantined function). Undocumented uncovered lines are a defect in the test.

Every test file MUST open with a `prepareTest(...)` call placed after the
`cd(fileDir)` boilerplate, declaring the test's requirements (solvers, MATLAB
toolboxes, operating system). A Tier 1 test calls `prepareTest()` with no arguments
because it needs none of these; the call is the standard COBRA test opening and the
place where a requirement is added later. Failures are caught by the harness
(`runScriptFile`); `prepareTest` only causes a skip (`COBRA:RequirementsNotMet`) when
a declared requirement is unmet.

Each test MUST declare its tier in its header:

* **Tier 1 — no genome-scale model.** Pure helpers on matrices, strings, and
  structs. Inputs are hand-built or come from `buildToyModel1`/`buildToyModel2`.
  No solver is used. The test declares no requirements, so it is never skipped for
  missing requirements, and it runs in milliseconds.
* **Tier 2 — model manipulation** (for example `removeGenes`, `changeObjective`,
  `addReaction`). Model size is unrestricted because the operations are cheap. No
  solver is used. Assertions check structural consistency: sizes and mutual
  agreement of `S`, `rxns`, `mets`, `genes`, `rules`, and `rxnGeneMat`.
* **Tier 3 — optimisation.** Requirements are declared with `prepareTest`. The test
  MUST use the SMALLEST model that exercises every branch of the code (a toy model
  or `ecoli_core_model` by default; escalate, for example to Recon3D, only when the
  code needs it, and say why in the header). Assertions MUST check invariants —
  `S*v = b` within tolerance, bounds respected, `stat`, objective value — and not
  merely that a call returned. Where the solution is non-unique, assert the
  objective or flux ranges, never a specific flux vector.
* **Tier 4 — model loading.** Tests MUST obtain models through
  `getDistributedModel`, not ad-hoc `load`/`readCbModel` paths.
* **Tier 5 — reference values.** When an optimisation or numeric assertion has no
  prior reference, the author writes a first draft, runs it, and records that run's
  result as the reference constant; later runs assert against it with a justified
  tolerance. The header MUST state that the value was generated by the first run
  (date and solver) and not derived independently, so readers know it guards
  consistency, not independent correctness.

One test file per function (III-Naming) is reaffirmed and non-negotiable. Shared
set-up efficiency MUST come from cheap per-file fixtures, never from merging
several functions into one file or splitting one function across files.

Tests MUST be very memory efficient: load each model once per file, load only the
model required, `clear` large variables when no longer needed, avoid copying large
models, prefer perturbing one model (bounds, knock-outs) over loading several, and
leave no large artifacts on disk.

Tests MUST be written for human readers: a header (purpose, tier, function under
test, coverage exemptions, authors and date); a `%%` section per behaviour or
branch; descriptive variable names; and, for each group of assertions, a comment
stating what it proves and, where used, why the tolerance was chosen.

No CI time budget is imposed on tests; efficiency is governed by the memory and
smallest-model rules above.

Rationale: coverage is only trustworthy when it is measured against a stated goal
and every gap is explained. Tiers match test cost and model size to what the code
actually needs, keeping most tests solver-free and cheap, while first-run
references give legacy numeric code a regression anchor without pretending it is
independently verified.

#### III-Defects: Known-Defects Record

When writing a test reveals an error or defect in a source function, the test MUST
NOT change the function and MUST NOT assert the defective behaviour. The defect is
documented in the test file header and the affected input is skipped; the source
lines that this leaves uncovered are listed as coverage exemptions (III-Coverage).
Every test MUST pass.

Each defect MUST be recorded in the test header in ONE standard machine-readable
format, under the heading "Known defects documented (NOT tested, NOT fixed here):",
as one entry per defect with the fields DEFECT (short title), SEVERITY (one of
`wrong-result`, `error`, `unusable-option`, `cosmetic`, `limitation`), TRIGGER (the
input or call that causes it), OBSERVED, EXPECTED, and LINES (the affected line
numbers in the source function). A test with no defect writes "None found." The exact
entry grammar is defined by the generator feature and is not restated here
(Principle X).

The repository keeps ONE consolidated registry of all known defects at
`test/known-defects.md`. It is GENERATED from the test headers by a script and MUST
NOT be edited by hand. It is a reference snapshot, not an enforced artefact: it is not
checked in CI. A contributor (human or agent) who adds, changes or removes a defect
entry SHOULD regenerate the registry in the same change. The registry lives under
`test/` (the test-suite role of Principle IX); no new top-level folder is created.

A function can be changed or fixed after an entry was written, so entries can become
outdated. Whoever relies on an entry, edits a function that has an entry, or works to
resolve a defect MUST re-check the entry against the current source, then update the
test header (remove or correct the entry and, once the defect is fixed, write the test
for the formerly skipped input) and regenerate the registry.

Quarantine in back-fill campaigns. A feature that back-fills tests for untested functions
(III-Characterization) MAY adopt QUARANTINE in its spec instead of skipping only the
defective input. When a defect is found in a function f:

* f's test file is still created. Its header records the defect in the standard format
  above, and its "Coverage exemptions" state that every line is exempt because f is
  quarantined for that defect. Its body is the standard opening with `prepareTest()`
  only; it asserts nothing about f.
* Every function that reaches f's defective behaviour, directly or indirectly, gets no test
  in that feature. A function reaches it when it calls f, or calls a function that reaches
  it, through any chain of calls, including chains through functions that already have a
  test. When the defect is confined to one way of calling f (an input form or call form
  that can be recognised in the calling code), only the calls that use that form reach it;
  otherwise every call of f does. The feature lists each such function in its quarantine
  ledger with the blocking defect.
* When the defect is fixed (a separate, spec-driven change), f and its callers are tested
  normally and the quarantine entries are removed.

Outside such features, and in features whose spec does not adopt it, the input-level rule
above applies.

Rationale: defects found while back-filling tests are valuable and otherwise stay
buried in individual headers. Generating one registry from those headers keeps a single
source of truth that a hand-written list would not. A complete staleness check would need
a far more complicated system; the registry is a navigational aid, and re-checking an
entry when it is used or resolved is sufficient. Quarantine keeps a large back-fill from
pinning behaviour built on a known defect: no test of f or of its callers asserts results
that a fix of f may change, and a human reviews each blocking defect before they are tested.

### IV. Solver Abstraction, Numerical Integrity, And Performance

The toolbox supports many optimization solvers behind a unified interface.
Changes MUST preserve that abstraction and MUST NOT bind analysis code to a single
solver's idioms.

* New solver support or solver-facing changes MUST go through the
  `solveCobra*`/`buildOptProblemFromModel` layer, MUST remain compatible with
  `changeCobraSolver`, and MUST map solver-native statuses onto the toolbox's
  canonical `.stat` semantics, preserving `.origStat`. Analysis code MUST avoid
  solver-specific assumptions and remain solver-independent where possible.
* Performance improvements MUST preserve numerical meaning first. Optimisations
  MUST NOT suppress warnings, remove material diagnostics, skip verification, or
  silently substitute a different algorithmic or solver path.
* Performance is a standing objective strictly subordinate to correctness. A
  performance change MUST NOT degrade returned solution quality — objective value,
  feasibility, primal/dual values, or status semantics. Genome-scale models have
  thousands of reactions and metabolites: prefer sparse matrices and vectorised
  operations, and avoid repeated solver calls inside loops.
* For each external solver or library a feature invokes, the plan or a Phase-0
  research note MUST enumerate the relevant configuration surface (options,
  tolerances, and defaults) and cross-check the defaults against the structural
  profile of the problem data actually passed (sparsity, dimensions, scale, integer
  vs continuous). Mismatched defaults MUST be identified and overridden, with the
  chosen settings and rationale recorded.

Rationale: the most common performance defect in this domain is a library default
that is wrong for the problem's data structure. A configuration-surface audit
catches it before it causes a runtime or memory blow-up, while the solver
abstraction keeps analyses portable across the community's solver installations.

### V. Spec-Driven Scope Control And Agent Discipline

Functional changes, new capabilities, and refactors MUST be driven by a feature
specification, implementation plan, and task list. Each change MUST stay within
the smallest coherent dependency set needed for the active feature.

New dependencies, helper files, frameworks, abstractions, or repository-layout
changes MUST be justified by a feature need and documented in the plan. Read-only,
historical, `deprecated/`, `external/`, or vendored third-party paths MUST NOT be
edited unless the feature is explicitly about those paths.

For substantial changes, the relevant file(s) MUST be read and mapped before
editing. Grep-only edits are insufficient for algorithmic changes. A patch that
fixes one local line while breaking surrounding model, solver, or I/O logic is not
acceptable. Agent-generated patches MUST be reviewed for scientific meaning, not
only syntactic correctness.

Rationale: controlled scope prevents unrelated code movement in a large toolbox
from masking the behaviour under review.

### VI. Strict Spec-Driven Development Gate

Implementation work MUST NOT begin from an ordinary natural-language request. The
default route for any non-trivial code, test, solver, algorithm, data-model,
interface, build-file, script, or source-controlled implementation-artifact change
is the Spec Kit workflow.

Ordinary requests such as "fix this", "implement this", "make the code do this",
"apply the above advice", "try again", "now edit the code", or "add this function"
MUST NOT by themselves authorize implementation edits. Such requests MUST be
treated as requests to enter or continue the Spec Kit workflow unless the required
artifacts already exist and the user explicitly invokes the implementation phase.

For any non-trivial implementation change, the required phase order is:

```text
constitution
specify
clarify, if requirements are ambiguous
plan
tasks
analyze, if available
implement
```

The implementation phase MUST NOT begin until the active feature has an approved
or current `spec.md`, `plan.md`, and `tasks.md`, any required clarification or
analysis artifacts, and no unresolved blockers that would make implementation
speculative.

Implementation files may be modified only when the user explicitly invokes the
implementation phase with a sanctioned implementation command, or a direct
instruction that explicitly says: `Run the Spec Kit implementation phase for the
active feature`. A request that merely describes what should be implemented is not
sufficient. Two implementation paths are sanctioned and equivalent under this
gate:

* the core implementer — `/speckit.implement`, `/speckit-implement`, or
  `$speckit-implement` — which executes the feature's `tasks.md` inline in the
  current context;
* the agent-assign pipeline — `speckit.agent-assign`, run as its three commands in
  series: `/speckit-agent-assign-assign` (scan available agents and write
  `agent-assignments.yml`), then `/speckit-agent-assign-validate` (read-only check
  that every task is assigned and every assigned agent exists), then
  `/speckit-agent-assign-execute` (execute the same `tasks.md` by spawning, per task,
  the assigned specialized agent). The dotted forms `speckit.agent-assign.assign`,
  `.validate`, and `.execute` are equivalent.

Selecting the agent-assign pipeline grants no relief from this principle. Its three
steps MUST run in order — assign, then validate, then execute — and `execute` MUST NOT
begin while `validate` reports unassigned tasks or missing agents. The pipeline carries
the identical prerequisites stated above (approved `spec.md`, `plan.md`, `tasks.md`);
the `assign` step derives `agent-assignments.yml` from the current `tasks.md`. Every
subagent `execute` spawns is bound by this constitution — this principle is
agent-neutral — and each MUST stay within its assigned task and MUST NOT edit
read-only, `deprecated/`, `external/`, or vendored paths outside the feature scope
(Principles V and IX). Whichever path is used, the implementation receipt remains
mandatory for the run as a whole (see Implementation Receipt Ledger).

These requirements are agent-neutral: they apply identically whichever agent or
model is in use (Claude, Codex, or another Spec Kit-compatible agent). Where a rule
names an agent-specific command, directory, or response label, the equivalent
artifact for the active agent satisfies the rule.

Planning-only prompts MUST stop before code edits. If the user asks for a prompt,
plan, design, explanation, debugging advice, research, or Spec Kit planning, the
agent MUST produce or update only permitted planning artifacts and MUST stop
before implementation.

Brownfield changes are not exempt. Existing-code and bug-fix work MUST either
attach to an active feature whose `spec.md`, `plan.md`, and `tasks.md` cover the
change, or create/update those artifacts before implementation.

Direct implementation without the full Spec Kit workflow is allowed only when the
user explicitly uses this exact override phrase:

```text
SPECKIT OVERRIDE
```

When that exact override is present, the agent MUST keep the change minimal, state
that the Spec Kit workflow was bypassed, record the reason, run or identify
appropriate validation, and recommend backfilling a Spec Kit artifact if the change
is more than a trivial local correction. Without that exact override phrase, direct
code changes are prohibited.

When implementation occurs through the Spec Kit implementation phase, the
implementation receipt is mandatory (see Implementation Receipt Ledger).
Implementation is not complete unless the receipt exists.

If the user asks for direct code changes before Spec Kit prerequisites exist, the
agent MUST refuse to edit code and report the next required Spec Kit phase, briefly,
naming the next command (for example `/speckit.specify`, `/speckit.tasks`, or
`/speckit.implement`).

Every implementation decision MUST be auditable back to the constitution, the
active feature specification, the plan, a specific task in `tasks.md`, and the
implementation receipt. This principle has precedence over convenience, speed, and
agent initiative. When in doubt, the agent stops before editing code and asks which
Spec Kit phase to run next.

Rationale: accidental direct edits can change scientific behaviour or break a public
interface without a reviewable requirement, plan, task, or receipt. The gate makes
implementation traceability a non-negotiable safety property.

### VII. MATLAB Coding Standards And Agent Skill Discovery

All MATLAB code written or modified in this repository MUST comply with the
following mandatory rules, which apply to every agent, contributor, and automated
workflow.

#### VII-A. evalc Suppression Prohibition

`evalc` MUST NOT be used to call a function whose side effects (warnings,
diagnostic output, console text) are being deliberately suppressed. The only
permitted use is to capture output text that cannot be obtained otherwise, and the
captured output variable MUST use a unique name that does not shadow any MATLAB
built-in (never `summary`, `max`, `min`, `size`, `length`, `error`, `warning`, and
the like).

#### VII-B. Warning Visibility

MATLAB warnings MUST NOT be suppressed, routed away, or swallowed. Any warning a
called function emits MUST surface to the console so a developer or agent can
observe and act on it. When a warning appears during development or testing, the
agent MUST read and act on the warning text before proceeding; warnings such as
"Identifier X does not refer to the external function" identify latent defects, not
cosmetics.

#### VII-C. Try/Catch Error Propagation With Stack

Every `try/catch ME` block MUST propagate full `ME` information when reporting or
re-throwing. `ME.stack` MUST be included in any diagnostic string or log that
records the failure (at minimum `ME.message` plus `ME.stack(1).file` and
`ME.stack(1).line`). Catch blocks MUST NOT reduce the error to only `ME.message`,
and MUST NOT be used to bypass or defer a fixable defect.

#### VII-D. Optional Arguments Without nargin

New or refactored functions SHOULD prefer explicit existence/emptiness checks over
`nargin` for optional-argument handling:

```matlab
if ~exist('varName', 'var') || isempty(varName)
    varName = defaultValue;
end
```

This pattern is robust to both absent arguments and explicitly passed empty values.
Where an existing public function's argument contract is defined by `nargin`,
changing it is an interface change subject to Principle II and MUST NOT be done
incidentally.

#### VII-E. Function Documentation And Provenance

New or substantially revised functions MUST carry the openCOBRA help header so the
Sphinx documentation generator can parse it. The header is the commented block
between the signature and the first line of code, and MUST use the keyword blocks
`USAGE:`, `INPUTS:`/`INPUT:`, `OPTIONAL INPUTS:`, `OUTPUTS:`/`OUTPUT:`, `EXAMPLE:`,
`NOTE:`, and `Author:` as applicable. Formatting rules that the generator enforces
(and that agents therefore MUST follow): one space after `%`; argument lines
indented four spaces after `%` with a colon after each argument name; one empty
line before/after each keyword and one empty comment line before the function body;
lines beginning `% ..` are ignored by the generator. The function signature MUST be
spaced canonically, for example
`function [a, b] = someFunction(in1, in2)`. Documentation MUST be updated in the
same change as the behaviour it describes.

#### VII-F. MATLAB Best-Practice Skill Discovery

Before writing or significantly revising MATLAB code, the implementing agent MUST
(1) search for a registered skill covering MATLAB coding conventions or linting and
apply it if present; (2) if none exists, perform a targeted search of authoritative
MATLAB best-practice sources (MathWorks documentation, the MATLAB Style Guidelines
cited in the openCOBRA style guide), summarise the applicable rules, and propose
adding a project skill. Agents MUST NOT assume that general software-engineering
practice translates directly to MATLAB's conventions around vectorisation,
pre-allocation, handle classes, and function scoping, and MUST NOT propose
Python-style refactors of MATLAB code.

#### VII-G. openCOBRA Contribution Conventions

Agents and human contributors follow the same openCOBRA contribution conventions;
the canonical statement is the style, documentation, and test guides cited in
Scientific Computing Constraints, and it is binding by reference rather than
restated in full here. The load-bearing conventions are: descriptive `camelCase`
names with a verb–noun structure for functions and an `is`/`Is` prefix for booleans;
spaces around operators and after commas; `if singleCondition` without parentheses;
platform-independent paths using `filesep` and `pwd` (never absolute paths encoded
in a function); sanity checks that raise a `warning` or `error` on unexpected
state; and output kept minimal and gated behind `verbose`/`printLevel`. Where these
conventions and a MATLAB best-practice skill (VII-F) disagree, the openCOBRA guide
controls for this repository.

Rationale: MATLAB has a language-specific defect corpus and the openCOBRA project
has an established, documentation-generator-coupled convention set. Binding agents
to the same conventions as human contributors keeps the codebase uniform and keeps
the automatic documentation build green, without duplicating the guide's text
(Principle X).

### VIII. Polyglot Interoperability And Cross-Language Fidelity

The fork's goal is a polyglot COBRA Toolbox (MATLAB plus Python and/or Julia
capabilities). Cross-language work MUST preserve a single source of truth and MUST
NOT let language bindings silently diverge from the MATLAB reference behaviour.

* The COBRA model schema and the semantics of an analysis are language-neutral
  contracts. A Python or Julia binding, port, or wrapper MUST reproduce the MATLAB
  reference result within a justified tolerance, and any deliberate difference MUST
  be documented in the feature spec.
* New language surfaces MUST live in a clearly delimited subtree with that
  language's own package layout and dependency manifest (see Principle IX), and MUST
  be covered by tests that check parity against the MATLAB reference on at least one
  representative model.
* When MATLAB code is ported, reused, or rendered into another language or a
  literate document, parameter-setting code MUST NOT be silently dropped. Wherever a
  parameter assignment is not translated into executable target-language code, its
  effect MUST still be surfaced — the parameter name together with the value or
  expression it is set to (for example `param.* = ...`), placed with the prose that
  describes it. No descriptive parameter label may be shown with a blank value.

Rationale: reproducibility and comprehension across languages. A polyglot toolbox is
useful only if each language surface computes the same science; a port that keeps
the prose but discards the parameter assignments leaves users unable to tell what
was actually configured.

#### VIII-Runtime: Alternative MATLAB-Language Runtimes And Compatibility Debt

MATLAB is the reference runtime. An alternative MATLAB-language runtime, for example
RunMat, is supported only by **MATLAB-equivalent source rewrites**: rewrites under
which MATLAB parses and evaluates the code identically. A **runtime workaround** is
any code path that exists only because another runtime lacks or diverges from MATLAB
behaviour. Each runtime workaround is compatibility debt and MUST satisfy every rule
below. This clause is the single canonical statement of those rules: specs, plans,
templates and code comments reference it and MUST NOT restate it (Principle X).

* **Opt-in only.** A workaround MUST run only behind an explicit opt-in that is off
  by default, such as a documented mode value of a public function or a documented
  environment switch of a test harness. With the opt-in off, MATLAB behaviour MUST
  be unchanged (Principle II). Runtime detection that changes behaviour without the
  opt-in is not permitted. Exception: a workaround needed for the other runtime to
  *compile* a file cannot sit behind a run-time opt-in. It is permitted without one
  only when MATLAB evaluates it identically to the code it replaces. It is still a
  registered debt entry.
* **Marker.** Every workaround MUST carry, on or directly above the code it changes,
  the comment `% RUNTIME-DEBT(<runtime>:<defectId>)`, for example
  `% RUNTIME-DEBT(RunMat:D6)`. One marker names one defect. A path that works around
  several defects carries one marker per defect.
* **Register.** Each runtime has one debt register at
  `test/runtimeCompatibility/<runtime>/debtRegister.md`, hand-maintained, with one
  entry per marker. Each entry records:
  * the defect ID;
  * the file and the code construct;
  * the MATLAB behaviour it replaces;
  * the condition for removing it;
  * the reproducer that shows whether the runtime still has the defect.
* **Reproducers.** Each defect's reproducer MUST be at most 10 lines and live in
  `test/runtimeCompatibility/<runtime>/repro/<defectId>/`. In MATLAB it MUST give
  the result that the register entry records as expected.
* **Re-check.** A re-check command in `test/runtimeCompatibility/<runtime>/` MUST run
  every reproducer against a given runtime binary and report each register entry as
  *still needed* or *removable*. It MUST also fail when marker occurrences and
  register entries do not match one to one. Every feature that adds, changes or
  removes a workaround MUST run it. An entry reported removable MUST be removed,
  together with its workaround, by a spec-driven change (Principle VI).
* **Containment.** A workaround MUST NOT add a function that shadows a MATLAB or
  toolbox function on the shared path, and MUST NOT touch `external/`, `deprecated/`
  or a submodule path (Principles V and IX). A workaround stays in the file whose
  behaviour it adapts, unless a feature specification approves a dedicated helper.
* **Standards still apply.** A workaround that needs an otherwise discouraged
  construct, such as evaluating a name from text, MUST still meet VII-A to VII-C.
  The register entry records why no MATLAB-equivalent rewrite exists.

* **Runtime scope boundary.** An alternative runtime implements only existing MATLAB
  built-in functions and MATLAB language and runtime semantics. A function that is not
  a MATLAB built-in, for example `optsolver_solve`, the COBRA bridge to the optSolver
  solver library, MUST NOT be requested as a runtime builtin. It lives in this
  repository: solver bridges under `src/base/solvers/`, anything else where Principle
  IX places it. A built-in that the runtime lacks or implements differently from
  MATLAB is specified in the `matlab-interface-spec` repository and implemented in the
  runtime's repository. A change to optSolver is a new feature of the optSolver
  repository.
* **Cross-repository work.** When the user authorises it, an agent in this repository
  MAY spawn subagents to write those specifications and implementations in the other
  repositories. Each subagent MUST follow the target repository's own constitution,
  including its implementation gates, and MUST NOT disturb uncommitted work there.

Rationale: an unrecorded workaround becomes permanent and silently forks the
toolbox's behaviour by runtime. An opt-in keeps MATLAB users unaffected. A marker,
a register and a re-check make the debt visible, keep it bounded, and show when it
can be paid off.

### IX. Repository File Organization And Artifact Placement

Every file MUST be placed by its role, honouring the established COBRA Toolbox
layout. New Spec Kit work MUST NOT reorganise the existing tree except through an
explicit repository-layout feature.

The binding role map for this repository is:

* `src/` — toolbox source code, organised by domain: `analysis/` (methods that
  analyse existing models), `base/` (shared utilities, IO, solver helpers),
  `dataIntegration/` (omics/experimental-data integration), `design/` (strain-design
  and intervention algorithms), `reconstruction/` (model construction/curation), and
  `visualization/` (plots, diagrams). New code SHOULD be added as a **new subfolder**
  under the most appropriate domain (for example `src/analysis/myNewAnalysisTool/`).
  Source only; generated artifacts MUST NOT be committed here.
* `test/` — the test suite: `test/verifiedTests/<category>/test*.m`, run via
  `test/testAll.m` and the CI harness. Small test fixtures/models live with the
  tests that consume them (or under `test/models/`).
  `test/runtimeCompatibility/<runtime>/` holds an alternative runtime's debt
  register, its defect reproducers and its re-check command (VIII-Runtime).
* `tutorials/` — user-facing tutorials and their assets.
* `documentation/` and `DevelopersDocumentation/` — documentation sources for the
  Sphinx site; generated HTML is not committed to source.
* `external/` — third-party/vendored code. Treated as read-only; not edited as part
  of feature work (Principle V).
* `binary/` — compiled binaries and platform artifacts (executables only).
* `papers/` — paper-associated code and data.
* `deprecated/` — retired code kept for backward compatibility; read-only, not the
  place to start new work.
* `.specify/` — Spec Kit machinery (templates, scripts, extensions, memory);
  `.claude/` and `.agents/` — per-agent Spec Kit command/skill surfaces.
* `specs/<NNN-feature-name>/` — per-feature Spec Kit artifacts (`spec.md`,
  `plan.md`, `tasks.md`, research/analysis, and `agent-runs/` receipts).
* repository root — project-level metadata and configuration only (for example
  `README.rst`, `LICENSE.md`, `initCobraToolbox.m`, `CLAUDE.md`, `AGENTS.md`,
  `.gitignore`, CI configs). One-off scratch files and generated output MUST NOT
  accumulate at the root.

Contributions target the `develop` branch of the upstream repository via pull
request. When creating or relocating a file, its destination MUST be chosen by role:
toolbox source → a subfolder under the correct `src/<domain>/`; test or fixture →
`test/`; new-language source → its language subtree with its own manifest; tutorial
→ `tutorials/`; documentation source → `documentation/`; third-party code →
`external/`; retired code → `deprecated/`; Spec Kit artifact → `specs/<feature>/`.

Rationale: a large, widely-used toolbox stays reviewable only when source, tests,
docs, vendored code, and generated artifacts remain cleanly separated and the
existing community layout is respected.

### X. Documentation Single-Sourcing And No Instruction Leakage

The repository is the single, primary source of truth. The openCOBRA documentation
website (https://opencobra.github.io/cobratoolbox/) is a GENERATED artefact: it is
built from `documentation/source/` with Sphinx (`make html`) and published to the
`gh-pages` branch by `.github/workflows/build-and-publish-docs.yml`. No rule,
convention, or guidance may be canonical only on the website; every published page
MUST be regenerable from a repo source. Documentation and instructions MUST be
single-sourced: every rule has exactly one canonical home in the repo, and other
files point to it rather than restating it. Duplicated prose drifts out of sync and
creates ambiguity about which copy governs.

* This constitution is the single canonical source for how to work in this
  repository. Project-authored agent-instruction files — notably `CLAUDE.md` and
  `AGENTS.md` — MUST be thin pointers to this constitution and the Spec Kit workflow.
  They MUST NOT restate, summarise at length, or fork the principles; a brief
  orientation plus links is the allowed content.
* Established openCOBRA conventions are canonical in the repo, not on the live site:
  the unified model-field specification (`documentation/source/guides/COBRAModelFields.rst`),
  style guide (`.../styleGuide.rst`), documentation guide (`.../documentationGuide.rst`),
  test guide (`.../testGuide.rst`), issue guide (`.../issueGuide.rst`), and the
  contribution overview (`documentation/source/contributing.rst`,
  `.../guides/howToContribute.rst`). This constitution binds to those repo sources by
  reference (Principles III, VII, IX) and MUST NOT copy their text; the website is the
  rendered view of them.
* The development process is itself published documentation. The spec-driven,
  LLM-assisted workflow — this constitution and a human-readable overview of it — MUST
  be documented in the repo AND surfaced on the generated website, so human readers can
  understand how the repo is developed and how to instruct an LLM (Claude, Codex, or
  another agent) to develop a new feature. The companion source page is
  `documentation/source/guides/specDrivenDevelopment.rst`, included into
  `documentation/source/contributing.rst` so it renders in the site; the constitution
  remains the authoritative rules and that page is an explanatory pointer to it, not a
  fork of it.
* Agent- or LLM-specific *instructions* MUST NOT leak into general repository
  documentation — `README.rst`, files under `documentation/` or `DevelopersDocumentation/`,
  `tutorials/`, or function help headers. Those artifacts are for humans and the
  documentation build and MUST remain agent-neutral. *Describing* the development
  process for human readers (as the companion page does) is expected and is distinct
  from embedding operational agent instructions in human docs.
* Exemption: the per-agent Spec Kit command and skill mirrors under `.claude/` and
  `.agents/` necessarily carry the same operational content across agents. They are
  generated machinery maintained by the Spec Kit tooling (`/speckit-*` workflows),
  not hand-maintained project documentation, and are exempt from the single-file
  rule — but they still MUST NOT contradict this constitution.

When two documents disagree, the canonical repo source controls and the derivative
copy (including any built website page) is the defect to fix. Changes to canonical
rules go through the owning workflow (`/speckit-constitution` for this file; the
openCOBRA guide sources for their conventions), never by editing a pointer file or a
generated page.

Rationale: treating the repo as the source of truth and the website as generated
output prevents the classic failures where `CLAUDE.md`, `AGENTS.md`, and a README
slowly disagree, or where the live site diverges from the code. Publishing the
development process closes the loop: contributors who can read how features are
specified and gated can write better instructions for the LLM that implements them.

### XI. Minimal Dependence On Third-Party Toolboxes And Proprietary Applications

The toolbox and its test suite SHOULD run, as far as at all possible, on base MATLAB
plus free, open-source components that COBRA ships (for example the programs under
`binary/` and the GLPK solver) or that every supported operating system provides.
This is the strongly preferred default. A paid MATLAB toolbox or a proprietary
application is used only when no alternative is feasible.

* When code needs a capability, it MUST take the first feasible option in this
  order:
  1. base MATLAB;
  2. a free component COBRA already ships or the code already requires (example:
     `lrsRun` needs no separate program `redund`, because `lrs`, which it already
     requires, removes redundant inequalities itself through its `redund` option,
     lrslib 7 and later);
  3. an own implementation: a local version of the proprietary function or program,
     reimplemented from its public documentation and observed behaviour, never by
     copying or decompiling proprietary code, and within the terms of its licence.
     The toolbox-free replacement features are the pattern: `cobra<MathWorksName>`
     functions in `src/base/utilities/toolboxFree/`, named so as never to shadow a
     MathWorks function, documented with the function they reproduce, and tested
     against it where it is installed;
  4. a paid MATLAB toolbox or proprietary application, only when none of the above
     is feasible.
* A dependency kept under option 4 MUST be justified in the feature's plan, stating
  why each earlier option is not feasible. The function and its test MUST declare it
  (for a test, with `prepareTest`) so that the test is skipped, not failed, where it
  is unavailable.
* Existing dependencies of option 4, and avoidable third-party programs, SHOULD be
  replaced by an earlier option when the code that carries them is touched.
* Commercial solvers remain optional backends behind the solver abstraction
  (Principle IV). A function or test that a free solver can serve MUST NOT require
  a commercial one.
* A test MUST NOT be skipped for a dependency the code could avoid. Every
  requirement a test declares with `prepareTest` (`requiredSoftwares`,
  `requiredToolboxes`, `requiredSolvers`, `needs*`) MUST be stated with its reason
  in the test header. A requirement the source could avoid is a defect of the
  source, fixed through the Spec Kit gate (Principle VI), not hidden in the test
  (for example by a stand-in program placed first on the path). A test MUST NOT
  declare a requirement the platform already satisfies (for example Perl on Windows,
  where MATLAB's `perl` runs the Perl bundled with MATLAB).
* Vendored code under `external/` stays read-only (Principles V and IX): a
  dependency that lives there is replaced, not edited.

Rationale: every paid toolbox, proprietary application, or extra program is a reason
a user cannot run an analysis and a reason CI skips a test. A skipped test verifies
nothing, so an avoidable dependency silently removes coverage. A toolbox that runs on
base MATLAB with free components stays usable by the whole community, and its test
suite stays meaningful on every machine. Where a proprietary capability is truly
needed, a clean reimplementation keeps that benefit without the licence; only when
that is not feasible is the dependency accepted, declared, and justified.

## Scientific Computing Constraints

Implementation plans MUST cite the stable references that govern their feature where
those exist. These references are canonical in the repository; the openCOBRA website
is the rendered view of them (Principle X). The canonical contribution references —
binding by reference under Principles III, VII, IX, and X — are, by repo path under
`documentation/source/`:

* the contribution overview: `contributing.rst` and `guides/howToContribute.rst`;
* the unified model-field specification: `guides/COBRAModelFields.rst`;
* the MATLAB style guide: `guides/styleGuide.rst`;
* the documentation/header guide: `guides/documentationGuide.rst`;
* the test guide and template: `guides/testGuide.rst` and `guides/testTemplate.m`;
* the issue-reporting guide: `guides/issueGuide.rst`;
* the human-readable spec-driven development overview: `guides/specDrivenDevelopment.rst`;
* `.github/CONTRIBUTING.md` (which links the above), the solver-interface sources
  under `src/base/solvers/`, and the test harness (`test/testAll.m`,
  `test/verifiedTests/`) with CI configuration.

The published site at https://opencobra.github.io/cobratoolbox/ is generated from
these sources and MUST NOT be treated as an independent source of truth.

The supported MATLAB baseline is R2024b or newer, and CI runs MATLAB headless
(`matlab -batch`) on Linux inside Docker (with a display provided by Xvfb and, where
available, Gurobi). Code MUST run headless and MUST NOT depend on GUI-only functions
or OS-specific absolute paths.

Feature specifications MUST define success criteria measurable in the project
domain — for example feasibility/optimality preserved, reproducible solver status
handling, objective values within tolerance, interface compatibility, passing CI,
coverage maintained, or documented parity between language surfaces. If a governing
convention is not written down anywhere, the feature specification MUST state it
directly.

## Development Workflow And Quality Gates

Before implementation, the plan MUST pass a Constitution Check documenting:

* scientific/model-correctness boundaries;
* required tests or reproducibility checks and how they run in CI (including the
  `prepareTest` requirement declarations, per Principle III);
* backward-compatibility impact on public interfaces, model fields, or solver
  behaviour (and explicit approval for any break);
* solver-abstraction and numerical-integrity constraints, including the
  configuration-surface audit for any external solver;
* cross-language fidelity expectations where applicable;
* file-placement decisions under Principle IX and single-sourcing under Principle X.

Any violation MUST be listed in Complexity Tracking with a reason and the rejected
simpler alternative. Tasks MUST be ordered so tests are created before or with the
behaviour they verify, and each user story or slice MUST be independently testable.

Git commit messages follow the openCOBRA convention: present tense ("Add feature",
not "Added feature"); first line 72 characters or fewer; reference issues and pull
requests where relevant; include `[documentation]` in the message when only
documentation changes. The Spec Kit `git` extension may automate commits at phase
boundaries; its messages MUST still respect this convention.

Every pull request MUST carry both a **title** and a **summary**:

* the **title** names the change in one line, in the same present-tense style as a
  commit subject;
* the **summary** is a SHORT description of the enhancement — what the change gives the
  reader — and MUST be the FIRST thing in the pull request body.

A long body that mentions the enhancement somewhere does not satisfy this requirement:
the summary MUST come first and MUST be short. Background, provenance, measurements, and
the reasoning behind the change belong after it, not before it. Where a pull request is
opened by an automated workflow or an agent, the same requirement applies.

Rationale: a reviewer arriving at a pull request decides in one line whether it concerns
them and what it delivers. Opening with context instead of the enhancement spends that
line on orientation rather than substance, and a reader who stops there learns nothing
about what changed.

Code review MUST confirm that public interfaces remain compatible or the break is
approved; model, solver, and status semantics remain correct or are deliberately
changed and documented; tests and CI pass; performance changes do not hide
numerical failure; generated output stays out of source directories; and no rule is
duplicated across documentation files (Principle X).

A numerical or solver change is not complete until the relevant execution path has
been inspected and the narrowest practical verification has passed, or the remaining
gap is explicitly stated.

### Integration Branch `develop`

`develop` is the fork's **integration branch and lead branch**. Feature work branches
from it and returns to it, so that `develop` is always the most current state of
accepted work. It is published to `origin` (rmtfleming/cobratoolbox). `upstream`
(opencobra/cobratoolbox) receives accepted work only by pull request to its `develop`
(see Principle IX); an agent MUST NOT push to `upstream` directly.

**Starting a feature.** A new feature branch MUST be created **from `develop`**, after
updating `develop` from `origin` and `upstream`. It MUST NOT be created from
`master`, from another feature branch, or from whatever commit happens to be checked
out. The branch-creation hook takes no base and inherits the current `HEAD`, so the
updated `develop` MUST be checked out (or the new worktree created from it) first.

**Work is committed at every gate.** A feature's work MUST be committed to its own
branch before each gate is presented (the Spec Kit human loop's Gates 1-3, and the
maintainer's acceptance of a feature run outside the loop), so that no gate is passed
with the feature existing only as uncommitted changes.

**Closing a feature.** At **Gate 3, and only on the "accept and close" outcome**,
`develop` MUST be brought up to date with the feature branch, and the working branch
MUST then be switched to `develop`. The other Gate 3 outcomes - continue with the next
slice, fix failing tests, reconcile drift, revert selected changes - integrate
nothing, because the feature is not closed.

**Closing publishes `develop`.** Bringing `develop` up to date includes publishing it:
after the integration, `develop` MUST be pushed to `origin`, and `origin` MUST be
confirmed to show the new tip. A closeout that has not published `develop` is
incomplete; the closeout record (`human-loop.md`, or the receipt's `Other information`
when the loop was not used) states the tip `origin` shows, and a push that fails is
recorded as such and retried at the next feature's entry. Offering the work to
`upstream` by pull request is a separate, maintainer-decided step.

**One feature per working tree.** Two features MUST NOT share a working tree. When a
feature starts while another is still open, it MUST be given its own working tree - a
`git worktree` of its own branch, created from the updated `develop` - placed beside
the main checkout (as `../fork-cobratoolbox-<topic>`). An agent that finds another
feature's uncommitted work, or another open feature's branch, in its working tree
MUST stop and report rather than build on it.

**Entry checks the loop is closed.** At the entry of every feature, before new work,
the agent MUST confirm that: the local `develop` and `origin/develop` are the same
commit; every feature recorded as accepted and closed is contained in `develop`; and
the working tree holds no other feature's uncommitted work. A failed check is
reported, and repaired before the new feature starts, or the maintainer explicitly
defers it.

**How, and what is forbidden.** Integrate by **fast-forward** where the history allows
it and by a **merge commit** otherwise. **`develop` MUST NOT be force-pushed and its
history MUST NOT be rewritten.** A feature branch is not deleted by this rule; it
remains as the record of the work.

**MATLAB follows the working tree.** Every MATLAB session used for a feature - desktop,
MCP server or `matlab -batch` - MUST have on its path the toolbox of the working tree
the feature is developed in (the checkout containing that feature's branch), and no
other checkout of the toolbox. Before relying on any MATLAB result, the agent MUST
confirm that `fileparts(which('initCobraToolbox'))` is the root of that working tree; a
mismatch is a failed check, reported, and the run is repeated in a correct session.
Because `initCobraToolbox` does not re-initialise a session already initialised from
another checkout, a session MUST NOT be switched between working trees: start a new
one in the target working tree instead. Start-up files that initialise the toolbox
MUST take its root from the working tree MATLAB is started in, never from a fixed
checkout path.

**Check the payload before integrating, not after.** Verify that the integration
introduces no file exceeding the hosting limit of `origin` - GitHub rejects any file
over 100 MB outright.

**Transition.** Features open when this section was adopted (2026-12-18) keep their
branches: `20261216-143300-certified-zero-flux`, which by the maintainer's choice also
holds `20261217-190153-lusol-nullspace-accuracy` and the on-hold
`20261217-001148-sparse-conservation-completion`, closes as one branch, and the rule on
one feature per working tree applies from the next feature started.

**What this section does NOT decide.** It governs `develop` of this fork. The
relationship between `master` and `develop`, and when accepted work is offered to
`upstream`, are the maintainer's decisions and are not inferred from this rule.

Rationale (from the variational kinetics repository, where each rule followed an
incident): a branch created from the wrong base was found only at integration;
features accepted with `develop` advanced only locally left the remote stale for days,
so the next feature could not start from the accepted work; a feature developed inside
another's checkout blocked the switch at closeout; a commit deferred "to the end of
the bundle" was never made, leaving nothing to integrate; and a one-command size check
stopped an integration that would have pushed gigabytes of removed binaries. An
integration branch that features do not reliably start from, and return to, is only a
name.

### Implementation Receipt Ledger

Every Spec Kit implementation run — whether performed inline by `/speckit-implement`
or by the agent-assign pipeline's execute step (`/speckit-agent-assign-execute`)
spawning per-task subagents — MUST write one implementation receipt for the run under
the resolved active feature directory at:

```text
<FEATURE_DIR>/agent-runs/<UTC-timestamp>-<short-task-or-run-name>/implementation-receipt.md
```

The directory name `agent-runs/` is agent-neutral. Implementation is not complete
until that receipt exists. When the run delegates tasks to subagents (the agent-assign
pipeline's execute step), one receipt still covers the whole run: its `Diff summary` MUST aggregate
every file changed across all subagents, and its `Final response` section MUST be the
orchestrating command's final user-facing response. The receipt MUST record only the
standard categories:

* Prompt
* Final response
* Diff summary
* Tests
* Unresolved issues

The `Final response` section MUST contain the actual final user-facing agent
completion response — not a paraphrase, compressed summary, or reconstruction. The
receipt MUST exclude live interim progress messages, command-by-command commentary,
and raw full chat transcripts unless the user explicitly requests them. Minimal
redaction is allowed only for secrets, credentials, or personal data, and MUST be
marked. A brief `Other information` section is permitted for concise context that
does not fit the five categories.

## Agent And Review Workflow

Reasoning-focused review and coding-focused implementation are complementary,
regardless of which agent or model performs each role. This workflow is
agent-agnostic: the same expectations apply to Claude, Codex, or any other Spec
Kit-compatible agent, and to human reviewers.

Review SHOULD cover algorithm and model interpretation, solver-status semantics,
interface-compatibility judgement, and diagnostic design, prioritising scientific
correctness, solver compatibility, test coverage, numerical stability, and
performance for large models over stylistic concerns. Implementation agents SHOULD
apply patches, run tests, update files, produce diffs, check syntax, and report
changed files and test outcomes. Implementation agents MUST NOT be asked to make
broad algorithmic or interface changes without a specification stating the intent,
affected execution paths, expected results, and verification plan.

## Governance

This constitution supersedes conflicting local workflow habits, templates, and ad
hoc implementation preferences. The Strict Spec-Driven Development Gate
(Principle VI) has precedence over convenience, speed, and agent initiative.

Amendments require: an update to this file; a Sync Impact Report; review of
dependent Spec Kit templates; and review of any affected runtime guidance or agent
instructions (`CLAUDE.md`, `AGENTS.md`). Feature plans and reviews MUST check
constitution compliance before implementation and again before completion.

Versioning follows semantic versioning:

* MAJOR: incompatible governance changes, principle removals, or redefinitions that
  invalidate existing approved plans;
* MINOR: new principles, new governance sections, or materially expanded compliance
  requirements;
* PATCH: clarifications, wording fixes, or non-semantic refinements.

When a feature conflicts with the constitution, the constitution controls unless the
feature first amends it through this governance process.

**Version**: 1.13.1 | **Ratified**: 2026-07-12 | **Last Amended**: 2026-12-18
