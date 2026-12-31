import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/app_user.dart';
import '../services/api.dart';
import '../widgets/ui.dart';
import 'employee_pages.dart';
import 'encashment_page.dart';
import 'leave_pages.dart';

Widget pageFor(String id, AppUser user, void Function(String id) open) {
  switch (id) {
    case 'self.home':
      return EmployeeHomePage(user: user, onOpen: open);
    case 'self.scan':
      return ScanAttendancePage(user: user);
    case 'self.attendance':
      return SimpleTablePage(
        title: 'My Attendance History',
        subtitle: 'Your own IN/OUT sessions',
        columns: const ['attendance_date', 'sequence_no', 'check_in', 'check_out', 'voided', 'missing_out', 'capture_source'],
        loader: () => HrmsApi.instance.select(
          'attendance_sessions',
          columns: 'attendance_date,sequence_no,check_in,check_out,voided,missing_out,capture_source',
          eq: {'employee_id': user.id},
          order: 'attendance_date',
          ascending: false,
          limit: 200,
        ),
      );
    case 'self.leave':
      return ApplyLeavePage(user: user);
    case 'self.balance':
      return SimpleTablePage(
        title: 'My Leave Balance',
        subtitle: 'Available = balance less pending requests.',
        loader: () async {
          try {
            return await HrmsApi.instance.rpcList('leave_balance_summary');
          } catch (_) {
            return HrmsApi.instance.rpcList('employee_leave_available_summary');
          }
        },
      );
    case 'self.compoff':
      return _CompOffPage(user: user);
    case 'self.payslips':
      return SimpleTablePage(
        title: 'My Payslips',
        subtitle: 'Your locked monthly payslips',
        loader: () => HrmsApi.instance.select(
          'payroll_items',
          columns: 'id,net_pay,employee_code_snapshot,employee_name_snapshot,snapshot_salary,payroll_periods!payroll_items_payroll_period_id_fkey(payroll_month,status,period_start,period_end)',
          eq: {'employee_id': user.id},
          limit: 36,
        ),
      );
    case 'self.profile':
      return ProfilePage(user: user);
    case 'self.training':
      return SimpleTablePage(
        title: 'My Training',
        subtitle: 'Assigned training programs',
        loader: () => HrmsApi.instance.select('training_schedule_participants', limit: 100),
      );
    case 'mgr.leave':
      return LeaveApprovalsPage(user: user, managerOnly: true);
    case 'mgr.regularize':
      return SimpleTablePage(
        title: 'Team Attendance Regularization',
        subtitle: 'Month grid: P for normal days; only highlighted dates need action',
        loader: () => HrmsApi.instance.select('v_attendance_daily_summary', limit: 200),
      );
    case 'mgr.roster':
    case 'roster.grid':
      return SimpleTablePage(
        title: 'Team Roster Grid',
        subtitle: 'Month view of employees; tap to change',
        loader: () => HrmsApi.instance.select(
          'employee_shift_roster',
          columns: 'employee_id,roster_date,shift_id,roster_status,remarks',
          order: 'roster_date',
          limit: 300,
        ),
      );
    case 'mgr.training':
      return SimpleTablePage(
        title: 'Manager Training Responsibility',
        subtitle: 'Conduct assigned training, mark attendance, upload photos and submit to HR',
        loader: () => HrmsApi.instance.select('training_schedules', limit: 100),
      );
    case 'overview.factory':
      return SimpleTablePage(
        title: 'Factory Status',
        subtitle: 'Live plant manpower, machines and department status',
        loader: () => HrmsApi.instance.select('v_daily_department_manpower_status', limit: 100),
      );
    case 'overview.today':
      return SimpleTablePage(
        title: "Today's Employee Status",
        subtitle: 'Present / leave / absent / not checked-in list',
        loader: () => HrmsApi.instance.select(
          'v_attendance_daily_summary',
          eq: {'attendance_date': DateFormat('yyyy-MM-dd').format(DateTime.now())},
          limit: 300,
        ),
      );
    case 'overview.celebrations':
      return SimpleTablePage(
        title: 'Celebrations',
        subtitle: 'Birthdays and work anniversaries today',
        loader: () => HrmsApi.instance.rpcList('today_employee_celebrations'),
      );
    case 'ceo.dashboard':
      return _CeoDashboard(user: user);
    case 'emp.master':
    case 'emp.workprofile':
      return _EmployeeDirectory(user: user);
    case 'emp.logins':
      return SimpleTablePage(
        title: 'Employee Logins & Reset',
        subtitle: 'Admin only: view login usernames, reset temporary passwords and edit employee codes',
        loader: () => HrmsApi.instance.rpcList('hr_admin_employee_logins'),
      );
    case 'emp.profilechanges':
      return SimpleTablePage(
        title: 'Profile Change Approvals',
        subtitle: 'Review and approve employee-submitted profile changes',
        loader: () => HrmsApi.instance.rpcList('list_pending_profile_changes'),
      );
    case 'emp.org':
      return SimpleTablePage(
        title: 'Organisation Structure',
        subtitle: 'Hierarchy from reporting-manager mapping',
        columns: const ['employee_code', 'full_name', 'designation', 'role', 'department_id'],
        loader: () => HrmsApi.instance.select(
          'profiles',
          columns: 'employee_code,full_name,designation,role,department_id,reporting_manager',
          eq: {'active': true},
          order: 'full_name',
        ),
      );
    case 'emp.bulkdob':
      return _CsvActionPage(
        title: 'Bulk DOB Upload',
        subtitle: 'Required CSV headers: Employee Code, Date of Birth',
        rpcName: 'hr_bulk_update_employee_dob',
      );
    case 'att.missout':
      return SimpleTablePage(
        title: 'Missed Check-out Requests',
        subtitle: 'Employees who did not check out',
        loader: () => HrmsApi.instance.select('hr_missout_requests', limit: 200),
      );
    case 'att.exceptions':
      return SimpleTablePage(
        title: 'Attendance Exceptions',
        subtitle: 'No check-out / open too long / very long shifts',
        loader: () => HrmsApi.instance.select('hr_attendance_exceptions', limit: 200),
      );
    case 'att.register':
      return SimpleTablePage(
        title: 'Attendance Register',
        subtitle: 'All IN/OUT sessions; corrections with audit log',
        loader: () => HrmsApi.instance.select(
          'attendance_sessions',
          columns: 'id,employee_id,attendance_date,sequence_no,check_in,check_out,voided,missing_out,capture_source',
          order: 'attendance_date',
          ascending: false,
          limit: 300,
        ),
      );
    case 'att.reconcile':
    case 'pay.reconcile':
      return _RpcActionPage(
        title: id == 'pay.reconcile' ? 'Payroll Attendance Reconciliation' : 'Month-end Reconciliation',
        subtitle: 'Generate the month-end attendance reconciliation for this payroll month.',
        rpcName: 'dppl_refresh_month_end_attendance',
        listRpc: 'hr_monthly_reconciliation_days',
      );
    case 'att.calendar':
      return SimpleTablePage(
        title: 'Attendance Calendar',
        subtitle: 'Admin only: one employee month view with IN/OUT, late, absent, holiday colours',
        loader: () => HrmsApi.instance.select('v_attendance_daily_summary', limit: 300),
      );
    case 'att.late':
      return SimpleTablePage(
        title: 'Late Comers (Top 10)',
        subtitle: 'Current month, ranked by late arrivals',
        loader: () => HrmsApi.instance.rpcList('my_late_count'),
      );
    case 'att.mode':
      return SimpleTablePage(
        title: 'Outstation / Attendance Mode',
        subtitle: 'Exclude approved outstation employees from absence alerts',
        columns: const ['employee_code', 'full_name', 'designation', 'attendance_tracking_mode'],
        loader: () => HrmsApi.instance.select(
          'profiles',
          columns: 'id,employee_code,full_name,designation,department_id,attendance_tracking_mode,departments(name)',
          eq: {'active': true},
        ),
      );
    case 'att.kiosk':
      return SimpleTablePage(
        title: 'Gate Kiosk',
        subtitle: 'Shared gate tablet for workers without a phone: kiosk logins, PINs, report, ID cards',
        loader: () => HrmsApi.instance.rpcList('kiosk_list_devices'),
      );
    case 'roster.patterns':
      return SimpleTablePage(
        title: 'Shift Pattern Setup',
        subtitle: 'One-click automatic roster: General or Day/Night rotation with fixed week off',
        loader: () => HrmsApi.instance.select('employee_roster_patterns', limit: 200),
      );
    case 'roster.monthly':
      return SimpleTablePage(
        title: 'Monthly Shift Roster',
        subtitle: 'One employee month calendar; reset to pattern',
        loader: () => HrmsApi.instance.select('employee_shift_roster', limit: 300),
      );
    case 'roster.tomorrow':
      return SimpleTablePage(
        title: 'Tomorrow Roster',
        subtitle: "Preview of tomorrow's shift plan",
        loader: () => HrmsApi.instance.select(
          'employee_shift_roster',
          eq: {'roster_date': DateFormat('yyyy-MM-dd').format(DateTime.now().add(const Duration(days: 1)))},
        ),
      );
    case 'workforce.replace':
      return SimpleTablePage(
        title: 'Replacement / Temporary Move',
        subtitle: 'Re-allocate manpower for today with history',
        loader: () => HrmsApi.instance.select('daily_machine_allocations', limit: 200),
      );
    case 'leave.manage':
      return LeaveApprovalsPage(user: user);
    case 'leave.direct':
      return DirectLeavePage(user: user);
    case 'leave.compoff':
      return SimpleTablePage(
        title: 'Comp Off Approvals',
        subtitle: 'Approve or reject weekly-off / extra-work claims',
        loader: () => HrmsApi.instance.select(
          'comp_off_claims',
          columns: '*,profiles!comp_off_claims_employee_id_fkey(full_name,employee_code)',
          order: 'id',
          ascending: false,
        ),
      );
    case 'leave.encash':
      return ElEncashmentPage(user: user);
    case 'pay.salary':
      return SimpleTablePage(
        title: 'Salary Master',
        subtitle: 'Salary components, OT rate, PF/ESI/PT/TDS, bank details',
        loader: () => HrmsApi.instance.select('v_salary_master_admin', limit: 300),
      );
    case 'pay.statutory':
      return SimpleTablePage(
        title: 'Statutory Setup (EPF / ESI)',
        subtitle: 'EPF exceed, Admin fixed EPF, EPF / ESI rules, extra components',
        loader: () => HrmsApi.instance.select('dppl_statutory_rules', limit: 50),
      );
    case 'pay.csv':
      return _CsvActionPage(
        title: 'Attendance & OT CSV Import',
        subtitle: 'Upload employee_code, payable_days and ot_hours',
        rpcName: 'begin_payroll_csv_import',
      );
    case 'pay.process':
      return _RpcActionPage(
        title: 'Process Payroll',
        subtitle: 'Calculate earnings, OT and deductions',
        rpcName: 'process_payroll',
      );
    case 'pay.register':
      return SimpleTablePage(
        title: 'Payroll Register & Lock',
        subtitle: 'Review payroll, payslips and final salary lock',
        loader: () => HrmsApi.instance.select(
          'payroll_periods',
          columns: 'id,payroll_month,period_start,period_end,status',
          order: 'payroll_month',
          ascending: false,
        ),
      );
    case 'pay.bank':
      return SimpleTablePage(
        title: 'Bank Salary Statement',
        subtitle: 'Bank account / IFSC / net salary month-wise',
        loader: () => HrmsApi.instance.select('payroll_items', limit: 300),
      );
    case 'train.manage':
      return SimpleTablePage(
        title: 'Training Management',
        subtitle: 'Topics, calendar, sessions, verification, retraining',
        loader: () => HrmsApi.instance.select('training_schedules', limit: 200),
      );
    case 'train.dashboard':
      return SimpleTablePage(
        title: 'Training Dashboard',
        subtitle: 'Training KPIs, hours and compliance',
        loader: () => HrmsApi.instance.select('v_training_participation', limit: 200),
      );
    case 'comm.announcements':
      return _AnnouncementsPage(user: user);
    case 'reports.downloads':
      return _ReportsPage();
    case 'set.holidays':
      return SimpleTablePage(
        title: 'Holiday Calendar',
        subtitle: 'Government & local holiday master',
        columns: const ['holiday_date', 'name', 'holiday_type', 'description', 'active'],
        loader: () => HrmsApi.instance.select(
          'company_holidays',
          columns: 'id,holiday_date,name,holiday_type,description,active,created_at',
          order: 'holiday_date',
        ),
      );
    case 'set.machines':
      return SimpleTablePage(
        title: 'Machine / Work Area Master',
        subtitle: 'Machines, work areas and manpower requirement',
        loader: () => HrmsApi.instance.select('machines', columns: 'id,name,department_id,active,departments(name)'),
      );
    case 'set.profilecontrol':
      return _ToggleRpcPage(
        title: 'Employee Profile Edit Control',
        subtitle: 'Enable or lock employee profile self-edit',
        getter: 'get_employee_profile_edit_enabled',
        setter: 'set_employee_profile_edit_enabled',
      );
    case 'set.dob':
      return _ToggleRpcPage(
        title: 'DOB Self-Update Control',
        subtitle: 'Enable or lock employee self-entry of Date of Birth',
        getter: 'employee_dob_self_update_enabled',
        setter: 'set_employee_dob_self_update',
      );
    default:
      return const EmptyState('This screen is not mapped.');
  }
}

