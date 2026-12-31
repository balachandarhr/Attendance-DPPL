import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../models/app_user.dart';
import 'api.dart';

class SessionController extends ChangeNotifier {
  AppUser? user;
  String? error;
  bool loading = false;

  bool get isLoggedIn => user != null;

  Future<void> restore() async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) return;
    await _loadProfile(session.user.id, session.user.email);
  }

  Future<bool> login(String usernameOrEmail, String password) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final email = AppConfig.loginEmailFor(usernameOrEmail);
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password.trim(),
      );
      final authUser = response.user;
      if (authUser == null) {
        error = 'Supabase did not return a valid login session.';
        return false;
      }
      await _loadProfile(authUser.id, authUser.email);
      if (user == null) {
        error =
            'This login is not linked to an employee or a gate kiosk yet. Please contact HR.';
        await Supabase.instance.client.auth.signOut();
        return false;
      }
      return true;
    } on AuthException catch (e) {
      error =
          'Invalid login credentials.\n\nPlease use the exact Login Email shown by HR and the latest password. Leading/trailing spaces are removed automatically.\n\n${e.message}';
      return false;
    } catch (e) {
      error = 'Login failed: $e';
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await Supabase.instance.client.auth.signOut();
    user = null;
    notifyListeners();
  }

  Future<void> _loadProfile(String id, String? email) async {
    try {
      final kiosk = await HrmsApi.instance.rpc('kiosk_whoami');
      if (kiosk is Map && kiosk['is_kiosk'] == true) {
        user = AppUser(
          id: id,
          role: 'kiosk',
          fullName: '${kiosk['kiosk_label'] ?? 'Gate Kiosk'}',
          email: email,
          isKiosk: true,
          raw: Map<String, dynamic>.from(kiosk),
        );
        notifyListeners();
        return;
      }
    } catch (_) {
      // Kiosk RPC may be unavailable for ordinary employee logins.
    }

    List<Map<String, dynamic>> rows;
    try {
      rows = await HrmsApi.instance.select(
        'profiles',
        columns:
            'id,employee_code,full_name,designation,department_id,role,active,login_username,login_email,phone,dob,shift_id,employee_category,attendance_tracking_mode,leave_eligible',
        eq: {'id': id},
        limit: 1,
      );
    } catch (_) {
      rows = await HrmsApi.instance.select(
        'profiles',
        columns: 'id,employee_code,full_name,designation,department_id,role',
        eq: {'id': id},
        limit: 1,
      );
    }
    if (rows.isEmpty) {
      user = null;
    } else {
      user = AppUser.fromProfile(rows.first, email: email);
    }
    notifyListeners();
  }
}
