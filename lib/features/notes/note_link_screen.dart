import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/models.dart';
import '../../core/localization/generated/app_localizations.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_state.dart';
import 'note_providers.dart';

/// Resolves a `hashtag://note/<uuid>` deep link to the local integer id.
class NoteLinkScreen extends ConsumerStatefulWidget {
  const NoteLinkScreen({super.key, required this.uuid});

  final String uuid;

  @override
  ConsumerState<NoteLinkScreen> createState() => _NoteLinkScreenState();
}

class _NoteLinkScreenState extends ConsumerState<NoteLinkScreen> {
  bool _redirecting = false;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<Note?> noteAsync = ref.watch(
      noteByUuidProvider(widget.uuid),
    );
    return noteAsync.when(
      loading: () =>
          const Scaffold(body: LoadingState(message: 'Opening linked note…')),
      error: (Object error, StackTrace stack) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(
          message: 'The linked note could not be opened.',
          onRetry: () => ref.invalidate(noteByUuidProvider(widget.uuid)),
        ),
      ),
      data: (Note? note) {
        if (note == null) {
          return Scaffold(
            appBar: AppBar(),
            body: EmptyState(
              icon: Icons.link_off_rounded,
              title: 'Link not found',
              message:
                  'This link points to a note that is no longer on this device.',
              action: FilledButton(
                onPressed: () => context.go('/home'),
                child: Text(l10n.homeAllNotes),
              ),
            ),
          );
        }
        if (!_redirecting) {
          _redirecting = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              context.replace('/note/${note.id}');
            }
          });
        }
        return const Scaffold(body: LoadingState(message: 'Opening note…'));
      },
    );
  }
}
