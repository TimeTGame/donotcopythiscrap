import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';
import 'package:sharix_mobile/src/tickets/data/tickets_repository.dart';
import 'package:sharix_mobile/src/tickets/models/ticket_models.dart';
import 'package:sharix_mobile/src/tickets/presentation/ticket_status_label.dart';
import 'package:share_plus/share_plus.dart';

final _detailProvider = FutureProvider.autoDispose.family<Ticket, int>(
  (ref, id) => ref.watch(ticketsRepositoryProvider).detail(id),
);

class TicketDetailScreen extends ConsumerStatefulWidget {
  const TicketDetailScreen({super.key, required this.ticketId});
  final int ticketId;

  @override
  ConsumerState<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends ConsumerState<TicketDetailScreen> {
  final _comment = TextEditingController();
  bool _busy = false;
  int _refetch = 0;
  Object? _actionError;

  int get id => widget.ticketId;
  TicketsRepository get _repo => ref.read(ticketsRepositoryProvider);

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    if (!mounted) return;
    setState(() => _refetch++);
    return ref.refresh(_detailProvider(id).future).then((_) {});
  }

  Future<void> _write(Future<void> Function() operation) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      await operation();
      if (mounted) await _reload();
    } catch (error) {
      if (!mounted) return;
      setState(() => _actionError = error);
      ref.invalidate(_detailProvider(id));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _postComment() => _write(() async {
    final body = _comment.text.trim();
    if (body.isEmpty) return;
    await _repo.comment(id, body);
    if (mounted) _comment.clear();
  });

  Future<void> _attach() => _write(() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Attachments',
          extensions: ['pdf', 'png', 'jpg', 'gif', 'txt', 'csv', 'zip', 'json'],
          mimeTypes: [
            'application/pdf',
            'image/png',
            'image/jpeg',
            'image/gif',
            'text/plain',
            'text/csv',
            'application/zip',
            'application/json',
          ],
          uniformTypeIdentifiers: [
            'com.adobe.pdf',
            'public.png',
            'public.jpeg',
            'com.compuserve.gif',
            'public.plain-text',
            'public.comma-separated-values-text',
            'public.zip-archive',
            'public.json',
          ],
        ),
      ],
    );
    if (file == null || !mounted) return;
    if (await file.length() > TicketsRepository.maxUploadSize) {
      if (mounted)
        throw StateError(AppLocalizations.of(context).ticketFileTooLarge);
      return;
    }
    await _repo.attach(id, file.name, await file.readAsBytes());
  });

  Future<void> _open(TicketAttachment attachment) async {
    final l10n = AppLocalizations.of(context);
    final anchor = context.findRenderObject() as RenderBox?;
    final origin =
        anchor == null ? null : anchor.localToGlobal(Offset.zero) & anchor.size;
    try {
      final data = Uint8List.fromList(
        await _repo.attachmentBytes(id, attachment.id),
      );
      if (!mounted) return;
      if (attachment.isImage) {
        await showDialog<void>(
          context: context,
          builder:
              (context) => Dialog(
                child: InteractiveViewer(
                  child: Image.memory(data, semanticLabel: attachment.name),
                ),
              ),
        );
        return;
      }
      final basename = attachment.name.split(RegExp(r'[/\\]')).last;
      final filename =
          basename.isEmpty || basename == '.' || basename == '..'
              ? 'attachment-${attachment.id}'
              : basename;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(data, name: filename)],
          fileNameOverrides: [filename],
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _actionError = l10n.ticketFileOpenFailed);
      }
    }
  }

  Future<void> _remove(TicketAttachment attachment) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(l10n.ticketRemoveFile),
            content: Text(attachment.name),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(
                  MaterialLocalizations.of(context).cancelButtonLabel,
                ),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.ticketRemoveFile),
              ),
            ],
          ),
    );
    if (confirmed == true && mounted)
      await _write(() => _repo.remove(id, attachment.id));
  }

  Future<void> _transition(Ticket ticket, TicketStatusOption option) async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => _TransitionDialog(ticket: ticket, option: option),
    );
    if (mounted && result != null)
      await _write(() => _repo.transition(id, option, result));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(_detailProvider(id));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error:
          (error, _) => ErrorPane(
            error: error,
            onRetry: () => ref.invalidate(_detailProvider(id)),
          ),
      data:
          (ticket) => RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  l10n.ticketNumber(id),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                Text(
                  ticket.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (ticket.statusLabel.isNotEmpty)
                  Text(
                    ticketStatusLabel(ticket.status, ticket.statusLabel, l10n),
                  ),
                if (ticket.dueDate case final date?)
                  Text(
                    l10n.ticketDue(
                      MaterialLocalizations.of(
                        context,
                      ).formatMediumDate(date.toLocal()),
                    ),
                  ),
                if (ticket.note.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: SelectableText(ticket.note),
                  ),
                if (ticket.verification.specialized)
                  _VerificationSummary(ticket.verification),
                if (ticket.availableStatuses.isNotEmpty)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in ticket.availableStatuses)
                        OutlinedButton(
                          onPressed:
                              _busy ? null : () => _transition(ticket, option),
                          child: Text(
                            ticketStatusLabel(option.code, option.label, l10n),
                          ),
                        ),
                    ],
                  ),
                if (_actionError case final error?) ErrorPane(error: error),
                if (_busy) const LinearProgressIndicator(),
                _TicketSection<TicketAttachment>(
                  key: ValueKey((id, 'files', _refetch)),
                  title: l10n.ticketAttachments,
                  load: (offset) => _repo.attachments(id, offset),
                  trailing: IconButton(
                    tooltip: l10n.ticketAttach,
                    onPressed: _busy ? null : _attach,
                    icon: const Icon(Icons.attach_file),
                  ),
                  buildItem:
                      (item) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.description_outlined),
                        title: Text(item.name),
                        subtitle:
                            !item.isImage ? Text(l10n.ticketOpenFile) : null,
                        onTap: () => _open(item),
                        trailing:
                            item.canRemove
                                ? IconButton(
                                  tooltip: l10n.ticketRemoveFile,
                                  onPressed: _busy ? null : () => _remove(item),
                                  icon: const Icon(Icons.delete_outline),
                                )
                                : null,
                      ),
                ),
                _TicketSection<TicketMessage>(
                  key: ValueKey((id, 'comments', _refetch)),
                  title: l10n.ticketComments,
                  load: (offset) => _repo.discussion(id, offset, events: false),
                  buildItem: _message,
                ),
                TextField(
                  controller: _comment,
                  onChanged: (_) => setState(() {}),
                  minLines: 1,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: l10n.ticketWriteComment,
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed:
                        _busy || _comment.text.trim().isEmpty
                            ? null
                            : _postComment,
                    child: Text(l10n.ticketSend),
                  ),
                ),
                _TicketSection<TicketMessage>(
                  key: ValueKey((id, 'history', _refetch)),
                  title: l10n.ticketHistory,
                  load: (offset) => _repo.discussion(id, offset, events: true),
                  buildItem: _message,
                ),
              ],
            ),
          ),
    );
  }

  Widget _message(TicketMessage item) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(item.body),
    subtitle:
        item.createdAt == null
            ? null
            : Text(
              MaterialLocalizations.of(
                context,
              ).formatMediumDate(item.createdAt!.toLocal()),
            ),
  );
}

