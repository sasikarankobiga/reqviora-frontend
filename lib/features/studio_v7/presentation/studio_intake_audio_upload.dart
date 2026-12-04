part of 'studio_intake.dart';

extension _IntakeAudioUpload on _StudioIntakePageState {
  Future<void> _selectAudio(StudioController c) async {
    if (busy ||
        voiceBusy ||
        recording ||
        dictating ||
        c.draft.approved ||
        c.saving) {
      return;
    }

    final draft = c.draft;
    final generation = authSession.generation;
    final projectId = widget.projectId;

    bool current() =>
        mounted &&
        widget.projectId == projectId &&
        authSession.generation == generation &&
        identical(studioFor(projectId), c) &&
        identical(c.draft, draft) &&
        !draft.approved &&
        !c.saving;

    _refreshIntake(() => voiceBusy = true);

    try {
      final file = await audio_picker.pickAudioFile();

      if (!mounted || !current() || file == null) return;

      final extension = file.name.split('.').last.toLowerCase();

      if (!const ['wav', 'mp3', 'm4a', 'mp4', 'webm'].contains(extension) ||
          file.bytes.isEmpty ||
          file.bytes.length > 25000000) {
        throw const FormatException('Unsupported audio file or invalid size.');
      }

      var duration = '';
      final seconds = await showDialog<int>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              title: Text(uiText(ctx, 'Audio duration', 'ஒலிப்பதிவு கால அளவு')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(file.name),
                  Text(
                    uiText(
                      ctx,
                      'Enter the actual audio duration in seconds (1–1800).',
                      'உண்மையான ஒலிப்பதிவு காலத்தை வினாடிகளில் உள்ளிடவும் (1–1800).',
                    ),
                  ),
                  TextFormField(
                    keyboardType: TextInputType.number,
                    onChanged: (value) => duration = value,
                    decoration: InputDecoration(
                      labelText: uiText(ctx, 'Seconds', 'வினாடிகள்'),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(uiText(ctx, 'Cancel', 'ரத்து செய்')),
                ),
                FilledButton(
                  onPressed: () {
                    final value = int.tryParse(duration.trim());
                    if (value != null && value >= 1 && value <= 1800) {
                      Navigator.pop(ctx, value);
                    }
                  },
                  child: Text(uiText(ctx, 'Confirm', 'உறுதிப்படுத்து')),
                ),
              ],
            ),
      );

      if (!current() || seconds == null) return;

      recorder.stopPlayback();

      final selected = RecordedAudio(
        bytes: file.bytes,
        durationSeconds: seconds,
        filename: file.name,
      );

      _refreshIntake(() {
        audio = selected;
        notice = uiText(
          context,
          'Audio selected. Use server transcription to process it.',
          'ஒலிக்கோப்பு தேர்ந்தெடுக்கப்பட்டது. உரையாக மாற்ற பின்தள சேவையைப் பயன்படுத்தவும்.',
        );
      });
    } catch (_) {
      if (current()) {
        _refreshIntake(
          () =>
              notice = uiText(
                context,
                'Unable to select audio. Check the file format and size.',
                'ஒலிக்கோப்பைத் தேர்ந்தெடுக்க முடியவில்லை. வடிவத்தையும் அளவையும் சரிபார்க்கவும்.',
              ),
        );
      }
    } finally {
      if (mounted) {
        _refreshIntake(() => voiceBusy = false);
      }
    }
  }
}
