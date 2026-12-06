import 'package:reqviora_frontend/l10n/language_settings.dart';
import 'package:flutter/material.dart';
import '../../../core/auth/auth_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/widgets.dart';
import 'clarification_dialog.dart';
import '../../../core/network/api_client.dart';
import '../../privacy/data/external_ai_policy_repository.dart';
import '../../privacy/presentation/external_ai_policy_dialog.dart';
import '../../workspace/application/workspace_providers.dart';
import '../../workspace/domain/workspace.dart';

part 'ai_extraction_view.dart';
part 'ai_extraction_operations.dart';
part 'ai_extraction_review.dart';

class AiExtractionPanel extends ConsumerStatefulWidget {
  const AiExtractionPanel({
    super.key,
    required this.workspace,
    this.disabled = false,
  });

  final Workspace workspace;
  final bool disabled;

  @override
  ConsumerState<AiExtractionPanel> createState() => _AiExtractionPanelState();
}

class _AiExtractionPanelState extends ConsumerState<AiExtractionPanel> {
  String language = 'en';
  int _sessionGeneration = authSession.generation;
  bool consent = false;
  bool busy = false;
  String? error;
  String? message;

  List<Map<String, dynamic>> candidates = [];
  final Map<String, Map<String, dynamic>> serverReviews = {};

  List<Map<String, dynamic>> get sources =>
      widget.workspace.items('sources').where((source) {
        return source['superseded'] != true &&
            (source['id'] ?? '').toString().isNotEmpty &&
            (source['text'] ?? '').toString().trim().isNotEmpty;
      }).toList();

  bool get blocked => busy || widget.disabled;

  String describeError(Object failure) {
    if (isExternalAiConsentError(failure)) return externalAiConsentMessage;
    if (failure is ApiException && failure.statusCode == 429) {
      return 'AI quota or rate limit reached. Try again later.';
    }
    if (failure is ApiException) {
      if (failure.statusCode == 503) {
        return 'The AI provider is unavailable or awaiting approval.';
      }
      if (failure.statusCode == 403) {
        return 'You do not have permission for this operation.';
      }
      if (failure.statusCode == 409) {
        return 'The server reported a conflict. Refresh and review the current state.';
      }
      if (failure.statusCode == 401) {
        return 'Your session is unavailable. Please sign in again.';
      }
    }
    return failure.toString();
  }

  @override
  void initState() {
    super.initState();
    candidates = widget.workspace.items('aiCandidates');
  }

  @override
  void didUpdateWidget(AiExtractionPanel oldWidget) {
    super.didUpdateWidget(oldWidget);

    final scopeChanged =
        oldWidget.workspace.projectId != widget.workspace.projectId ||
        _sessionGeneration != authSession.generation;

    if (scopeChanged) {
      _sessionGeneration = authSession.generation;
      consent = false;
      busy = false;
      error = null;
      message = null;
      serverReviews.clear();
      candidates = widget.workspace.items('aiCandidates');
    } else if (!busy &&
        oldWidget.workspace.version != widget.workspace.version) {
      candidates = widget.workspace.items('aiCandidates');
      serverReviews.clear();
    }
  }

  void _refreshExtraction(VoidCallback action) => setState(action);

  @override
  Widget build(BuildContext context) => _buildExtraction(context);
}
