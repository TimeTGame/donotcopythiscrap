/// Shared mobile UI and transport for sibling ShariX applications.
library;

export 'generated/l10n/app_localizations.dart' show AppLocalizations;
export 'src/app/theme.dart' show buildTheme;
export 'src/auth/data/auth_repository.dart' show AuthRepository;
export 'src/auth/data/session_controller.dart'
    show SessionController, SessionSnapshot, sessionControllerProvider;
export 'src/config/build_profile.dart' show BuildProfile;
export 'src/core/models/mobile_models.dart'
    show MobileBootstrap, MobileManifest;
export 'src/core/network/api_client.dart' show ApiClient;
export 'src/core/network/api_exception.dart' show ApiException;
export 'src/core/providers/base_providers.dart' show apiClientProvider;
export 'src/core/storage/secure_storage.dart' show SecureAppStorage;
export 'src/orders/data/orders_repository.dart' show OrdersRepository;
export 'src/staff/presentation/appointments_screen.dart'
    show StaffAppointmentsScreen;
export 'src/staff/presentation/staff_screen.dart' show StaffScreen;
export 'src/tickets/presentation/ticket_detail_screen.dart'
    show TicketDetailScreen;
export 'src/tickets/presentation/tickets_screen.dart' show TicketsScreen;
