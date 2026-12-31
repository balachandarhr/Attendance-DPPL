import 'package:flutter/material.dart';

import '../nav/menu.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import 'encashment_page.dart';
import 'kiosk_page.dart';
import 'module_pages.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.session});
  final SessionController session;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  String current = 'self.home';
  bool popupChecked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!popupChecked) {
      popupChecked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final user = widget.session.user;
        if (user != null) maybeShowEncashmentPopup(context, user);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.session.user!;
    if (user.isKiosk) {
      return KioskPage(user: user, onClose: widget.session.logout);
    }
    final groups = menuFor(user);
    final wide = MediaQuery.of(context).size.width >= 980;

    final nav = ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        for (final group in groups) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text(
              group.title.toUpperCase(),
              style: const TextStyle(
                color: AppColors.accentSoft,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          for (final item in group.items)
            ListTile(
              dense: true,
              selected: current == item.id,
              selectedTileColor: AppColors.navyMid,
              leading: Icon(item.icon, color: Colors.white, size: 20),
              title: Text(item.title, style: const TextStyle(color: Colors.white, fontSize: 13.5)),
              onTap: () {
                setState(() => current = item.id);
                if (!wide) Navigator.pop(context);
              },
            ),
        ],
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('DPPL HRMS  ·  ${user.fullName}'),
        actions: [
          Center(child: Text(user.role.toUpperCase(), style: const TextStyle(fontSize: 12))),
          IconButton(
            tooltip: 'Log out',
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Logout from DPPL HRMS?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('CANCEL')),
                    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('LOGOUT')),
                  ],
                ),
              );
              if (ok == true) await widget.session.logout();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      drawer: wide
          ? null
          : Drawer(backgroundColor: AppColors.navy, child: SafeArea(child: nav)),
      body: Row(
        children: [
          if (wide)
            Container(
              width: 280,
              color: AppColors.navy,
              child: nav,
            ),
          Expanded(child: pageFor(current, user, (id) => setState(() => current = id))),
        ],
      ),
    );
  }
}
