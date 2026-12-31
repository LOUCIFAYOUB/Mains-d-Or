import 'profile.dart';

/// Signed URLs are transient and must never be persisted in the profile.
class AccountSummary {
  const AccountSummary(this.profile, this.avatar);
  final Profile profile;
  final Uri? avatar;
}
