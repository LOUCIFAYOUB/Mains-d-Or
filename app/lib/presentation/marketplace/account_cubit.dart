import '../../data/repository/account_repository.dart';
import '../../domain/model/account_summary.dart';
import '../../domain/model/marketplace_images.dart';
import '../auth/auth_cubit.dart';
import 'marketplace_cubit.dart';

class AccountCubit extends MarketplaceCubit<AccountSummary> {
  AccountCubit(this.repository, this.auth) : super(repository.read, auth: auth);
  final AccountRepository repository;
  final AuthCubit auth;
  Future<void> rename(String name) => submit(() async {
    await repository.rename(name);
    await auth.refreshProfile();
  });
  Future<void> replaceAvatar(ImageFile file) =>
      submit(() => repository.replaceAvatar(file));
  Future<void> clearAvatar() => submit(() => repository.replaceAvatar(null));
}
