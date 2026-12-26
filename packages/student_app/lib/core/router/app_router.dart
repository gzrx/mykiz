import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_core/shared_core.dart';

import '../../features/auth/application/auth_provider.dart';
import '../../features/auth/presentation/change_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/accommodation/presentation/accommodation_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/bookings/presentation/booking_detail_screen.dart';
import '../../features/bookings/presentation/bookings_screen.dart';
import '../../features/bookings/presentation/facility_availability_screen.dart';
import '../../features/complaints/presentation/complaint_detail_screen.dart';
import '../../features/complaints/presentation/complaint_edit_screen.dart';
import '../../features/complaints/presentation/complaint_submit_screen.dart';
import '../../features/complaints/presentation/complaints_list_screen.dart';
import '../../features/announcements/presentation/announcement_detail_screen.dart';
import '../../features/announcements/presentation/announcements_list_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/directory/presentation/directory_grid_screen.dart';
import '../../features/directory/presentation/place_detail_screen.dart';
import '../../features/emergency/presentation/emergency_screen.dart';
import '../refresh/route_observer.dart';

/// Application route paths.
abstract final class AppRoutes {
  static const String login = '/login';
  static const String register = '/register';
  static const String dashboard = '/dashboard';
  static const String profile = '/profile';
  static const String announcements = '/announcements';
  static const String announcementDetail = '/announcements/:id';
  static const String complaints = '/complaints';
  static const String complaintDetail = '/complaints/:id';
  static const String complaintSubmit = '/complaints/new';

  /// Path to the edit screen for a given complaint id.
  static String complaintEditPath(String id) => '/complaints/$id/edit';
  static const String accommodation = '/accommodation';
  static const String bookings = '/bookings';
  static const String directory = '/directory';
  static const String emergency = '/emergency';
}

/// Pure function implementing the router redirect truth table.
///
/// Returns the redirect path (or null for no redirect) given the current
/// [status] and the [currentRoute] the user is attempting to visit.
String? computeRedirect(AuthStatus status, String currentRoute) {
  if (status == AuthStatus.unknown) return null; // bootstrapping: show splash

  final isAuthenticated = status == AuthStatus.authenticated;
  final isOnLogin = currentRoute == AppRoutes.login;
  // Public routes reachable while unauthenticated.
  final isOnPublic = isOnLogin || currentRoute == AppRoutes.register;

  // `loading` (login in flight) is NOT authenticated. It must still be gated
  // like `unauthenticated`: the router is rebuilt on every auth-state change
  // and resets to its initialLocation (/dashboard), so treating `loading` as a
  // pass-through would build the dashboard before the token is set. Its module
  // tiles then fire authenticated requests without a token, caching 401s in
  // long-lived providers (announcements/accommodation). Redirect to /login
  // instead; the login screen already reflects the in-flight state.
  if (!isAuthenticated && !isOnPublic) return AppRoutes.login;
  if (isAuthenticated && isOnPublic) return AppRoutes.dashboard;

  return null;
}

/// GoRouter configuration provider with auth redirect guard.
final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: AppRoutes.dashboard,
    observers: [appRouteObserver],
    redirect: (context, state) =>
        computeRedirect(authState.status, state.matchedLocation),
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
        routes: [
          GoRoute(
            path: 'edit',
            builder: (context, state) => const EditProfileScreen(),
          ),
          GoRoute(
            path: 'change-password',
            builder: (context, state) => const ChangePasswordScreen(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.announcements,
        builder: (context, state) => const AnnouncementsListScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return AnnouncementDetailScreen(announcementId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.accommodation,
        builder: (context, state) => const AccommodationScreen(),
      ),
      GoRoute(
        path: AppRoutes.emergency,
        builder: (context, state) => const EmergencyScreen(),
      ),
      GoRoute(
        path: AppRoutes.directory,
        builder: (context, state) => const DirectoryGridScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) =>
                PlaceDetailScreen(placeId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.bookings,
        builder: (context, state) => const BookingsScreen(),
        routes: [
          GoRoute(
            path: 'facility/:id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return FacilityAvailabilityScreen(facilityId: id);
            },
          ),
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return BookingDetailScreen(bookingId: id);
            },
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.complaints,
        builder: (context, state) => const ComplaintsListScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (context, state) => const ComplaintSubmitScreen(),
          ),
          GoRoute(
            path: ':id',
            builder: (context, state) {
              final id = state.pathParameters['id']!;
              return ComplaintDetailScreen(complaintId: id);
            },
            routes: [
              GoRoute(
                path: 'edit',
                builder: (context, state) {
                  final complaint = state.extra! as Complaint;
                  return ComplaintEditScreen(complaint: complaint);
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
