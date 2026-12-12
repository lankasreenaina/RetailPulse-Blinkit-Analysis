# Privacy, Ownership & GitHub Readiness Checklist — RetailPulse

**Audit Date:** 2026-12-12  
**Target Directory:** `RetailPulse/`

---

## 1. Ownership & Privacy Verification

- [x] **Original archive preserved untouched:** `Blinkit-Analysis-main.zip` and `_original_reference/` remain unmodified outside `RetailPulse/`.
- [x] **No personal paths or usernames in tracked code/docs:** Replaced previous-owner paths and local `:setvar RepoRoot` path in `sql/01_database_setup.sql` with a generic placeholder (`C:\path\to\RetailPulse`).
- [x] **SSMS & IDE caches excluded:** `.gitignore` excludes `.vs/`, `*.wsuo`, `*.suo`, `*.user`, `*.vsidx`, `*.sqlite`, `.vscode/`, `.idea/`, `.venv/`, and `__pycache__/`.
- [x] **Local audit & private study docs excluded:** `.gitignore` excludes `learning/`, `docs/PROJECT_AUDIT.md`, and `reports/FINAL_INTEGRATION_AUDIT.md` while keeping them intact locally.
- [x] **Legacy screenshots & `.pptm` excluded:** None of the legacy screenshots, `.pptm`, `.pdf`, or legacy `.pbix`/`.pbit` files exist inside `RetailPulse/`.
- [x] **Dataset provenance, licensing & CSV exclusion:** Dataset attribution (`Swapnajeet A` / public Blinkit-BigMart tutorial dataset) is documented in `docs/DATA_DICTIONARY.md`, `README.md`, and `LICENSE` (`RetailPulse contributors`, MIT covering original code/docs only). Raw and processed CSVs (`data/raw/*.csv`, `data/processed/*.csv`) are kept locally and excluded from public GitHub via `.gitignore`.
- [x] **Clean independent repository history:** Initialized directly in `RetailPulse/` on `main` without carrying legacy commit history.

---

## 2. Optional Future Enhancements
1. **Power BI Screenshots:** Export PNG images of `RetailPulse.pbix` Page 1 and Page 2 into `assets/` and link them in `README.md`.