class _TicketSection<T> extends StatefulWidget {
  const _TicketSection({
    super.key,
    required this.title,
    required this.load,
    required this.buildItem,
    this.trailing,
  });
  final String title;
  final Future<TicketPage<T>> Function(int) load;
  final Widget Function(T) buildItem;
  final Widget? trailing;

  @override
  State<_TicketSection<T>> createState() => _TicketSectionState<T>();
}

class _TicketSectionState<T> extends State<_TicketSection<T>> {
  final _items = <T>[];
  int? _next = 0;
  bool _busy = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final offset = _next;
    if (!mounted || offset == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final page = await widget.load(offset);
      if (!mounted) return;
      setState(() {
        _items.addAll(page.items);
        _next = page.nextOffset;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (widget.trailing case final trailing?) trailing,
              ],
            ),
            for (final item in _items) widget.buildItem(item),
            if (_busy) const LinearProgressIndicator(),
            if (_error case final error?)
              ErrorPane(error: error, onRetry: _load),
            if (!_busy && _error == null && _items.isEmpty && _next == null)
              Text(l10n.ticketSectionEmpty),
            if (!_busy && _error == null && _next != null)
              TextButton(onPressed: _load, child: Text(l10n.ticketLoadMore)),
          ],
        ),
      ),
    );
  }
}

