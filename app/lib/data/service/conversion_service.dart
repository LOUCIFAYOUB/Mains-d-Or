import '../../domain/model/marketplace_failure.dart';
import '../../domain/model/profile.dart';
import '../../presentation/auth/auth_cubit.dart';
import 'marketplace_access.dart';

class ConversionService {
  const ConversionService({this.submitConversion});
  final Future<void> Function()? submitConversion;

  Future<void> convert(AuthViewState state, {required bool confirmed}) =>
      marketplaceRequest(() async {
        if (!state.isAuthenticated) throw MarketplaceFailure.unauthenticated;
        if (!confirmed) throw MarketplaceFailure.invalidInput;
        if (state.requiresPasswordUpdate ||
            state.profile?.id != state.user?.id ||
            state.profile?.role != UserRole.client) {
          throw MarketplaceFailure.forbidden;
        }
        final submit = submitConversion;
        if (submit == null) throw MarketplaceFailure.contractRequired;
        await submit();
      });
}