class _CompOffPage extends StatefulWidget {
  const _CompOffPage({required this.user});
  final AppUser user;
  @override
  State<_CompOffPage> createState() => _CompOffPageState();
}

class _CompOffPageState extends State<_CompOffPage> {
  List<Map<String, dynamic>> summary = [];
  String? message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      summary = await HrmsApi.instance.rpcList('my_comp_off_summary');
      setState(() {});
    } catch (e) {
      setState(() => message = HrmsApi.instance.friendly(e));
    }
  }

  Future<void> _claim() async {
    try {
      await HrmsApi.instance.rpc('submit_comp_off_claim', {
        'p_worked_date': DateFormat('yyyy-MM-dd').format(DateTime.now().subtract(const Duration(days: 1))),
        'p_reason': 'Extra work / weekly-off work',
      });
      setState(() => message = 'Comp Off claim sent to HR for approval.');
      await _load();
    } catch (e) {
      setState(() => message = HrmsApi.instance.friendly(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'My Comp Off',
      subtitle: 'Closed = unused credit that expired 30 days after the earned date.',
      actions: [FilledButton(onPressed: _claim, child: const Text('CLAIM COMP OFF'))],
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (message != null) Text(message!),
          for (final row in summary)
            Card(child: ListTile(title: Text('$row'))),
          if (summary.isEmpty) const EmptyState('No Comp Off balance rows.'),
        ],
      ),
    );
  }
}

