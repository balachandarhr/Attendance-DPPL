import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/app_user.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

class ApplyLeavePage extends StatefulWidget {
  const ApplyLeavePage({super.key, required this.user});
  final AppUser user;

  @override
  State<ApplyLeavePage> createState() => _ApplyLeavePageState();
}

class _ApplyLeavePageState extends State<ApplyLeavePage> {
  List<Map<String, dynamic>> types = [];
  List<Map<String, dynamic>> mine = [];
  String? typeId;
  String session = 'full';
  DateTime from = DateTime.now();
  DateTime to = DateTime.now();
  final reason = TextEditingController();
  String? message;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    reason.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      types = await HrmsApi.instance.select(
        'leave_types',
        columns: 'id,name,code,annual_days,monthly_accrual,active',
        eq: {'active': true},
        order: 'code',
      );
      if ((widget.user.employeeCode ?? '').toUpperCase().startsWith('DPPL-W')) {
        types = types.where((t) => '${t['code']}'.toUpperCase() != 'CL').toList();
      }
      typeId ??= types.isEmpty ? null : '${types.first['id']}';
      mine = await HrmsApi.instance.select(
        'leave_applications',
        columns:
            'id,from_date,to_date,leave_session,requested_days,reason,status,created_at,rejection_reason,leave_types(name,code)',
        eq: {'employee_id': widget.user.id},
        order: 'created_at',
        ascending: false,
      );
    } catch (e) {
      message = HrmsApi.instance.friendly(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _submit() async {
    if (typeId == null) return;
    try {
      await HrmsApi.instance.rpc('submit_employee_leave', {
        'p_leave_type_id': typeId,
        'p_from': DateFormat('yyyy-MM-dd').format(from),
        'p_to': DateFormat('yyyy-MM-dd').format(to),
        'p_leave_session': session,
        'p_reason': reason.text.trim(),
      });
      setState(() => message = 'Leave submitted day-wise to Reporting Manager and HR for approval.');
      await _load();
    } catch (e) {
      setState(() => message = HrmsApi.instance.friendly(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'Apply Leave',
      subtitle: 'On Duty (OD) is treated as a paid duty day after approval and does not consume CL/EL balance.',
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          value: typeId,
                          decoration: const InputDecoration(labelText: 'Leave Type'),
                          items: [
                            for (final t in types)
                              DropdownMenuItem(value: '${t['id']}', child: Text('${t['code']} · ${t['name']}')),
                          ],
                          onChanged: (v) => setState(() => typeId = v),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          value: session,
                          decoration: const InputDecoration(labelText: 'Leave Session'),
                          items: const [
                            DropdownMenuItem(value: 'full', child: Text('Full day')),
                            DropdownMenuItem(value: 'first_half', child: Text('First half')),
                            DropdownMenuItem(value: 'second_half', child: Text('Second half')),
                          ],
                          onChanged: (v) => setState(() => session = v ?? 'full'),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () async {
                                  final d = await showDatePicker(
                                    context: context,
                                    initialDate: from,
                                    firstDate: DateTime.now().subtract(const Duration(days: 7)),
                                    lastDate: DateTime.now().add(const Duration(days: 365)),
                                  );
                                  if (d != null) setState(() => from = d);
                                },
                                child: Text('From ${DateFormat('dd MMM yyyy').format(from)}'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () async {
                                  final d = await showDatePicker(
                                    context: context,
                                    initialDate: to,
                                    firstDate: from,
                                    lastDate: DateTime.now().add(const Duration(days: 365)),
                                  );
                                  if (d != null) setState(() => to = d);
                                },
                                child: Text('To ${DateFormat('dd MMM yyyy').format(to)}'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: reason,
                          maxLines: 2,
                          decoration: const InputDecoration(labelText: 'Reason'),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(onPressed: _submit, child: const Text('SUBMIT LEAVE')),
                        ),
                        if (message != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(message!)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('My Recent Leave Applications', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                for (final row in mine)
                  Card(
                    child: ListTile(
                      title: Text('${row['leave_types'] is Map ? row['leave_types']['code'] : ''}  ${row['from_date']} → ${row['to_date']}'),
                      subtitle: Text('${row['reason'] ?? ''}'),
                      trailing: StatusChip('${row['status'] ?? ''}'),
                    ),
                  ),
              ],
            ),
    );
  }
}

class LeaveApprovalsPage extends StatefulWidget {
  const LeaveApprovalsPage({super.key, required this.user, this.managerOnly = false});
  final AppUser user;
  final bool managerOnly;

  @override
  State<LeaveApprovalsPage> createState() => _LeaveApprovalsPageState();
}

class _LeaveApprovalsPageState extends State<LeaveApprovalsPage> {
  List<Map<String, dynamic>> rows = [];
  List<Map<String, dynamic>> balances = [];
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
      rows = await HrmsApi.instance.select(
        'leave_applications',
        columns:
            'id,employee_id,leave_type_id,from_date,to_date,leave_session,requested_days,reason,status,manager_approved_at,hr_approved_at,created_at,leave_types(name,code)',
        order: 'created_at',
        ascending: false,
        limit: 200,
      );
      if (!widget.managerOnly) {
        try {
          balances = await HrmsApi.instance.rpcList('hr_employee_leave_balances');
        } catch (_) {
          balances = await HrmsApi.instance.select(
            'leave_opening_balances',
            columns: 'employee_id,leave_type_id,balance_year,opening_balance,accrued,used,adjustment,balance',
            limit: 200,
          );
        }
      }
    } catch (e) {
      error = HrmsApi.instance.friendly(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _decide(Map<String, dynamic> row, bool approve) async {
    try {
      await HrmsApi.instance.update(
        'leave_applications',
        {
          'status': approve
              ? (widget.managerOnly ? 'manager_approved' : 'approved')
              : 'rejected',
          if (approve && widget.managerOnly) 'manager_approved_by': widget.user.id,
          if (approve && widget.managerOnly) 'manager_approved_at': DateTime.now().toIso8601String(),
          if (approve && !widget.managerOnly) 'hr_approved_by': widget.user.id,
          if (approve && !widget.managerOnly) 'hr_approved_at': DateTime.now().toIso8601String(),
          if (!approve) 'rejected_by': widget.user.id,
          if (!approve) 'rejected_at': DateTime.now().toIso8601String(),
        },
        {'id': row['id']},
      );
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(HrmsApi.instance.friendly(e))));
      }
    }
  }

  Future<void> _openingBalance() async {
    final employee = TextEditingController();
    final el = TextEditingController();
    final cl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('EDIT OPENING BALANCE'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: employee, decoration: const InputDecoration(labelText: 'Employee ID')),
            TextField(controller: cl, decoration: const InputDecoration(labelText: 'CL Opening Balance')),
            TextField(controller: el, decoration: const InputDecoration(labelText: 'EL Opening Balance')),
            const Text('Casual Leave (CL) is not applicable for employee codes starting with DPPL-W. Only EL opening balance can be entered.'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('SAVE')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final types = await HrmsApi.instance.select('leave_types', columns: 'id,code');
      Future<void> upsert(String code, String value) async {
        if (value.trim().isEmpty) return;
        final type = types.cast<Map<String, dynamic>?>().firstWhere(
              (t) => '${t?['code']}'.toUpperCase() == code,
              orElse: () => null,
            );
        if (type == null) return;
        await HrmsApi.instance.db.from('leave_opening_balances').upsert({
          'employee_id': employee.text.trim(),
          'leave_type_id': type['id'],
          'balance_year': DateTime.now().year,
          'opening_balance': double.tryParse(value.trim()) ?? 0,
        });
      }
      await upsert('CL', cl.text);
      await upsert('EL', el.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Opening balance saved successfully.')));
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(HrmsApi.instance.friendly(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: widget.managerOnly ? 'Team Leave Approvals' : 'Leave Approvals',
      subtitle: 'Review / approve leave; leave balances and opening balance',
      actions: [
        if (!widget.managerOnly)
          OutlinedButton(onPressed: _openingBalance, child: const Text('OPENING BALANCE')),
      ],
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? ErrorBanner(error!)
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final row in rows)
                      Card(
                        child: ListTile(
                          title: Text('${row['leave_types'] is Map ? row['leave_types']['code'] : ''}  ${row['from_date']} → ${row['to_date']}  (${row['requested_days']} d)'),
                          subtitle: Text('${row['reason'] ?? ''}'),
                          trailing: Wrap(
                            spacing: 8,
                            children: [
                              StatusChip('${row['status'] ?? ''}'),
                              if ('${row['status']}'.contains('pending') || '${row['status']}' == 'manager_approved') ...[
                                IconButton(onPressed: () => _decide(row, true), icon: const Icon(Icons.check, color: AppColors.success)),
                                IconButton(onPressed: () => _decide(row, false), icon: const Icon(Icons.close, color: AppColors.danger)),
                              ],
                            ],
                          ),
                        ),
                      ),
                    if (!widget.managerOnly) ...[
                      const SizedBox(height: 12),
                      const Text('LEAVE BALANCES / OPENING BALANCE', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                      for (final row in balances.take(50))
                        ListTile(
                          dense: true,
                          title: Text('${row['employee_id'] ?? row['employee_code'] ?? ''}  ${row['code'] ?? row['leave_code'] ?? ''}'),
                          trailing: Text('${row['available_to_apply'] ?? row['balance'] ?? ''}'),
                        ),
                    ],
                  ],
                ),
    );
  }
}

class DirectLeavePage extends StatefulWidget {
  const DirectLeavePage({super.key, required this.user});
  final AppUser user;

  @override
  State<DirectLeavePage> createState() => _DirectLeavePageState();
}

class _DirectLeavePageState extends State<DirectLeavePage> {
  final employee = TextEditingController();
  final reason = TextEditingController();
  String? typeId;
  List<Map<String, dynamic>> types = [];
  DateTime date = DateTime.now();
  String? message;

  @override
  void initState() {
    super.initState();
    HrmsApi.instance.select('leave_types', columns: 'id,name,code', eq: {'active': true}).then((rows) {
      setState(() {
        types = rows;
        typeId = rows.isEmpty ? null : '${rows.first['id']}';
      });
    });
  }

  @override
  void dispose() {
    employee.dispose();
    reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    try {
      await HrmsApi.instance.rpc('hr_direct_leave_entry', {
        'p_employee_id': employee.text.trim(),
        'p_leave_type_id': typeId,
        'p_from': DateFormat('yyyy-MM-dd').format(date),
        'p_to': DateFormat('yyyy-MM-dd').format(date),
        'p_leave_session': 'full',
        'p_reason': reason.text.trim(),
      });
      setState(() => message = 'HR direct entry saved. Attendance and leave balance are updated automatically.');
    } catch (e) {
      setState(() => message = HrmsApi.instance.friendly(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      title: 'HR DIRECT LEAVE ENTRY',
      subtitle: 'Leave and On Duty may be entered today, future, or up to 31 days back. Backdated reason is mandatory.',
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: employee, decoration: const InputDecoration(labelText: 'Employee ID')),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: typeId,
            decoration: const InputDecoration(labelText: 'Leave / On Duty type'),
            items: [
              for (final t in types) DropdownMenuItem(value: '${t['id']}', child: Text('${t['code']} · ${t['name']}')),
            ],
            onChanged: (v) => setState(() => typeId = v),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: date,
                firstDate: DateTime.now().subtract(const Duration(days: 31)),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (d != null) setState(() => date = d);
            },
            child: Text(DateFormat('dd MMM yyyy').format(date)),
          ),
          const SizedBox(height: 8),
          TextField(controller: reason, decoration: const InputDecoration(labelText: 'Reason / On Duty details')),
          const SizedBox(height: 12),
          FilledButton(onPressed: _save, child: const Text('SAVE')),
          if (message != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(message!)),
        ],
      ),
    );
  }
}
