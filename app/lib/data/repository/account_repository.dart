import '../../domain/model/account_summary.dart';
import '../../domain/model/marketplace_failure.dart';
import '../../domain/model/marketplace_images.dart';
import '../service/profile_service.dart';
import '../service/reviewed_contract.dart';
import '../service/marketplace_access.dart';

class AccountRepository {
  AccountRepository(this.contract);
  final ReviewedContract contract;

  Future<AccountSummary> read() => userRequest(contract.client, (uid) async {
    if (uid != contract.account) throw MarketplaceFailure.unauthenticated;
    final profile = requireRow(
      await ProfileService(contract.client).getCurrentProfile(),
    );
    if (profile.id != uid) throw MarketplaceFailure.unauthenticated;
    final url = contract.enabled.contains(Capability.avatar)
        ? await contract.avatar()
        : null;
    return AccountSummary(profile, url);
  });

  Future<void> rename(String value) => contract.rename(value);
  Future<void> replaceAvatar(ImageFile? file) async {
    await contract.changeAvatar(file);
  }
}
