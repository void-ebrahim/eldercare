/// Public client configuration. Data access is enforced by database RLS.
/// A secret/service_role key must never be placed here or in the application.
class SupabaseConfig {
  SupabaseConfig._();

  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://wpxgggpntbeywxjlhpmg.supabase.co',
  );
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_Nk8kHeJuZKMkVGXpUBIQfA_yooag6dh',
  );
  static const emailRedirectTo = String.fromEnvironment(
    'SUPABASE_EMAIL_REDIRECT_TO',
    defaultValue:
        'https://wpxgggpntbeywxjlhpmg.supabase.co/functions/v1/email-confirmed',
  );
}
