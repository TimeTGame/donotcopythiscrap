import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations.dart';
import 'package:sharix_mobile/generated/l10n/app_localizations_en.dart';
import 'package:sharix_mobile/src/app/menu_policy.dart';
import 'package:sharix_mobile/src/auth/data/session_controller.dart';
import 'package:sharix_mobile/src/config/build_profile.dart';
import 'package:sharix_mobile/src/core/models/mobile_models.dart';
import 'package:sharix_mobile/src/core/network/api_client.dart';
import 'package:sharix_mobile/src/core/storage/secure_storage.dart';
import 'package:sharix_mobile/src/staff/data/appointments_repository.dart';
import 'package:sharix_mobile/src/staff/models/appointment.dart';
import 'package:sharix_mobile/src/staff/presentation/appointments_screen.dart';
import 'package:sharix_mobile/src/tickets/data/tickets_repository.dart';
import 'package:sharix_mobile/src/tickets/models/ticket_models.dart';
import 'package:sharix_mobile/src/tickets/presentation/ticket_detail_screen.dart';

void main() {
  final l10n = AppLocalizationsEn();

  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('staff and tickets build flags are independent of XMPP and roles', () {
    final customer = _bootstrap(['METASERVICE-CLIENT']);
    final staff = _bootstrap([
      'METASERVICE-SUPPORT',
      'METASERVICE-CLIENT',
      'provider',
    ]);
    final unified = _profile('unified');
    expect(_paths(unified, customer), contains('/support'));
    expect(_paths(unified, customer), isNot(contains('/staff')));
    expect(
      _paths(unified, staff),
      containsAll(['/staff', '/support', '/order/new', '/orders/available']),
    );

    final staffOnly = _paths(_profile('staff', tickets: false), staff);
    expect(staffOnly, contains('/staff'));
    for (final path in [
      '/support',
      '/order/new',
      '/orders/available',
      '/provider',
    ]) {
      expect(staffOnly, isNot(contains(path)));
    }
    final providerAndStaff = _paths(_profile('provider'), staff);
    expect(providerAndStaff, containsAll(['/staff', '/orders/available']));
    expect(providerAndStaff, isNot(contains('/order/new')));
    expect(
      _paths(_profile('unified', staff: false), staff),
      isNot(contains('/staff')),
    );
    expect(
      _paths(unified, _bootstrap(staff.user.groups, staffMode: false)),
      isNot(contains('/staff')),
    );
    expect(
      _paths(unified, _bootstrap(customer.user.groups, staffMode: true)),
      contains('/staff'),
    );

    final disabled = MobileManifest.fromJson({
      'features': {'tickets': false, 'staff': false},
    });
    expect(_paths(unified, staff, disabled), isNot(contains('/staff')));
    expect(_paths(unified, staff, disabled), isNot(contains('/support')));
  });

  test('order-owned and read-only tickets have no generic transitions', () {
    final data = {
      'id': 701,
      'available_statuses': [
        [141, 'DONE'],
      ],
    };
    expect(Ticket.fromJson(data).availableStatuses.single.code, 141);
    expect(
      Ticket.fromJson({
        ...data,
        'management_via_order': true,
      }).availableStatuses,
      isEmpty,
    );
    expect(
      Ticket.fromJson({...data, 'available_statuses': []}).availableStatuses,
      isEmpty,
    );
  });

  test(
    'ticket documents are downloaded with the current app session',
    () async {
      final client = _client(mockApi: false);
      await SecureAppStorage().writeApiToken('test-session');
      client.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            expect(
              request.uri.path,
              '/tickets/api/v1/user/701/attachments/8/download/',
            );
            expect(request.headers['Authorization'], 'Token test-session');
            expect(request.responseType, ResponseType.bytes);
            handler.resolve(
              Response<List<int>>(
                requestOptions: request,
                statusCode: 200,
                data: [37, 80, 68, 70],
              ),
            );
          },
        ),
      );
      final repository = TicketsRepository(client);
      expect(await repository.attachmentBytes(701, 8), [37, 80, 68, 70]);
    },
  );

  testWidgets('verification uses allowed transition and reloads saved result', (
    tester,
  ) async {
    final repository = TicketsRepository(_client());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [ticketsRepositoryProvider.overrideWithValue(repository)],
        child: _app(const TicketDetailScreen(ticketId: 701)),
      ),
    );
    await tester.pumpAndSettle();
    final done = find.widgetWithText(OutlinedButton, l10n.ticketStatusDone);
    expect(done, findsOneWidget);
    await tester.tap(done);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, l10n.ticketVerificationComment),
      'Reviewed on mobile',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, l10n.ticketScore),
      '7,5',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, l10n.ticketMaxScore),
      '10',
    );
    final apply = find.widgetWithText(FilledButton, l10n.ticketApplyStatus);
    final percent = find.widgetWithText(TextFormField, l10n.ticketPercent);
    await tester.ensureVisible(percent);
    await tester.enterText(percent, '110');
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(find.text(l10n.ticketPercentInvalid), findsOneWidget);
    await tester.enterText(percent, '75');
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(find.text('Reviewed on mobile'), findsOneWidget);
    expect(find.text('${l10n.ticketScore}: 7.5 / 10'), findsOneWidget);
    expect(find.text(l10n.ticketScorePercent('75')), findsOneWidget);
    expect(done, findsNothing);
  });

  testWidgets('meeting uses server attendance action and updates status', (
    tester,
  ) async {
    final repository = AppointmentsRepository(_client());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appointmentsRepositoryProvider.overrideWithValue(repository),
          sessionControllerProvider.overrideWith(_TestSession.new),
        ],
        child: _app(const StaffAppointmentsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ExpansionTile));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(l10n.staffAttendance));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.staffAttended));
    await tester.pumpAndSettle();
    expect(find.byTooltip(l10n.staffAttendance), findsNothing);
    expect(find.text(l10n.staffAttended), findsOneWidget);

    await tester.runAsync(() async {
      final booking = (await repository.responsible()).single.bookings.single;
      expect(booking.status, 'ATTENDED');
      await expectLater(
        repository.markAttendance(booking, Attendance.noShow),
        throwsArgumentError,
      );
    });
  });
}

class _TestSession extends SessionController {
  @override
  Future<SessionSnapshot> build() async =>
      const SessionSnapshot.unauthenticated();
}

Widget _app(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('en'),
  home: Scaffold(body: child),
);

ApiClient _client({bool mockApi = true}) => ApiClient(
  profile: BuildProfile.fromMap({
    'backend': {'base_url': 'https://example.test'},
    'development': {'mock_api': mockApi},
  }),
  storage: SecureAppStorage(),
);

BuildProfile _profile(
  String topology, {
  bool tickets = true,
  bool staff = true,
}) => BuildProfile.fromMap({
  'application': {'topology': topology},
  'features': {
    'customer': true,
    'provider': true,
    'tickets': tickets,
    'staff': staff,
  },
  'xmpp': {'enabled': false},
});

MobileBootstrap _bootstrap(List<String> groups, {bool? staffMode}) =>
    MobileBootstrap.fromJson({
      'user': {'id': 1, 'groups': groups},
      'roles': groups,
      'scopes': ['client_current', 'provider_available'],
      'capabilities': {if (staffMode != null) 'staff_mode': staffMode},
    });

Set<String> _paths(
  BuildProfile profile,
  MobileBootstrap user, [
  MobileManifest? manifest,
]) =>
    buildDestinations(
      profile,
      user,
      AppLocalizationsEn(),
      manifest,
    ).map((item) => item.path).toSet();
