part of 'studio_intake.dart';

extension _IntakePart5 on _StudioIntakePageState {
  List<Widget> _voiceFields(
    BuildContext context,
    StudioController c,
    StudioDraft d,
    bool editable,
  ) => [
    heading(
      uiText(context, 'Voice input', 'குரல் உள்ளீடு'),
      subtitle: uiText(
        context,
        'Record and play back audio, or use supported browser dictation.',
        'ஒலியைப் பதிவு செய்து இயக்கவும் அல்லது ஆதரிக்கப்படும் குரல் உள்ளீட்டைப் பயன்படுத்தவும்.',
      ),
    ),
    const SizedBox(height: 10),
    DropdownButtonFormField<String>(
      initialValue: language,
      items: [
        DropdownMenuItem(
          value: 'en-US',
          child: Text(uiText(context, 'English', 'ஆங்கிலம்')),
        ),
        DropdownMenuItem(
          value: 'ta-LK',
          child: Text(uiText(context, 'Tamil', 'தமிழ்')),
        ),
      ],
      onChanged:
          !editable || busy || recording || dictating || voiceBusy
              ? null
              : (v) => _refreshIntake(() => language = v!),
    ),
    const SizedBox(height: 12),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          key: const ValueKey('studio-upload-audio'),
          onPressed:
              !editable || busy || recording || dictating || voiceBusy
                  ? null
                  : () => _selectAudio(c),
          icon: const Icon(Icons.upload_file),
          label: Text(
            uiText(context, 'Upload audio', 'ஒலிக்கோப்பைப் பதிவேற்று'),
          ),
        ),
        FilledButton.icon(
          onPressed:
              voiceBusy || dictating || (!recording && (!editable || busy))
                  ? null
                  : record,
          icon: Icon(recording ? Icons.stop : Icons.mic),
          label: Text(
            recording
                ? uiText(context, 'Stop recording', 'பதிவை நிறுத்து')
                : uiText(context, 'Record audio', 'ஒலியைப் பதிவு செய்'),
          ),
        ),
        if (recording)
          OutlinedButton.icon(
            onPressed:
                voiceBusy
                    ? null
                    : () {
                      if (paused) {
                        recorder.resume();
                      } else {
                        recorder.pause();
                      }
                      _refreshIntake(() => paused = !paused);
                    },
            icon: Icon(paused ? Icons.play_arrow : Icons.pause),
            label: Text(
              paused
                  ? uiText(context, 'Resume', 'தொடர்')
                  : uiText(context, 'Pause', 'இடைநிறுத்து'),
            ),
          ),
        if (recording)
          OutlinedButton.icon(
            onPressed: voiceBusy ? null : cancelRecording,
            icon: const Icon(Icons.close),
            label: Text(
              uiText(context, 'Cancel recording', 'ஒலிப்பதிவை ரத்து செய்'),
            ),
          ),
        if (audio != null)
          OutlinedButton.icon(
            onPressed:
                recording || voiceBusy || dictating || busy
                    ? null
                    : () => _playSelectedAudio(c),
            icon: const Icon(Icons.play_arrow),
            label: Text(uiText(context, 'Play recording', 'பதிவை இயக்கு')),
          ),
        OutlinedButton.icon(
          onPressed:
              !editable ||
                      busy ||
                      voiceBusy ||
                      recording ||
                      d.voiceTranscriptId != null
                  ? null
                  : () => dictate(c),
          icon: const Icon(Icons.record_voice_over),
          label: Text(
            dictating
                ? uiText(context, 'Stop dictation', 'குரல் உள்ளீட்டை நிறுத்து')
                : uiText(context, 'Dictate', 'குரல் உள்ளீடு'),
          ),
        ),
      ],
    ),
    const SizedBox(height: 12),
    TextField(
      controller: voice,
      enabled: editable && !busy && !d.voiceTranscriptReviewed,
      maxLines: 5,
      decoration: InputDecoration(
        labelText: uiText(
          context,
          'Editable transcript',
          'திருத்தக்கூடிய குரல் உரை',
        ),
      ),
      onChanged: (v) => c.change(() => d.voiceTranscript = v),
    ),
    if (d.voiceTranscriptId != null)
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (d.voiceTranscriptReviewed)
            Text(
              uiText(
                context,
                'Reviewed transcript',
                'மதிப்பாய்வு செய்த குரல் உரை',
              ),
            )
          else
            FilledButton(
              onPressed:
                  editable &&
                          !busy &&
                          !dictating &&
                          !recording &&
                          !voiceBusy &&
                          d.voiceTranscript.trim().isNotEmpty
                      ? () => confirmVoiceTranscript(c)
                      : null,
              child: Text(
                uiText(context, 'Confirm transcript', 'குரல் உரையை உறுதிசெய்'),
              ),
            ),
          TextButton(
            onPressed:
                !editable || busy || recording || voiceBusy
                    ? null
                    : () {
                      c.change(() {
                        d.voiceTranscript = '';
                        d.voiceTranscriptId = null;
                        d.voiceTranscriptReviewed = false;
                      });
                      voice.clear();
                    },
            child: Text(
              uiText(context, 'Remove transcript', 'குரல் உரையை நீக்கு'),
            ),
          ),
        ],
      ),
    Text(
      uiText(
        context,
        'Audio is temporary. Dictation depends on browser and language support.',
        'ஒலிப்பதிவு தற்காலிகமானது. குரல் உள்ளீடு உலாவி மற்றும் மொழி ஆதரவைப் பொறுத்தது.',
      ),
      style: const TextStyle(color: muted, fontSize: 11),
    ),
  ];
}
