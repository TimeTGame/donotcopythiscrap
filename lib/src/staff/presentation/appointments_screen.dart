import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/core/network/api_exception.dart';
import 'package:sharix_mobile/src/core/presentation/async_widgets.dart';
import 'package:sharix_mobile/src/staff/data/appointments_repository.dart';
import 'package:sharix_mobile/src/staff/models/appointment.dart';
import 'package:url_launcher/url_launcher.dart';

class StaffAppointmentsScreen extends ConsumerStatefulWidget {
  const StaffAppointmentsScreen({super.key});

  @override
  ConsumerState<StaffAppointmentsScreen> createState() =>
      _StaffAppointmentsScreenState();
}

class _StaffAppointmentsScreenState
    extends ConsumerState<StaffAppointmentsScreen> {
  final _pending = <String>{};

  Future<void> _mark(AppointmentBooking booking, Attendance attendance) async {
    if (!_pending.add(booking.publicId)) return;
    setState(() {});
    try {
      await ref
          .read(appointmentsRepositoryProvider)
          .markAttendance(booking, attendance);
      if (!mounted) return;
      ref.invalidate(staffAppointmentsProvider);
    } catch (error) {
      if (!mounted) return;
      ref.invalidate(staffAppointmentsProvider);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _pending.remove(booking.publicId));
    }
  }

  Future<void> _join(Uri url) async {
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } on PlatformException {
      // The system couldn't hand off the link to a browser or meeting app.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).staffMeetingLinkFailed),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final local = MaterialLocalizations.of(context);
    final meetings = ref.watch(staffAppointmentsProvider);
    final canOpenChecks =
        ref
            .watch(sessionControllerProvider)
            .value
            ?.manifest
            ?.features['verifications'] !=
        false;
    String date(DateTime? value) {
      if (value == null) return '';
      final time = value.toLocal();
      return '${local.formatMediumDate(time)} ${local.formatTimeOfDay(TimeOfDay.fromDateTime(time))}';
    }

    return RefreshIndicator(
      onRefresh: () => ref.refresh(staffAppointmentsProvider.future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.staffMeetings,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          meetings.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error:
                (error, _) =>
                    error is ApiException && error.statusCode == 404
                        ? Text(l10n.staffMeetingsUnavailable)
                        : ErrorPane(
                          error: error,
                          onRetry:
                              () => ref.invalidate(staffAppointmentsProvider),
                        ),
            data:
                (items) =>
                    items.isEmpty
                        ? Text(l10n.staffNoMeetings)
                        : Column(
                          children: [
                            for (final meeting in items)
                              Card(
                                child: ExpansionTile(
                                  key: PageStorageKey(meeting.publicId),
                                  title: Text(meeting.title),
                                  subtitle: Text(
                                    [
                                          date(meeting.start),
                                          _status(meeting.status, l10n),
                                        ]
                                        .where((value) => value.isNotEmpty)
                                        .join(' · '),
                                  ),
                                  childrenPadding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    12,
                                  ),
                                  expandedCrossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    if (meeting.finish != null)
                                      Text(
                                        l10n.staffMeetingUntil(
                                          date(meeting.finish),
                                        ),
                                      ),
                                    if (meeting.place.isNotEmpty)
                                      Text(meeting.place),
                                    if (meeting.instructions.isNotEmpty)
                                      Text(meeting.instructions),
                                    if (meeting.connection case final url?
                                        when url.scheme == 'https' &&
                                            url.host.isNotEmpty &&
                                            url.userInfo.isEmpty)
                                      OutlinedButton.icon(
                                        onPressed: () => _join(url),
                                        icon: const Icon(
                                          Icons.video_call_outlined,
                                        ),
                                        label: Text(l10n.staffJoinMeeting),
                                      ),
                                    for (final (index, booking)
                                        in meeting.bookings.indexed)
                                      ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        title: Text(
                                          booking.ticketId > 0
                                              ? l10n.ticketNumber(
                                                booking.ticketId,
                                              )
                                              : l10n.staffMeetingParticipant(
                                                index + 1,
                                              ),
                                        ),
                                        subtitle: Text(
                                          _status(booking.status, l10n),
                                        ),
                                        onTap:
                                            canOpenChecks &&
                                                    booking.ticketId > 0
                                                ? () => context.push(
                                                  '/staff/checks/${booking.ticketId}',
                                                )
                                                : null,
                                        trailing:
                                            booking.canMarkAttendance
                                                ? PopupMenuButton<Attendance>(
                                                  enabled:
                                                      !_pending.contains(
                                                        booking.publicId,
                                                      ),
                                                  tooltip: l10n.staffAttendance,
                                                  onSelected:
                                                      (result) => _mark(
                                                        booking,
                                                        result,
                                                      ),
                                                  itemBuilder:
                                                      (_) => [
                                                        PopupMenuItem(
                                                          value:
                                                              Attendance
                                                                  .attended,
                                                          child: Text(
                                                            l10n.staffAttended,
                                                          ),
                                                        ),
                                                        PopupMenuItem(
                                                          value:
                                                              Attendance.noShow,
                                                          child: Text(
                                                            l10n.staffNoShow,
                                                          ),
                                                        ),
                                                      ],
                                                )
                                                : null,
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
          ),
        ],
      ),
    );
  }
}

String _status(String code, AppLocalizations l10n) => switch (code) {
  'PLANNED' || 'OPEN' || 'SCHEDULED' => l10n.staffScheduled,
  'BOOKED' => l10n.staffBooked,
  'CANCELLED' => l10n.staffCancelled,
  'COMPLETED' => l10n.staffCompleted,
  'ATTENDED' => l10n.staffAttended,
  'NO_SHOW' => l10n.staffNoShow,
  _ => l10n.staffUnknownStatus,
};
