# REQVIORA V10 — locked corrections implementation candidate

Base: REQVIORA_Flutter_V9_Reference_Product_Frontend.zip. This is a frontend-only source upgrade. V9 account handling, project storage, branding and existing backend code paths remain. No database reset, repository push or merge. No new package dependencies.

## Change-by-change
| Change | Source implementation | Runtime limitations |
|---|---|---|
| 01 | Typing, recording/pause/resume/playback, optional consented browser dictation (English/Tamil), editable transcript, document picker and editable extracted source text. TXT and DOCX extraction; progress dialog follows local preparation milestones and saves context, audience and suggested screens. | Actual AI/provider analysis and automatic PDF extraction are not available in frontend-only mode. PDF requires pasted extracted text; uploaded binary is not retained locally. Browser dictation is browser/service/locale dependent; audio is temporary. No claim of AI completion. |
| 02 | Step 1 full width, no side preview. | Not browser verified. |
| 03 | Step 2 screen selection without side preview. | Not browser verified. |
| 03A | Step 2 feature editing without side preview. | Not browser verified. |
| 03B | Full-width Screens & Features Summary, no AI prompt on summary. Earlier screen/feature prompt retained. | Not browser verified. |
| 04 | Shared visual canvas: draggable frame headers, component-to-screen route creation, measured source anchors (fallback frame edge when unavailable), route label editing/deletion, pan/zoom/fit/fullscreen/minimap, undo/redo and persisted positions. | Not a full Stitch engine; screen layouts are template-based, and exact anchor positioning depends on rendered/visible component. Runtime testing needed. |
| 05 | Project-only RGB color editing for primary/accent/background/surface/text/border; solid/linear gradient and angle. Fixed preview at desktop widths. | No radial gradient. Narrow layouts stack preview for readability. |
| 06 | All 12 packs have View and Use, component gallery modal, individual style picker, saved per-pack overrides. Layout spacing and health retained. | Styles use the existing renderer; not every component/pack combination has a unique visual implementation. |
| 07 | Screen-specific non-navigation rules, edit/delete and duplicate prevention, relevant local suggestions, preview states and transient popup/toast/loading/validation/visibility/disabled simulations. | Simulations only, not real customer operations. |
| 08 | Step 7 full canvas with draggable screen frames and shared routes; no side preview. | Layer reorder and contextual editing, not unrestricted pixel-level Figma/Stitch editor. |
| 08A | Persistent Properties, AI assistant and prompt panels removed. Contextual element editing dialog retains existing essential controls. | Existing backend AI infrastructure is retained, not newly connected. |
| 09 | Step 8 full-width review, validation, local snapshot and draft export, no preview panel. | Server approval and sharing remain backend dependent. |

## Verification actually performed
- Compared extracted source against original V9 archive; changed files listed separately.
- Static delimiter scanning for Studio Dart files and new Studio tests: passed (not a Dart parser or compiler).
- Relative import path checks for changed Dart files: passed.
- Node syntax checks on browser recording and dictation JavaScript: passed.
- Mocked browser speech recognition lifecycle and callback test: passed (`node scripts/test_studio_dictation.cjs`).
- Added focused Flutter tests for draft serialization, route conflicts, layout seed and TXT/PDF boundary. Adjusted older maximize test for intentional preview controls removal.
- Flutter SDK/Dart CLI not installed in this environment; network DNS lookup failed for SDK distribution. Actual Dart formatting, Flutter analyzer, regression suite, Chrome runtime, microphone and release compilation **NOT RUN**. Run VERIFY_V10_WINDOWS.bat. This is not a verified production build.

## Run
Extract in a new folder. Use RUN_V10_WINDOWS.bat or `flutter pub get` then `flutter run -d chrome --web-port 5311`. No backend or demo flag needed. Use the same browser origin and account to access existing local records. A different port/browser/profile may show different local storage; do not clear browser storage. If port occupied, stop previous Flutter process or use another port for a fresh preview. Ensure sufficient disk space for Flutter temporary/build files.
