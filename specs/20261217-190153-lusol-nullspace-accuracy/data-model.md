# Data Model: Accurate LUSOL nullspace

- **S** (m × n, sparse): input matrix; the nullspace is of S (S·Z = 0).
- **Z** (n × (n − rank), sparse): returned basis. Unchanged meaning.
- **rankS** (scalar): unchanged.
- **residual** (scalar, new output 3): max over columns j of max|S·Z(:,j)| / max|Z(:,j)|; 0 when Z is empty.
- **param** (struct, new optional input 3):
  - `tol` (default 1e-9): relative residual above which retries start and, after them, the warning or error.
  - `onInaccurate` ('warning' default | 'error').
  - `nzinit` (default: the storage rule): override of LUSOL's initial storage for the first attempt (testing and tuning).
- **Attempt sequence** (state): 1 default pivoting with the storage rule → 2 storage ×10 → 3 TRP, Ltol1 1.5. Stop at the first attempt within `tol`; else keep the attempt with the smallest residual and warn or error.