class _EmployeeDirectory extends StatefulWidget {
  const _EmployeeDirectory({required this.user});
  final AppUser user;
  @override
  State<_EmployeeDirectory> createState() => _EmployeeDirectoryState();
}

class _EmployeeDirectoryState extends State<_EmployeeDirectory> {
  List<Map<String, dynamic>> rows = [];
  String? error;
  final search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      rows = await HrmsApi.instance.select(
        'profiles',
        columns: 'id,employee_code,full_name,designation,department_id,role,active,phone,shift_id,departments(name)',
        order: 'employee_code',
      );
      setState(() {});
    } catch (e) {
      setState(() => error = HrmsApi.instance.friendly(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = search.text.toLowerCase();
    final visible = rows.where((r) => '${r['employee_code']} ${r['full_name']} ${r['designation']}'.toLowerCase().contains(q)).toList();
    return PageFrame(
      title: 'Employee Directory',
      subtitle: 'Search, add, edit, activate / deactivate; login & machine tagging per employee',
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: search,
              decoration: const InputDecoration(labelText: 'Search by employee code, name, designation or department'),
              onChanged: (_) => setState(() {}),
            ),
          ),
          if (error != null) ErrorBanner(error!),
          Expanded(
            child: ListView.builder(
              itemCount: visible.length,
              itemBuilder: (_, i) {
                final r = visible[i];
                return ListTile(
                  title: Text('${r['employee_code']}  ${r['full_name']}'),
                  subtitle: Text('${r['designation'] ?? ''}  ·  ${r['role'] ?? ''}'),
                  trailing: StatusChip(r['active'] == false ? 'inactive' : 'active'),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CeoDashboard extends StatelessWidget {
  const _CeoDashboard({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: user.role == 'factory_manager' ? 'Factory Manager' : 'CEO Dashboard',
      subtitle: 'Eligibility is calculated only from completed IN and OUT attendance punches.',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SimpleTablePage(
            title: 'Monthly analysis',
            subtitle: 'Company snapshot',
            loader: () => HrmsApi.instance.select('v_hrms_monthly_analysis', limit: 24),
          ),
        ].map((w) => SizedBox(height: 420, child: w)).toList(),
      ),
    );
  }
}

class _AnnouncementsPage extends StatefulWidget {
  const _AnnouncementsPage({required this.user});
  final AppUser user;
  @override
  State<_AnnouncementsPage> createState() => _AnnouncementsPageState();
}

class _AnnouncementsPageState extends State<_AnnouncementsPage> {
  final title = TextEditingController();
  final body = TextEditingController();
  List<Map<String, dynamic>> rows = [];
  String? message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      rows = await HrmsApi.instance.select('hr_announcements', order: 'created_at', ascending: false);
      setState(() {});
    } catch (e) {
      setState(() => message = HrmsApi.instance.friendly(e));
    }
  }

  Future<void> _publish() async {
    try {
      await HrmsApi.instance.insert('hr_announcements', {
        'title': title.text.trim(),
        'body': body.text.trim(),
        'active': true,
      });
      title.clear();
      body.clear();
      await _load();
    } catch (e) {
      setState(() => message = HrmsApi.instance.friendly(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'HR Announcements',
      subtitle: 'Every employee sees it once on their home page and can close it permanently.',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: title, decoration: const InputDecoration(labelText: 'Title *')),
          const SizedBox(height: 8),
          TextField(controller: body, maxLines: 3, decoration: const InputDecoration(labelText: 'Message *')),
          const SizedBox(height: 8),
          FilledButton(onPressed: _publish, child: const Text('PUBLISH TO ALL')),
          if (message != null) Text(message!),
          for (final row in rows)
            Card(child: ListTile(title: Text('${row['title']}'), subtitle: Text('${row['body']}'))),
        ],
      ),
    );
  }
}

class _ReportsPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'HR Downloads & MIS',
      subtitle: 'Leave, comp off, attendance and monthly MIS (CSV / Excel)',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _ReportTile('Leave applications', () => HrmsApi.instance.rpc('hrms_leave_download')),
          _ReportTile('Leave balances', () => HrmsApi.instance.rpc('hrms_leave_balance_download')),
          _ReportTile('Attendance range', () => HrmsApi.instance.rpc('hrms_attendance_download_range')),
          _ReportTile('Monthly analysis', () => HrmsApi.instance.select('v_hrms_monthly_analysis')),
        ],
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile(this.label, this.loader);
  final String label;
  final Future<dynamic> Function() loader;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(label),
        trailing: const Icon(Icons.download),
        onTap: () async {
          try {
            final data = await loader();
            if (context.mounted) {
              showAppMessage(context, 'Loaded ${data is List ? data.length : 1} row(s) from $label.');
            }
          } catch (e) {
            if (context.mounted) showAppMessage(context, HrmsApi.instance.friendly(e));
          }
        },
      ),
    );
  }
}

