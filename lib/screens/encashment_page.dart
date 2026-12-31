import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../logic/encashment_rules.dart';
import '../models/app_user.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

class ElEncashmentPage extends StatefulWidget {
  const ElEncashmentPage({super.key, required this.user});
  final AppUser user;

  @override
  State<ElEncashmentPage> createState() => _ElEncashmentPageState();
}

class _ElEncashmentPageState extends State<ElEncashmentPage> {
  DateTime encashmentDate = DateTime(2027, 1, 1);
  DateTime showUntil = DateTime(2027, 1, 7);
  final daysByCode = <String, TextEditingController>{};
  List<Map<String, dynamic>> employees = [];
  List<Map<String, dynamic>> history = [];
  String? error;
  String? result;
  bool loading = true;
  bool posting = false;
  final search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    search.dispose();
    for (final c in daysByCode.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      employees = await HrmsApi.instance.select(
        'profiles',
        columns: 'id,employee_code,full_name,designation,department_id,active',
        eq: {'active': true},
        order: 'employee_code',
      );
      for (final emp in employees) {
        final code = '${emp['employee_code'] ?? ''}';
        daysByCode.putIfAbsent(code, TextEditingController.new);
      }
      try {
        history = await HrmsApi.instance.select(
          'el_encashments',
          columns:
              'id,employee_id,employee_code,days,encashment_date,show_until,remaining_el,created_at',
          order: 'created_at',
          ascending: false,
          limit: 100,
        );
      } catch (_) {
        history = [];
      }
    } catch (e) {
      error = HrmsApi.instance.friendly(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<double> _availableEl(String employeeId) async {
    try {
      final rows = await HrmsApi.instance.rpcList('hr_employee_leave_balances', {
        'p_employee_id': employeeId,
      });
      for (final row in rows) {
        final code = '${row['code'] ?? row['leave_code'] ?? row['leave_type'] ?? ''}'.toUpperCase();
        if (code == 'EL') {
          return _num(row['available_to_apply'] ?? row['available_balance'] ?? row['balance'] ?? row['ledger_balance']);
        }
      }
    } catch (_) {}
    try {
      final rows = await HrmsApi.instance.select(
        'leave_opening_balances',
        columns: 'employee_id,leave_type_id,balance_year,opening_balance,accrued,used,adjustment,balance,leave_types(code)',
        eq: {'employee_id': employeeId},
      );
      for (final row in rows) {
        final type = row['leave_types'];
        final code = type is Map ? '${type['code']}' : '';
        if (code.toUpperCase() == 'EL') return _num(row['balance']);
      }
    } catch (_) {}
    return 0;
  }

  double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

  Future<void> _pickDate({required bool until}) async {
    final initial = until ? showUntil : encashmentDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      if (until) {
        showUntil = picked;
      } else {
        encashmentDate = picked;
      }
    });
  }

