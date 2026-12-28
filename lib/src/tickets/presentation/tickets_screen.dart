import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/tickets/data/tickets_repository.dart';
import 'package:sharix_mobile/src/tickets/models/ticket_models.dart';
import 'package:sharix_mobile/src/tickets/presentation/ticket_status_label.dart';

class TicketsScreen extends ConsumerStatefulWidget {
  const TicketsScreen({super.key, this.verifications = false});

  final bool verifications;

  @override
  ConsumerState<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends ConsumerState<TicketsScreen> {
  TicketScope _scope = TicketScope.mine;
  final _items = <Ticket>[];
  int? _next = 0;
  bool _loading = false;
  Object? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    if (widget.verifications) _scope = TicketScope.accessible;
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final offset = _next;
    if (!mounted || _loading || offset == null) return;
    final generation = _generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await ref
          .read(ticketsRepositoryProvider)
          .list(_scope, offset);
      if (!mounted || generation != _generation) return;
      setState(() {
        final seen = _items.map((ticket) => ticket.id).toSet();
        _items.addAll(
          page.items.where(
            (ticket) =>
                (!widget.verifications || ticket.verification.specialized) &&
                seen.add(ticket.id),
          ),
        );
        _next = page.nextOffset;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _reload([TicketScope? scope]) async {
    setState(() {
      _generation++;
      _scope = scope ?? _scope;
      _items.clear();
      _next = 0;
      _loading = false;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final path = widget.verifications ? '/staff/checks' : '/support/tickets';
    final local = MaterialLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            widget.verifications ? l10n.staffChecks : l10n.supportTickets,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (!widget.verifications)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final scope in TicketScope.values)
                    ChoiceChip(
                      label: Text(switch (scope) {
                        TicketScope.mine => l10n.ticketMine,
                        TicketScope.created => l10n.ticketCreatedByMe,
                        TicketScope.accessible => l10n.ticketAccessible,
                      }),
                      selected: scope == _scope,
                      onSelected: (_) {
                        if (scope != _scope) _reload(scope);
                      },
                    ),
                ],
              ),
            ),
          for (final ticket in _items)
            Card(
              child: ListTile(
                title: Text(ticket.title),
                subtitle: Text(
                  [
                    ticketStatusLabel(ticket.status, ticket.statusLabel, l10n),
                    if (ticket.dueDate case final due?)
                      l10n.ticketDue(local.formatMediumDate(due.toLocal())),
                  ].where((value) => value.isNotEmpty).join(' · '),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await context.push<void>('$path/${ticket.id}');
                  if (mounted) await _reload();
                },
              ),
            ),
          if (_loading) const Center(child: CircularProgressIndicator()),
          if (_error case final error?) ErrorPane(error: error, onRetry: _load),
          if (!_loading && _error == null && _items.isEmpty && _next == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                widget.verifications ? l10n.staffNoChecks : l10n.ticketEmpty,
              ),
            ),
          if (!_loading && _error == null && _next != null)
            OutlinedButton(onPressed: _load, child: Text(l10n.ticketLoadMore)),
        ],
      ),
    );
  }
}
