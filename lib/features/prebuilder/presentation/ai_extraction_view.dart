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
            subtitle: const Text(
              'Selected project source text is sent to the configured server AI service.',
            ),
          ),
          ExternalAiPolicyButton(disabled: busy),
          OutlinedButton.icon(
            onPressed: busy ? null : () => openClarifications(),
            icon: const Icon(Icons.sync),
            label: const LocalizedUiText('Clarifications & Blueprint sync'),
          ),
          Text('${sources.length} text sources available'),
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
            Semantics(liveRegion: true, child: InlineError(error!)),
          ],
          if (message != null) ...[
            const SizedBox(height: 12),
            Semantics(liveRegion: true, child: Text(message!)),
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
            Text('AI confidence: ${candidate['confidence'] ?? 'Unknown'}'),
            const SizedBox(height: 8),
            reviewControls(candidate),
            if (candidate['evidence'] is List)
              for (final item in candidate['evidence'] as List)
                if (item is Map)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Evidence: ${item['sourceId']} - ${item['quote']}',
                    ),
                  ),
            const SizedBox(height: 8),
            Text(
              serverReviews.containsKey(candidate['id'].toString())
                  ? 'Server status: ${statusLabel(serverReviews[candidate['id'].toString()]?['status'])}'
                  : 'Not staged on server',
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