class _VerificationSummary extends StatelessWidget {
  const _VerificationSummary(this.verification);
  final TicketVerification verification;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = verification.result;
    final comment = jsonString(result['comment']);
    final score = jsonString(result['score_value']);
    final max = jsonString(result['score_max']);
    final percent = jsonString(result['score_percent']);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.ticketVerificationResult,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (comment.isNotEmpty) Text(comment),
            if (score.isNotEmpty)
              Text(
                '${l10n.ticketScore}: $score${max.isNotEmpty ? ' / $max' : ''}',
              ),
            if (percent.isNotEmpty) Text(l10n.ticketScorePercent(percent)),
            if (result.isEmpty) Text(l10n.ticketNoVerificationResult),
          ],
        ),
      ),
    );
  }
}

class _TransitionDialog extends StatefulWidget {
  const _TransitionDialog({required this.ticket, required this.option});
  final Ticket ticket;
  final TicketStatusOption option;

  @override
  State<_TransitionDialog> createState() => _TransitionDialogState();
}

class _TransitionDialogState extends State<_TransitionDialog> {
  final _form = GlobalKey<FormState>();
  final _comment = TextEditingController();
  final _score = TextEditingController();
  final _max = TextEditingController();
  final _percent = TextEditingController();

  @override
  void dispose() {
    for (final field in [_comment, _score, _max, _percent]) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final takesResult = widget.ticket.verification.takesResult(
      widget.option.code,
    );
    final takesScore = takesResult && widget.ticket.verification.acceptsScore;
    final status = ticketStatusLabel(
      widget.option.code,
      widget.option.label,
      l10n,
    );
    return AlertDialog(
      title: Text(l10n.ticketChangeStatus),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(status),
              if (takesResult)
                TextFormField(
                  controller: _comment,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: l10n.ticketVerificationComment,
                  ),
                ),
              if (takesScore) ...[
                _scoreInput(_score, l10n.ticketScore, l10n),
                _scoreInput(_max, l10n.ticketMaxScore, l10n),
                _scoreInput(_percent, l10n.ticketPercent, l10n, maximum: 100),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            Navigator.pop(context, <String, String>{
              if (takesResult && _comment.text.trim().isNotEmpty)
                'verification-comment': _comment.text.trim(),
              if (takesScore && _score.text.trim().isNotEmpty)
                'verification-score-value': _number(_score.text),
              if (takesScore && _max.text.trim().isNotEmpty)
                'verification-score-max': _number(_max.text),
              if (takesScore && _percent.text.trim().isNotEmpty)
                'verification-score-percent': _number(_percent.text),
            });
          },
          child: Text(l10n.ticketApplyStatus),
        ),
      ],
    );
  }

  Widget _scoreInput(
    TextEditingController field,
    String label,
    AppLocalizations l10n, {
    double? maximum,
  }) => TextFormField(
    controller: field,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label),
    validator: (value) {
      final entered = _number(value ?? '');
      if (entered.isEmpty) return null;
      final number = double.tryParse(entered);
      if (number == null || !number.isFinite || number < 0) {
        return l10n.ticketScoreInvalid;
      }
      return maximum != null && number > maximum
          ? l10n.ticketPercentInvalid
          : null;
    },
  );
}

String _number(String value) => value.trim().replaceAll(',', '.');
