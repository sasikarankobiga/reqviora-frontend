part of 'ai_extraction_panel.dart';

extension _ExtractionView on _AiExtractionPanelState {
  Widget reviewControls(Map<String, dynamic> candidate) {
    final id = candidate['id'].toString();
    final review = serverReviews[id];

    if (review == null) return const SizedBox.shrink();

    final status = statusLabel(review['status']);

    final canDecide = status == 'Suggested' || status == 'Deferred';

    final canEdit = canDecide || status == 'Confirmed';

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (canDecide)
          FilledButton(
            onPressed: blocked ? null : () => submitDecision(id, 'accept'),
            child: const LocalizedUiText('Accept requirement'),
          ),
        if (canEdit)
          OutlinedButton(
            onPressed: blocked ? null : () => editReview(candidate),
            child: const LocalizedUiText('Edit requirement'),
          ),
        if (canDecide)
          OutlinedButton(
            onPressed: blocked ? null : () => submitDecision(id, 'reject'),
            child: const LocalizedUiText('Reject requirement'),
          ),
        OutlinedButton.icon(
          onPressed: busy ? null : () => openClarifications(requirementId: id),
          icon: const Icon(Icons.question_answer_outlined),
          label: const LocalizedUiText('Clarifications'),
        ),
        if (status == 'Suggested')
          OutlinedButton(
            onPressed: blocked ? null : () => submitDecision(id, 'defer'),
            child: const LocalizedUiText('Defer requirement'),
          ),
      ],
    );
  }

  String statusLabel(dynamic status) {
    return switch (status?.toString().toLowerCase()) {
      '0' || 'suggested' => 'Suggested',
      '1' || 'confirmed' => 'Confirmed',
      '2' || 'rejected' => 'Rejected',
      '3' || 'deferred' => 'Deferred',
      _ => 'Unknown',
    };
  }

  Widget _buildExtraction(BuildContext context) {
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LocalizedSectionTitle(
            'AI Requirements Extraction',
            subtitle:
                'Extract suggestions from saved sources using the server AI provider.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('English'),
                selected: language == 'en',
                onSelected:
                    blocked
                        ? null
                        : (_) => _refreshExtraction(() => language = 'en'),
              ),
              ChoiceChip(
                label: const Text('Tamil'),
                selected: language == 'ta',
                onSelected:
                    blocked
                        ? null
                        : (_) => _refreshExtraction(() => language = 'ta'),
              ),
            ],
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: consent,
            onChanged:
                blocked
                    ? null
                    : (value) =>
                        _refreshExtraction(() => consent = value ?? false),
            title: const LocalizedUiText(
              'I consent to AI processing of saved sources',
            ),
            subtitle: Text(uiText(
              context,
              'Selected project source text is sent to the configured server AI service.',
              'தேர்ந்தெடுத்த திட்ட மூல உரை கட்டமைக்கப்பட்ட AI சேவைக்கு அனுப்பப்படும்.',
            )),
          ),
          ExternalAiPolicyButton(disabled: busy),
          OutlinedButton.icon(
            onPressed: busy ? null : () => openClarifications(),
            icon: const Icon(Icons.sync),
            label: const LocalizedUiText('Clarifications & Blueprint sync'),
          ),
          Text(uiText(context, '${sources.length} text sources available',
              '${sources.length} உரை மூலங்கள் உள்ளன')),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: blocked || !consent || sources.isEmpty ? null : extract,
            icon: const Icon(Icons.auto_awesome_outlined),
            label: const LocalizedUiText('Extract with AI'),
          ),
          OutlinedButton.icon(
            onPressed: blocked || candidates.isEmpty ? null : recoverReviews,
            icon: const Icon(Icons.refresh),
            label: const LocalizedUiText('Recover saved server reviews'),
          ),
          if (busy) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (error != null) ...[
            const SizedBox(height: 12),
            Semantics(liveRegion: true, child: InlineError(_extractionNotice(context, error!))),
          ],
          if (message != null) ...[
            const SizedBox(height: 12),
            Semantics(liveRegion: true, child: Text(_extractionNotice(context, message!))),
          ],
          for (final candidate in candidates) ...[
            const Divider(height: 24),
            Text(
              (serverReviews[candidate['id'].toString()]?['title'] ??
                      candidate['title'] ??
                      'Requirement')
                  .toString(),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              (serverReviews[candidate['id'].toString()]?['description'] ??
                      candidate['description'] ??
                      '')
                  .toString(),
            ),
            const SizedBox(height: 6),
            Text(uiText(context,
              'AI confidence: ${candidate['confidence'] ?? 'Unknown'}',
              'AI நம்பிக்கை அளவு: ${candidate['confidence'] ?? 'தெரியவில்லை'}')),
            const SizedBox(height: 8),
            reviewControls(candidate),
            if (candidate['evidence'] is List)
              for (final item in candidate['evidence'] as List)
                if (item is Map)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      uiText(context, 'Evidence: ${item['sourceId']} - ${item['quote']}',
                        'ஆதாரம்: ${item['sourceId']} - ${item['quote']}'),
                    ),
                  ),
            const SizedBox(height: 8),
            Text(
              serverReviews.containsKey(candidate['id'].toString())
                  ? uiText(context,
                      'Server status: ${statusLabel(serverReviews[candidate['id'].toString()]?['status'])}',
                      'சேவையக நிலை: ${_tamilReviewStatus(statusLabel(serverReviews[candidate['id'].toString()]?['status']))}')
                  : uiText(context, 'Not staged on server', 'சேவையக மதிப்பாய்வு இன்னும் ஏற்றப்படவில்லை'),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed:
                      blocked ||
                              serverReviews.containsKey(
                                candidate['id'].toString(),
                              )
                          ? null
                          : () => stage(candidate),
                  child: const LocalizedUiText('Load server review'),
                ),
                OutlinedButton(
                  onPressed:
                      blocked
                          ? null
                          : () => refreshReview(candidate['id'].toString()),
                  child: const LocalizedUiText('Refresh server status'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

String _tamilReviewStatus(String status) => switch (status.toLowerCase()) {
  'suggested' => 'பரிந்துரைக்கப்பட்டது',
  'confirmed' => 'உறுதிப்படுத்தப்பட்டது',
  'rejected' => 'நிராகரிக்கப்பட்டது',
  'deferred' => 'ஒத்திவைக்கப்பட்டது',
  _ => 'தெரியவில்லை',
};

String _extractionNotice(BuildContext context, String message) {
  if (Localizations.maybeLocaleOf(context)?.languageCode != 'ta') return message;
  const translations = {
    externalAiConsentMessage:
        'தற்போதைய வெளிப்புற AI கொள்கையை மதிப்பாய்வு செய்து ஏற்றுக்கொண்ட பின் மீண்டும் முயற்சிக்கவும்.',
    'AI quota or rate limit reached. Try again later.':
        'AI பயன்பாட்டு வரம்பு எட்டப்பட்டது. பின்னர் மீண்டும் முயற்சிக்கவும்.',
    'The AI provider is unavailable or awaiting approval.':
        'AI வழங்குநர் கிடைக்கவில்லை அல்லது அனுமதிக்காகக் காத்திருக்கிறார்.',
    'You do not have permission for this operation.':
        'இந்தச் செயலுக்கு உங்களுக்கு அனுமதி இல்லை.',
    'The server reported a conflict. Refresh and review the current state.':
        'சேவையகத்தில் முரண்பாடு ஏற்பட்டுள்ளது. புதுப்பித்து தற்போதைய நிலையை மதிப்பாய்வு செய்யவும்.',
    'Your session is unavailable. Please sign in again.':
        'உங்கள் அமர்வு கிடைக்கவில்லை. மீண்டும் உள்நுழையவும்.',
    'Candidate ID is missing.': 'பரிந்துரையின் அடையாளம் இல்லை.',
    'Server review status loaded.': 'சேவையக மதிப்பாய்வு நிலை ஏற்றப்பட்டது.',
    'Server review status refreshed.': 'சேவையக மதிப்பாய்வு நிலை புதுப்பிக்கப்பட்டது.',
    'Refresh the server review before continuing.':
        'தொடரும் முன் சேவையக மதிப்பாய்வைப் புதுப்பிக்கவும்.',
    'Edit saved. Explicitly accept the revised requirement.':
        'திருத்தம் சேமிக்கப்பட்டது. திருத்திய தேவையைத் தனியாக ஏற்றுக்கொள்ளவும்.',
    'Requirement title is required.': 'தேவையின் தலைப்பு அவசியம்.',
    'Select or shorten sources to at most 100000 characters.':
        'மூலங்களைத் தேர்ந்தெடுக்கவும் அல்லது 100000 எழுத்துகளுக்குள் குறைக்கவும்.',
  };
  final received = RegExp(r'^(\d+) AI suggestions received\. Human review required\.$')
      .firstMatch(message);
  if (received != null) {
    return '${received.group(1)} AI பரிந்துரைகள் பெறப்பட்டன. மனித மதிப்பாய்வு அவசியம்.';
  }
  final recovery = RegExp(r'^Recovered (\d+) of (\d+) server reviews\.$')
      .firstMatch(message);
  if (recovery != null) {
    return '${recovery.group(2)} சேவையக மதிப்பாய்வுகளில் ${recovery.group(1)} மீட்கப்பட்டன.';
  }
  const prefix = 'Server decision recorded: ';
  if (message.startsWith(prefix)) {
    return 'சேவையக முடிவு பதிவு செய்யப்பட்டது: ${_tamilReviewStatus(message.substring(prefix.length))}';
  }
  return translations[message] ?? localizedLabel(context, message);
}
