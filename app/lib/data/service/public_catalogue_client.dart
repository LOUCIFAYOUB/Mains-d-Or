import 'package:supabase_flutter/supabase_flutter.dart';

/// A separate public data client with no persisted Auth session.
SupabaseClient createPublicCatalogueClient(String url, String publishableKey) =>
    SupabaseClient(
      url,
      publishableKey,
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      accessToken: () async => null,
    );
