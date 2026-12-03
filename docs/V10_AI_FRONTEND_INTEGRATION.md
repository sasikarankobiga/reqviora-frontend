# V10 AI integration

Frontend contract target: backend 077bbd36fe55b1ed537b0e2b711a2d321bdd2a62 (successful CI 47045472855). The later backend merge a6a249e4 retains these controller routes but failed its Debug/Release build in CI 47047054677. Repair and reconcile backend before live use.

- Existing Idea & Sources review persists source text, extracts and reviews requirement candidates. Builder suggestions now use POST /api/ai/jobs/builder-assist with projectId, consent and an idempotency key, followed by status polling and cancellation. All suggestions require human review; roles, navigation and next-step suggestions remain notes for manual design review. Accepted edits are saved through normal Studio draft persistence.
- Step 7 Google Stitch uses confirmed server requirements and selected screens/features/theme as prompt context. Uses project-scoped generate, regenerate, retrieve, import-preview and import routes. Provider credentials never enter Flutter. Saved design references are opaque. The preview displays semantic components, not original provider screenshots or HTML. Styling, coordinates, assets and custom interactions are not imported. Imported screens need user review, feature assignment and navigation.
- Import first saves current edits, then sends the resulting concurrency token to the append-only server import endpoint. No automatic generation retry on timeouts. Errors do not generate simulated success.
- Provider buttons require an authenticated, loaded, editable server draft. Local demo remains manual. No global theme changes.
- Explicit per-request consent is required. Versioned policy acceptance and reconciliation of the merged backend's parallel Stitch routes remain release gates; do not bypass them.
- Live verification requires authorized Gemini and Stitch configuration, test accounts, trusted HTTPS, and approved consent. Mock contracts are not live-provider evidence.
- Durable job observation resumes within the open AI panel; closing it does not cancel the server job. Cross-reload job recovery remains a follow-up.
