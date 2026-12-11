import '../models/enums.dart';

String? authRedirect({
  required String location,
  required bool isLoading,
  required bool isSignedIn,
  required bool hasProfileError,
  required UserRole? role,
}) {
  final path = Uri.parse(location).path;
  const publicRoutes = {
    '/',
    '/onboarding',
    '/login',
    '/create-account',
    '/verify-email',
  };

  if (isLoading || hasProfileError) {
    return path == '/account' ? null : '/account';
  }
  if (!isSignedIn) return publicRoutes.contains(path) ? null : '/login';
  if (role == null) return path == '/choose-role' ? null : '/choose-role';

  final ownPrefix = role == UserRole.elder ? '/elder' : '/caregiver';
  final otherPrefix = role == UserRole.elder ? '/caregiver' : '/elder';
  if (publicRoutes.contains(path) ||
      path == '/choose-role' ||
      path == '/account' ||
      path == otherPrefix ||
      path.startsWith('$otherPrefix/')) {
    return '$ownPrefix/home';
  }
  return null;
}