class _RpcActionPage extends StatefulWidget {
  const _RpcActionPage({
    required this.title,
    required this.subtitle,
    required this.rpcName,
    this.listRpc,
  });
  final String title;
  final String subtitle;
  final String rpcName;
  final String? listRpc;
  @override
  State<_RpcActionPage> createState() => _RpcActionPageState();
}

class _RpcActionPageState extends State<_RpcActionPage> {
  String? message;
  List<Map<String, dynamic>> rows = [];

  Future<void> _run() async {
    try {
      final result = await HrmsApi.instance.rpc(widget.rpcName);
      setState(() => message = '$result');
      if (widget.listRpc != null) {
        rows = await HrmsApi.instance.rpcList(widget.listRpc!);
        setState(() {});
      }
    } catch (e) {
      setState(() => message = HrmsApi.instance.friendly(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: widget.title,
      subtitle: widget.subtitle,
      actions: [FilledButton(onPressed: _run, child: const Text('RUN'))],
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (message != null) Text(message!),
          for (final row in rows) ListTile(title: Text('$row')),
        ],
      ),
    );
  }
}

class _CsvActionPage extends StatefulWidget {
  const _CsvActionPage({required this.title, required this.subtitle, required this.rpcName});
  final String title;
  final String subtitle;
  final String rpcName;
  @override
  State<_CsvActionPage> createState() => _CsvActionPageState();
}

