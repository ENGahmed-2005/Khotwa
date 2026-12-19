import 'dart:convert';

import 'app_state.dart';
import 'auth_state.dart';
import 'secure_local_store.dart';

/// Contextual drafts share the existing encrypted account store and its
/// account-deletion/revocation path; they never enter the sync outbox.
class WorkflowDraftStore implements LocalStore {
  const WorkflowDraftStore(this.auth, this.state, this.key);

  final AuthState auth;
  final AppState state;
  final String key;

  void _check() {
    if (!state.active ||
        auth.records != state ||
        auth.ownerId != state.ownerId) {
      throw StateError('حساب المسودة غير مطابق.');
    }
  }

  @override
  Future<String?> read() async {
    _check();
    final saved = state.draftFor(key);
    return saved == null ? null : jsonEncode(saved);
  }

  @override
  Future<void> write(String value) {
    _check();
    return state.saveDraft(
      key,
      Map<String, dynamic>.from(jsonDecode(value) as Map),
    );
  }

  @override
  Future<void> clear() {
    _check();
    return state.clearDraft(key);
  }
}