  Future<void> _post() async {
    if (!widget.user.isAdmin && !widget.user.isHr) {
      setState(() => error = 'Only HR or Admin can post EL encashment.');
      return;
    }
    setState(() {
      posting = true;
      error = null;
      result = null;
    });
    final preview = <EncashmentRowInput>[];
    final payload = <Map<String, dynamic>>[];
    try {
      for (final emp in employees) {
        final code = '${emp['employee_code'] ?? ''}';
        final text = daysByCode[code]?.text.trim() ?? '';
        if (text.isEmpty) continue;
        final days = double.tryParse(text) ?? -1;
        final available = await _availableEl('${emp['id']}');
        preview.add(EncashmentRowInput(employeeCode: code, days: days, availableEl: available));
        payload.add({
          'employee_id': emp['id'],
          'employee_code': code,
          'days': days,
        });
      }
      final checked = previewEncashment(preview);
      final blocked = checked.where((r) => !r.ok).toList();
      if (payload.isEmpty) {
        setState(() => error = 'Enter encashed days for at least one employee.');
        return;
      }
      final response = await HrmsApi.instance.rpc('hr_post_el_encashment_batch', {
        'p_encashment_date': DateFormat('yyyy-MM-dd').format(encashmentDate),
        'p_show_until': DateFormat('yyyy-MM-dd').format(showUntil),
        'p_rows': payload,
      });
      final skipped = blocked.map((r) => '${r.employeeCode}: ${r.error}').join('\n');
      setState(() {
        result = 'Posted EL encashment.\n$response'
            '${skipped.isEmpty ? '' : '\n\nPreview skips (server also rejects over-balance rows):\n$skipped'}';
      });
      await _load();
    } catch (e) {
      setState(() {
        error =
            '${HrmsApi.instance.friendly(e)}\n\nIf this mentions a missing function, the owner still needs to apply supabase/migrations/20270101_el_encashment.sql. This rebuild does not write that migration to the live database.';
      });
    } finally {
      if (mounted) setState(() => posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = search.text.trim().toLowerCase();
    final visible = employees.where((e) {
      if (q.isEmpty) return true;
      return '${e['employee_code']} ${e['full_name']}'.toLowerCase().contains(q);
    }).toList();

    return PageFrame(
      title: 'EL Encashment',
      subtitle: 'Admin / HR bulk posting. Encashment cannot exceed available EL.',
      actions: [
        FilledButton(
          onPressed: posting ? null : _post,
          child: Text(posting ? 'Posting…' : 'POST ENCASHMENT'),
        ),
      ],
      child: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (error != null) ErrorBanner(error!),
                if (result != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(result!),
                    ),
                  ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _pickDate(until: false),
                          icon: const Icon(Icons.event),
                          label: Text('Encashment date: ${DateFormat('dd MMM yyyy').format(encashmentDate)}'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _pickDate(until: true),
                          icon: const Icon(Icons.event_available),
                          label: Text('Show popup until: ${DateFormat('dd MMM yyyy').format(showUntil)}'),
                        ),
                        SizedBox(
                          width: 280,
                          child: TextField(
                            controller: search,
                            decoration: const InputDecoration(
                              labelText: 'Search employee code / name',
                              prefixIcon: Icon(Icons.search),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Code')),
                        DataColumn(label: Text('Name')),
                        DataColumn(label: Text('Designation')),
                        DataColumn(label: Text('Encash days')),
                      ],
                      rows: [
                        for (final emp in visible)
                          DataRow(cells: [
                            DataCell(Text('${emp['employee_code'] ?? ''}')),
                            DataCell(Text('${emp['full_name'] ?? ''}')),
                            DataCell(Text('${emp['designation'] ?? ''}')),
                            DataCell(
                              SizedBox(
                                width: 110,
                                child: TextField(
                                  controller: daysByCode['${emp['employee_code'] ?? ''}'],
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  decoration: const InputDecoration(hintText: '0'),
                                ),
                              ),
                            ),
                          ]),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Recent encashment ledger',
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy),
                ),
                const SizedBox(height: 8),
                if (history.isEmpty)
                  const EmptyState('No encashment rows yet, or the additive migration is not applied.')
                else
                  Card(
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Date')),
                        DataColumn(label: Text('Code')),
                        DataColumn(label: Text('Days')),
                        DataColumn(label: Text('Remaining EL')),
                      ],
                      rows: [
                        for (final row in history)
                          DataRow(cells: [
                            DataCell(Text('${row['encashment_date'] ?? ''}')),
                            DataCell(Text('${row['employee_code'] ?? ''}')),
                            DataCell(Text('${row['days'] ?? ''}')),
                            DataCell(Text('${row['remaining_el'] ?? ''}')),
                          ]),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

Future<void> maybeShowEncashmentPopup(BuildContext context, AppUser user) async {
  if (user.isKiosk) return;
  try {
    final rows = await HrmsApi.instance.rpcList('my_pending_el_encashment_notice');
    if (rows.isEmpty || !context.mounted) return;
    final notice = rows.first;
    final date = DateTime.tryParse('${notice['encashment_date']}') ?? DateTime(2027, 1, 1);
    final days = notice['days'] ?? 0;
    final remaining = notice['remaining_el'] ?? 0;
    var dontShow = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return AlertDialog(
              title: const Text('Earned Leave encashment'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatEncashmentNotice(
                      encashmentDate: date,
                      days: days is num ? days : num.tryParse('$days') ?? 0,
                      remainingEl: remaining is num ? remaining : num.tryParse('$remaining') ?? 0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: dontShow,
                    onChanged: (v) => setLocal(() => dontShow = v ?? false),
                    title: const Text("I have seen this, don't show again"),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ],
              ),
              actions: [
                FilledButton(
                  onPressed: () async {
                    if (dontShow) {
                      try {
                        await HrmsApi.instance.rpc('ack_el_encashment_notice', {
                          'p_encashment_id': notice['id'],
                        });
                      } catch (_) {}
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      },
    );
  } catch (_) {
    // Migration not applied yet, or no notice for today.
  }
}
