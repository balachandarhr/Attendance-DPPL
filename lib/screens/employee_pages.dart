import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

class EmployeeHomePage extends StatefulWidget {
  const EmployeeHomePage({super.key, required this.user, required this.onOpen});
  final AppUser user;
  final void Function(String id) onOpen;

  @override
  State<EmployeeHomePage> createState() => _EmployeeHomePageState();
}

class _EmployeeHomePageState extends State<EmployeeHomePage> {
  List<Map<String, dynamic>> balances = [];
  List<Map<String, dynamic>> announcements = [];
  String? error;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      try {
        balances = await HrmsApi.instance.rpcList('leave_balance_summary');
      } catch (_) {
        balances = await HrmsApi.instance.rpcList('employee_leave_available_summary');
      }
      try {
        announcements = await HrmsApi.instance.select(
          'hr_announcements',
          columns: 'id,title,body,expires_on,active,created_at',
          eq: {'active': true},
          order: 'created_at',
          ascending: false,
          limit: 5,
        );
      } catch (_) {}
    } catch (e) {
      error = HrmsApi.instance.friendly(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Today at DPPL',
      subtitle: '${widget.user.fullName}  ·  ${widget.user.employeeCode ?? ''}  ·  ${widget.user.role.toUpperCase()}',
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (error != null) ErrorBanner(error!),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _ActionCard('Scan Gate QR', Icons.qr_code_scanner, () => widget.onOpen('self.scan')),
                    _ActionCard('Apply Leave', Icons.event_available, () => widget.onOpen('self.leave')),
                    _ActionCard('My Leave Balance', Icons.account_balance_wallet_outlined, () => widget.onOpen('self.balance')),
                    _ActionCard('My Comp Off', Icons.more_time, () => widget.onOpen('self.compoff')),
                    _ActionCard('My Attendance', Icons.history, () => widget.onOpen('self.attendance')),
                    _ActionCard('My Payslips', Icons.receipt_long, () => widget.onOpen('self.payslips')),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('My leave balance', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                const SizedBox(height: 8),
                if (balances.isEmpty)
                  const EmptyState('Loading leave balance... If this stays empty, the leave summary function returned no rows.')
                else
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final row in balances)
                        SizedBox(
                          width: 180,
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${row['code'] ?? row['leave_code'] ?? ''}',
                                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.navy)),
                                  const SizedBox(height: 6),
                                  Text('Available: ${row['available_to_apply'] ?? row['available_balance'] ?? row['balance'] ?? '-'}'),
                                  Text('Ledger: ${row['ledger_balance'] ?? row['balance'] ?? '-'}',
                                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                if (announcements.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('HR Announcements', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                  for (final a in announcements)
                    Card(
                      child: ListTile(
                        title: Text('${a['title'] ?? ''}'),
                        subtitle: Text('${a['body'] ?? ''}'),
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard(this.label, this.icon, this.onTap);
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: Card(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Icon(icon, color: AppColors.accent, size: 28),
                const SizedBox(height: 8),
                Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ScanAttendancePage extends StatefulWidget {
  const ScanAttendancePage({super.key, required this.user});
  final AppUser user;

  @override
  State<ScanAttendancePage> createState() => _ScanAttendancePageState();
}

class _ScanAttendancePageState extends State<ScanAttendancePage> {
  String? message;
  bool busy = false;
  final manual = TextEditingController();

  @override
  void dispose() {
    manual.dispose();
    super.dispose();
  }

  Future<void> _punch(String token) async {
    setState(() {
      busy = true;
      message = null;
    });
    try {
      Position? pos;
      try {
        final permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.always || permission == LocationPermission.whileInUse) {
          pos = await Geolocator.getCurrentPosition();
        }
      } catch (_) {}
      final result = await HrmsApi.instance.rpc('mark_attendance_scan', {
        'p_qr_token': token.trim(),
        if (pos != null) 'p_latitude': pos.latitude,
        if (pos != null) 'p_longitude': pos.longitude,
      });
      setState(() => message = 'Attendance recorded: $result');
    } catch (e) {
      setState(() => message = HrmsApi.instance.friendly(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Scan Gate QR',
      subtitle: 'Scan the Security Gate QR to punch IN / OUT.',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            height: 280,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: MobileScanner(
                onDetect: (capture) {
                  final value = capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
                  if (value != null && !busy) _punch(value);
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: manual,
            decoration: const InputDecoration(labelText: 'Or paste QR token'),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: busy ? null : () => _punch(manual.text),
            child: const Text('MARK ATTENDANCE'),
          ),
          if (message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(message!)),
        ],
      ),
    );
  }
}

class SimpleTablePage extends StatefulWidget {
  const SimpleTablePage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.loader,
    this.columns,
  });

  final String title;
  final String subtitle;
  final Future<List<Map<String, dynamic>>> Function() loader;
  final List<String>? columns;

  @override
  State<SimpleTablePage> createState() => _SimpleTablePageState();
}

class _SimpleTablePageState extends State<SimpleTablePage> {
  List<Map<String, dynamic>> rows = [];
  String? error;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      rows = await widget.loader();
    } catch (e) {
      error = HrmsApi.instance.friendly(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cols = widget.columns ??
        (rows.isEmpty ? <String>[] : rows.first.keys.take(8).map((e) => '$e').toList());
    return PageFrame(
      title: widget.title,
      subtitle: widget.subtitle,
      actions: [
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh, color: AppColors.navy)),
      ],
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? ErrorBanner(error!)
              : rows.isEmpty
                  ? const EmptyState('No records found.')
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Card(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            columns: [for (final c in cols) DataColumn(label: Text(c))],
                            rows: [
                              for (final row in rows)
                                DataRow(cells: [
                                  for (final c in cols) DataCell(Text(_cell(row[c]))),
                                ]),
                            ],
                          ),
                        ),
                      ),
                    ),
    );
  }

  String _cell(dynamic value) {
    if (value == null) return '';
    if (value is Map) return value.values.take(3).join(' ');
    final text = '$value';
    final parsed = DateTime.tryParse(text);
    if (parsed != null && text.contains('-') && text.length >= 10) {
      return DateFormat('dd MMM yyyy HH:mm').format(parsed.toLocal());
    }
    return text;
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.user});
  final AppUser user;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final password = TextEditingController();
  String? message;

  @override
  void dispose() {
    password.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    try {
      await HrmsApi.instance.db.auth.updateUser(UserAttributes(password: password.text.trim()));
      setState(() => message = 'Your password has been changed. Sign in using your employee login email and the new password.');
    } catch (e) {
      setState(() => message = HrmsApi.instance.friendly(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.user.raw;
    return PageFrame(
      title: 'My Profile',
      subtitle: 'Profile, photo, mobile and password',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.user.fullName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                  Text('Code: ${widget.user.employeeCode ?? '-'}'),
                  Text('Designation: ${widget.user.designation ?? '-'}'),
                  Text('Role: ${widget.user.role}'),
                  Text('Phone: ${p['phone'] ?? '-'}'),
                  Text('DOB: ${p['dob'] ?? '-'}'),
                  Text('Login: ${p['login_username'] ?? p['login_email'] ?? widget.user.email ?? '-'}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Change Password', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: password,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'New password (minimum 8 characters)'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(onPressed: _changePassword, child: const Text('SAVE PASSWORD')),
                  if (message != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(message!)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