class _CsvActionPageState extends State<_CsvActionPage> {
  final csv = TextEditingController();
  String? message;

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: widget.title,
      subtitle: widget.subtitle,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: csv, maxLines: 10, decoration: const InputDecoration(labelText: 'Paste CSV')),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () async {
              try {
                final result = await HrmsApi.instance.rpc(widget.rpcName, {'p_rows': csv.text});
                setState(() => message = '$result');
              } catch (e) {
                setState(() => message = HrmsApi.instance.friendly(e));
              }
            },
            child: const Text('UPLOAD'),
          ),
          if (message != null) Text(message!),
        ],
      ),
    );
  }
}

class _ToggleRpcPage extends StatefulWidget {
  const _ToggleRpcPage({
    required this.title,
    required this.subtitle,
    required this.getter,
    required this.setter,
  });
  final String title;
  final String subtitle;
  final String getter;
  final String setter;
  @override
  State<_ToggleRpcPage> createState() => _ToggleRpcPageState();
}

class _ToggleRpcPageState extends State<_ToggleRpcPage> {
  bool? enabled;
  String? message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final value = await HrmsApi.instance.rpc(widget.getter);
      setState(() => enabled = value == true);
    } catch (e) {
      setState(() => message = HrmsApi.instance.friendly(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: widget.title,
      subtitle: widget.subtitle,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              title: Text(enabled == true ? 'Enabled for all employees' : 'Locked'),
              value: enabled ?? false,
              onChanged: (v) async {
                try {
                  await HrmsApi.instance.rpc(widget.setter, {'p_enabled': v});
                  setState(() => enabled = v);
                } catch (e) {
                  setState(() => message = HrmsApi.instance.friendly(e));
                }
              },
            ),
            if (message != null) Text(message!),
          ],
        ),
      ),
    );
  }
}
