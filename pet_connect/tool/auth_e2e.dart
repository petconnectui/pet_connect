// End-to-end check of PetConnect's login rules against the real Supabase project.
//
//   dart run tool/auth_e2e.dart        (LIVE_LOGIN_CHECK.bat runs it for you)
//
// It creates two throw-away accounts (a pet owner and a provider) with
// "+e2e" emails, then checks: role is set by the login tab, the wrong tab is
// refused by the database, wrong passwords fail, a role can't be changed,
// forgot-email hint, help requests and their privacy (RLS).
// The accounts it creates can be deleted later in Supabase -> Authentication -> Users.
//
// ignore_for_file: avoid_print, depend_on_referenced_packages
import 'dart:io';
import 'dart:math';

import 'package:supabase/supabase.dart';

const url = 'https://yoeudvkckagqdjqdgspe.supabase.co';
const key = 'sb_publishable_lthMNzNKe11Z-_Xjehl39g_EF8ZQUgz';

int passed = 0;
int failed = 0;

void check(String name, bool ok, [Object? detail]) {
  if (ok) {
    passed++;
    print('PASS  $name');
  } else {
    failed++;
    print('FAIL  $name${detail == null ? '' : '  ->  $detail'}');
  }
}

SupabaseClient newClient() => SupabaseClient(
      url,
      key,
      authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit, autoRefreshToken: false),
    );

Future<String> portal(SupabaseClient c, String p) async => (await c.rpc('login_portal', params: {'p_portal': p})) as String;

Future<void> main() async {
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final rnd = Random.secure();
  final password = 'E2e-${List.generate(12, (_) => rnd.nextInt(36).toRadixString(36)).join()}9';
  final ownerEmail = 'petconnect82+e2e.owner.$stamp@gmail.com';
  final providerEmail = 'petconnect82+e2e.provider.$stamp@gmail.com';
  final ownerPhone = '017${(stamp % 100000000).toString().padLeft(8, '0')}';

  print('PetConnect login E2E  ${DateTime.now()}');
  print('Owner test account:    $ownerEmail');
  print('Provider test account: $providerEmail');
  print('');

  final c = newClient();
  try {
    // 1. Register a pet owner from the Pet Owner tab.
    final r1 = await c.auth.signUp(email: ownerEmail, password: password, data: {'name': 'E2E Owner', 'phone': ownerPhone});
    check('owner sign-up returns a session (email confirmation off)', r1.session != null);
    check('new owner account: Pet Owner tab sets role', await portal(c, 'owner') == 'ok');
    final row = await c.from('profiles').select('role').eq('id', c.auth.currentUser!.id).single();
    check('profile role is now owner', row['role'] == 'owner', row);

    // 2. Role cannot be changed afterwards (guard trigger).
    try {
      await c.from('profiles').update({'role': 'provider'}).eq('id', c.auth.currentUser!.id);
      check('owner cannot change own role to provider', false, 'update was allowed');
    } on PostgrestException catch (e) {
      check('owner cannot change own role to provider', true, e.message);
    }
    await c.auth.signOut();

    // 3. Owner logs in through each tab.
    await c.auth.signInWithPassword(email: ownerEmail, password: password);
    check('owner credentials in Pet Owner tab -> ok', await portal(c, 'owner') == 'ok');
    check('owner credentials in Service Provider tab -> refused', await portal(c, 'provider') == 'wrong:owner');
    await c.auth.signOut();

    // 4. Register a provider from the Service Provider tab.
    await c.auth.signUp(email: providerEmail, password: password, data: {'name': 'E2E Provider', 'phone': ''});
    check('new provider account: Service Provider tab sets role', await portal(c, 'provider') == 'ok');
    check('provider credentials in Pet Owner tab -> refused', await portal(c, 'owner') == 'wrong:provider');
    check('provider credentials in Service Provider tab -> ok', await portal(c, 'provider') == 'ok');
    await c.auth.signOut();

    // 5. Wrong password is rejected by Supabase.
    try {
      await c.auth.signInWithPassword(email: ownerEmail, password: '${password}x');
      check('wrong password rejected', false, 'login succeeded');
    } on AuthException catch (e) {
      check('wrong password rejected', e.message.toLowerCase().contains('invalid login'), e.message);
    }

    // 6. login_portal needs a signed-in user and a valid tab name.
    try {
      await portal(c, 'owner');
      check('login_portal refuses signed-out callers', false, 'allowed');
    } on PostgrestException catch (e) {
      check('login_portal refuses signed-out callers', true, e.message);
    }
    await c.auth.signInWithPassword(email: ownerEmail, password: password);
    try {
      await portal(c, 'admin');
      check('login_portal refuses unknown tab names', false, 'allowed');
    } on PostgrestException catch (e) {
      check('login_portal refuses unknown tab names', true, e.message);
    }
    await c.auth.signOut();

    // 7. Forgot email: masked hint by phone; never the full address.
    final hint = await c.rpc('email_hint', params: {'p_phone': '+880 ${ownerPhone.substring(1)}'}) as String?;
    check('forgot-email hint found by phone (+880 format)', hint != null && hint.endsWith('@gmail.com'), hint);
    check('forgot-email hint hides the address', hint != null && hint.contains('*') && hint != ownerEmail, hint);
    final none = await c.rpc('email_hint', params: {'p_phone': '01999999999'});
    check('unknown phone gives no hint', none == null, none);

    // 8. Help request: anyone can send, nobody but admin can read.
    await c.from('account_help_requests').insert({'name': 'E2E test', 'phone': ownerPhone, 'message': 'automated test'});
    check('logged-out user can send an account-help request', true);
    final seen = await c.from('account_help_requests').select('id');
    check('logged-out user cannot read help requests (RLS)', (seen as List).isEmpty, seen.length);
    await c.auth.signInWithPassword(email: ownerEmail, password: password);
    final seen2 = await c.from('account_help_requests').select('id');
    check('pet owner cannot read help requests (RLS)', (seen2 as List).isEmpty, seen2.length);
    await c.auth.signOut();

    // 9. Forgot password: Supabase accepts the request (or rate-limits it).
    try {
      await c.auth.resetPasswordForEmail(ownerEmail, redirectTo: 'http://localhost:8080/reset-password');
      check('forgot-password email request accepted', true);
    } on AuthException catch (e) {
      final limited = e.message.toLowerCase().contains('rate') || e.message.toLowerCase().contains('after');
      check('forgot-password email request accepted (or rate-limited)', limited, e.message);
    }
  } catch (e, s) {
    check('unexpected error', false, '$e\n$s');
  }

  print('');
  print('RESULT: $passed passed, $failed failed');
  exit(failed == 0 ? 0 : 1);
}
