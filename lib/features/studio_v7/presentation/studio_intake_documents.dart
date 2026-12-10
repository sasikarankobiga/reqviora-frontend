part of 'studio_intake.dart';

extension _IntakePart1 on _StudioIntakePageState {
  Future<void> upload(StudioController c) async {
    if (busy || c.draft.approved) return;
    final originalDraft = c.draft;
    final generation = authSession.generation;
    final projectId = widget.projectId;

    bool currentOperation() =>
        mounted &&
        authSession.generation == generation &&
        widget.projectId == projectId &&
        identical(c.draft, originalDraft);
    _refreshIntake(() => busy = true);
    try {
      final file = await ref.read(sourcePickerProvider).pick();
      if (file == null ||
          !mounted ||
          !currentOperation() ||
          !identical(c.draft, originalDraft) ||
          c.draft.approved) {
        return;
      }
      if (!isLocalDemo) {
        if (c.draft.sourceNames.contains(file.name)) {
          _refreshIntake(
            () =>
                notice = uiText(
                  context,
                  'This filename is already listed. Rename the new file or remove the existing draft reference first.',
                  'இந்தக் கோப்புப் பெயர் ஏற்கனவே உள்ளது. புதிய கோப்பின் பெயரை மாற்றவும் அல்லது பழைய வரைவுக் குறிப்பை நீக்கவும்.',
                ),
          );
          return;
        }
        final consent = await confirmAction(
          context,
          uiText(context, 'Process document?', 'ஆவணத்தைச் செயலாக்கவா?'),
          uiText(
            context,
            'The document will be uploaded to the project backend for local text extraction.',
            'உரையைப் பிரித்தெடுக்க ஆவணம் திட்டத்தின் பின்தளத்தில் பதிவேற்றப்படும்.',
          ),
        );
        if (!consent ||
            !mounted ||
            !currentOperation() ||
            !identical(c.draft, originalDraft) ||
            c.draft.approved) {
          return;
        }
        final repository = StudioInputRepository(ref.read(apiClientProvider));
        final receipt = await repository.uploadDocumentReceipt(widget.projectId, file);
        if (!mounted ||
            !currentOperation() ||
            !identical(c.draft, originalDraft) ||
            c.draft.approved ||
            c.draft.sourceNames.contains(file.name)) {
          return;
        }
        c.change(() {
          c.draft.documentIds[file.name] = receipt.id;
          final reference = receipt.referenceId;
          if (reference != null) {
            c.draft.documentReferences[file.name] = reference;
          } else {
            c.draft.documentReferences.remove(file.name);
          }
          c.draft.sourceNames.add(file.name);
        });
        await parseDocument(c, file.name);
        return;
      }
      final text = extractStudioSource(file);
      if (!mounted) return;
      c.change(() {
        if (!c.draft.sourceNames.contains(file.name)) {
          c.draft.sourceNames.add(file.name);
        }
        if (text != null) {
          c.draft.sourceTexts[file.name] = text.substring(
            0,
            text.length.clamp(0, 50000).toInt(),
          );
        }
      });
      _refreshIntake(
        () =>
            notice =
                text == null
                    ? uiText(
                      context,
                      'PDF attached. Local PDF text extraction is unavailable; use Add extracted text before analysis.',
                      'PDF இணைக்கப்பட்டது. உள்ளூர் PDF உரைப் பிரித்தெடுத்தல் கிடைக்கவில்லை. பகுப்பாய்வுக்கு முன் உரையைச் சேர்க்கவும்.',
                    )
                    : uiText(
                      context,
                      'Document text extracted. Review or edit before analysis.',
                      'ஆவண உரை பிரித்தெடுக்கப்பட்டது. பகுப்பாய்வுக்கு முன் சரிபார்க்கவும் அல்லது திருத்தவும்.',
                    ),
      );
    } catch (failure) {
      if (currentOperation()) {
        final unavailable = documentUploadAvailabilityMessage(failure);
        _refreshIntake(
          () =>
              notice = unavailable == null
                  ? uiText(
                    context,
                    'Upload failed. Check the document and try again.',
                    'பதிவேற்றம் தோல்வியடைந்தது. ஆவணத்தை சரிபார்த்து மீண்டும் முயலவும்.',
                  )
                  : localizedLabel(context, unavailable),
        );
      }
    } finally {
      if (mounted) _refreshIntake(() => busy = false);
    }
  }

  Future<void> parseDocument(
    StudioController c,
    String name, {
    bool useOcr = false,
  }) async {
    final originalDraft = c.draft;
    final generation = authSession.generation;
    final projectId = widget.projectId;

    bool currentOperation() =>
        mounted &&
        authSession.generation == generation &&
        widget.projectId == projectId &&
        identical(c.draft, originalDraft);
    final originalText = originalDraft.sourceTexts[name];
    final id = originalDraft.documentIds[name];
    if (id == null || originalDraft.approved || c.saving || (useOcr && busy)) {
      return;
    }
    _refreshIntake(() => busy = true);
    try {
      if (useOcr) {
        final confirmed = await confirmAction(
          context,
          uiText(
            context,
            'Use external OCR?',
            'வெளிப்புற OCR சேவையைப் பயன்படுத்தவா?',
          ),
          uiText(
            context,
            'The PDF will be sent to the configured OCR provider for text extraction.',
            'உரையைப் பிரித்தெடுக்க PDF கோப்பு அமைக்கப்பட்ட OCR சேவைக்கு அனுப்பப்படும்.',
          ),
        );
        if (!mounted ||
            !confirmed ||
            !currentOperation() ||
            !identical(c.draft, originalDraft) ||
            c.draft.approved ||
            c.draft.documentIds[name] != id ||
            c.draft.sourceTexts[name] != originalText) {
          return;
        }
      }

      final text = await StudioInputRepository(
        ref.read(apiClientProvider),
      ).parseDocument(widget.projectId, id, useOcr: useOcr);
      if (!mounted ||
          !currentOperation() ||
          !identical(c.draft, originalDraft) ||
          c.draft.approved ||
          c.draft.documentIds[name] != id ||
          c.draft.sourceTexts[name] != originalText) {
        return;
      }
      if (text.isNotEmpty) {
        c.change(() => c.draft.sourceTexts[name] = text);
      }
      _refreshIntake(
        () =>
            notice =
                text.isEmpty
                    ? uiText(
                      context,
                      'The server returned no text. OCR may be required.',
                      'பின்தளத்திலிருந்து உரை கிடைக்கவில்லை. OCR தேவைப்படலாம்.',
                    )
                    : uiText(
                      context,
                      'Server text is ready to review.',
                      'பின்தள உரை மதிப்பாய்வுக்குத் தயாராக உள்ளது.',
                    ),
      );
    } catch (e) {
      if (currentOperation() &&
          !originalDraft.approved &&
          originalDraft.documentIds[name] == id &&
          originalDraft.sourceTexts[name] == originalText) {
        final unavailable = documentExtractionAvailabilityMessage(e);
        _refreshIntake(
          () =>
              notice = unavailable == null
                  ? uiText(
                    context,
                    isExternalAiConsentError(e)
                        ? externalAiConsentMessage
                        : 'Document is uploaded, but extraction failed. Try again.',
                    'ஆவணம் பதிவேற்றப்பட்டது. ஆனால் உரையைப் பிரித்தெடுக்க முடியவில்லை. மீண்டும் முயலவும்.',
                  )
                  : localizedLabel(context, unavailable),
        );
      }
    } finally {
      if (mounted) _refreshIntake(() => busy = false);
    }
  }
}
