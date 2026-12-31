import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';

class KioskPage extends StatefulWidget {
  const KioskPage({super.key, required this.user, required this.onClose});
  final AppUser user;
  final Future<void> Function() onClose;

  @override
  State<KioskPage> createState() => _KioskPageState();
}

class _KioskPageState extends State<KioskPage> {
  final code = TextEditingController();
  final pin = TextEditingController();
  String? message;

  @override
  void dispose() {
    code.dispose();
    pin.dispose();
    super.dispose();
  }

  Future<void> _punch() async {
    try {
      final found = await HrmsApi.instance.rpc('kiosk_find_employee', {
        'p_employee_code': code.text.trim(),
      });
      final result = await HrmsApi.instance.rpc('kiosk_mark_attendance', {
        'p_employee_code': code.text.trim(),
        'p_pin': pin.text.trim(),
      });
      setState(() => message = 'Punch saved for ${found ?? code.text}: $result');
    } catch (e) {
      setState(() => message = HrmsApi.instance.friendly(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Card(
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('DPPL Gate Kiosk', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.navy)),
                  const SizedBox(height: 8),
                  Text(widget.user.fullName, style: const TextStyle(color: AppColors.textMuted)),
                  const SizedBox(height: 16),
                  TextField(controller: code, decoration: const InputDecoration(labelText: 'Enter your Employee Code')),
                  const SizedBox(height: 8),
                  TextField(controller: pin, obscureText: true, decoration: const InputDecoration(labelText: 'PIN')),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _punch, child: const Text('PUNCH IN / OUT')),
                  if (message != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(message!)),
                  TextButton(onPressed: widget.onClose, child: const Text('Close kiosk')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
