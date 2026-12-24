# Feature: iGEMRNA CSV regression fixtures and output cleanup

**Status:** approved; explicit /speckit-implement invocation, 2026-12-24 22:08 UTC. **Base:** upstream develop 0e632c9c52196c2c06d3429b298f1dca4f7ce8f1.

## Motivation
Follow up on merged PR #1991 and Ronan Fleming's 2025-02-06 request: convert committed binary test fixtures to CSV and clean generated files. Fix the documented output path separator defect in filterNonFluxReactions and corresponding absolute-path output-directory handling in the three post-processing functions. Do not change public spreadsheet inputs/outputs, algorithms, GPR evaluation, FVA, GUI, or model data.

## Requirements
- FR-001: use shared plain-text CSV inputs and frozen reference CSVs derived from exact upstream fixture data; all legacy fixture hashes verified before removal.
- FR-002: compare freshly produced output (not a stored output workbook) with frozen references, preserving exact identifiers, text, NaN and numerical tolerance 1e-8; keep 2026 edge cases including target All, missing flux columns and common-reaction sets.
- FR-003: all generated legacy XLS files must be transient inside a unique, verified tempdir child. Restore pwd and MATLAB path and clean on normal completion and deliberate exception. Do not write to the user's existing COBRA installation.
- FR-004: preserve public function signatures and Excel result format. Fix only path construction in calculateFluxShifts, filterNonFluxReactions, filterRateLimittingReactions.
- FR-005: tests use standard COBRA Tier 1 headers, prepareTest() without solver dependency, assert and justified floating tolerance; retain original author credits. No network or GUI in tests.
- FR-006: delete only exact verified obsolete binary test fixtures in three named test directories; leave tutorial documentation and other public data untouched.
- FR-007: run standalone tests and official selective harness; report every failure/skip separately. CI must run relevant selection on upstream develop. Do not claim full toolbox suite passed unless verified.

## Acceptance
Three regression outputs (3993x17 flux shifts, 50x13 non-flux, 408x13 rate-limiting) agree with reference; original path bug produces a failing new regression, patched version passes; cleanup success/failure verified; standard harness discovers three tests and name-conflict test; no unexpected tracked or untracked generated files. No publication or PR before review of tested diff.
