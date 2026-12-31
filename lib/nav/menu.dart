import 'package:flutter/material.dart';

import '../models/app_user.dart';

class MenuItem {
  const MenuItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.adminOnly = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool adminOnly;
}

class MenuGroup {
  const MenuGroup(this.title, this.items);
  final String title;
  final List<MenuItem> items;
}

List<MenuGroup> menuFor(AppUser user) {
  final groups = <MenuGroup>[
    const MenuGroup('My Workspace', [
      MenuItem(
        id: 'self.home',
        title: 'Mark Attendance',
        subtitle: 'Gate QR scan (IN/OUT), apply leave, comp off, roster',
        icon: Icons.qr_code_scanner,
      ),
      MenuItem(
        id: 'self.attendance',
        title: 'My Attendance History',
        subtitle: 'Your own IN/OUT sessions',
        icon: Icons.history,
      ),
      MenuItem(
        id: 'self.leave',
        title: 'Apply Leave',
        subtitle: 'CL, EL, Comp Off, LOP and On Duty',
        icon: Icons.event_available,
      ),
      MenuItem(
        id: 'self.balance',
        title: 'My Leave Balance',
        subtitle: 'Available CL / EL / Comp Off',
        icon: Icons.account_balance_wallet_outlined,
      ),
      MenuItem(
        id: 'self.compoff',
        title: 'My Comp Off',
        subtitle: 'Claim extra work / weekly-off work and view balance',
        icon: Icons.more_time,
      ),
      MenuItem(
        id: 'self.payslips',
        title: 'My Payslips',
        subtitle: 'Your locked monthly payslips',
        icon: Icons.receipt_long,
      ),
      MenuItem(
        id: 'self.profile',
        title: 'My Profile',
        subtitle: 'Profile, photo, mobile and password',
        icon: Icons.person_outline,
      ),
      MenuItem(
        id: 'self.training',
        title: 'My Training',
        subtitle: 'Assigned training, QR scan and assessment',
        icon: Icons.school_outlined,
      ),
    ]),
  ];

  if (user.isManager) {
    groups.add(const MenuGroup('Manager tools', [
      MenuItem(
        id: 'mgr.leave',
        title: 'Team Leave Approvals',
        subtitle: 'Approve or reject leave of your direct reports',
        icon: Icons.how_to_reg,
      ),
      MenuItem(
        id: 'mgr.regularize',
        title: 'Team Attendance Regularization',
        subtitle: 'Month grid for direct reports',
        icon: Icons.grid_on,
      ),
      MenuItem(
        id: 'mgr.roster',
        title: 'Team Roster Grid',
        subtitle: 'Tap a day to change, hold to swap',
        icon: Icons.calendar_view_month,
      ),
      MenuItem(
        id: 'mgr.training',
        title: 'Manager Training Responsibility',
        subtitle: 'Conduct assigned training and submit to HR',
        icon: Icons.cast_for_education,
      ),
    ]));
  }

  if (user.isHr || user.isCeo) {
    groups.addAll(const [
      MenuGroup('Overview', [
        MenuItem(
          id: 'overview.factory',
          title: 'Factory Status',
          subtitle: 'Live plant manpower, machines and department status',
          icon: Icons.factory_outlined,
        ),
        MenuItem(
          id: 'overview.today',
          title: "Today's Employee Status",
          subtitle: 'Present / leave / absent / not checked-in list',
          icon: Icons.groups_outlined,
        ),
        MenuItem(
          id: 'overview.celebrations',
          title: 'Celebrations',
          subtitle: 'Birthdays and work anniversaries today',
          icon: Icons.cake_outlined,
        ),
        MenuItem(
          id: 'ceo.dashboard',
          title: 'CEO Dashboard',
          subtitle: 'Company attendance and training overview',
          icon: Icons.insights_outlined,
        ),
      ]),
      MenuGroup('Employees', [
        MenuItem(
          id: 'emp.master',
          title: 'Employee Directory',
          subtitle: 'Search, add, edit, activate / deactivate',
          icon: Icons.badge_outlined,
        ),
        MenuItem(
          id: 'emp.logins',
          title: 'Employee Logins & Reset',
          subtitle: 'Admin only: login usernames and temporary passwords',
          icon: Icons.lock_reset,
          adminOnly: true,
        ),
        MenuItem(
          id: 'emp.workprofile',
          title: 'Work & Personal Profile',
          subtitle: 'Department, shift, machine, skill and leave eligibility',
          icon: Icons.assignment_ind_outlined,
        ),
        MenuItem(
          id: 'emp.profilechanges',
          title: 'Profile Change Approvals',
          subtitle: 'Review employee-submitted profile changes',
          icon: Icons.rule,
        ),
        MenuItem(
          id: 'emp.org',
          title: 'Organisation Structure',
          subtitle: 'Hierarchy from reporting-manager mapping',
          icon: Icons.account_tree_outlined,
        ),
        MenuItem(
          id: 'emp.bulkdob',
          title: 'Bulk DOB Upload',
          subtitle: 'CSV update of missing DOB by employee code',
          icon: Icons.upload_file,
        ),
      ]),
      MenuGroup('Attendance', [
        MenuItem(
          id: 'att.missout',
          title: 'Missed Check-out Requests',
          subtitle: 'Approve, edit time or reject; overtime or comp off',
          icon: Icons.logout,
        ),
        MenuItem(
          id: 'att.exceptions',
          title: 'Attendance Exceptions',
          subtitle: 'Open too long / very long shifts',
          icon: Icons.warning_amber_outlined,
        ),
        MenuItem(
          id: 'att.register',
          title: 'Attendance Register',
          subtitle: 'All IN/OUT sessions; corrections with audit log',
          icon: Icons.list_alt,
        ),
        MenuItem(
          id: 'att.reconcile',
          title: 'Month-end Reconciliation',
          subtitle: 'Finalise attendance, LOP, payable days and OT',
          icon: Icons.fact_check_outlined,
        ),
        MenuItem(
          id: 'att.calendar',
          title: 'Attendance Calendar',
          subtitle: 'Admin only: one employee month view',
          icon: Icons.calendar_month,
          adminOnly: true,
        ),
        MenuItem(
          id: 'att.late',
          title: 'Late Comers (Top 10)',
          subtitle: 'Current month, ranked by late arrivals',
          icon: Icons.timer_outlined,
        ),
        MenuItem(
          id: 'att.mode',
          title: 'Outstation / Attendance Mode',
          subtitle: 'Exclude approved outstation employees from absence alerts',
          icon: Icons.travel_explore,
        ),
        MenuItem(
          id: 'att.kiosk',
          title: 'Gate Kiosk',
          subtitle: 'Kiosk logins, PINs, report, ID cards',
          icon: Icons.tablet_android,
        ),
      ]),
      MenuGroup('Shift & Workforce', [
        MenuItem(
          id: 'roster.patterns',
          title: 'Shift Pattern Setup',
          subtitle: 'General or Day/Night rotation with fixed week off',
          icon: Icons.repeat,
        ),
        MenuItem(
          id: 'roster.grid',
          title: 'Team Roster Grid',
          subtitle: 'Month view of all employees',
          icon: Icons.view_module_outlined,
        ),
        MenuItem(
          id: 'roster.monthly',
          title: 'Monthly Shift Roster',
          subtitle: 'One employee month calendar',
          icon: Icons.calendar_today_outlined,
        ),
        MenuItem(
          id: 'roster.tomorrow',
          title: 'Tomorrow Roster',
          subtitle: "Preview of tomorrow's shift plan",
          icon: Icons.wb_twilight_outlined,
        ),
        MenuItem(
          id: 'workforce.replace',
          title: 'Replacement / Temporary Move',
          subtitle: 'Re-allocate manpower for today with history',
          icon: Icons.swap_horiz,
        ),
      ]),
      MenuGroup('Leave', [
        MenuItem(
          id: 'leave.manage',
          title: 'Leave Approvals',
          subtitle: 'Review / approve leave; balances and opening balance',
          icon: Icons.approval,
        ),
        MenuItem(
          id: 'leave.direct',
          title: 'Direct Leave Entry',
          subtitle: 'Enter approved CL, EL, Comp Off or LOP',
          icon: Icons.edit_calendar,
        ),
        MenuItem(
          id: 'leave.compoff',
          title: 'Comp Off Approvals',
          subtitle: 'Approve or reject weekly-off / extra-work claims',
          icon: Icons.offline_bolt_outlined,
        ),
        MenuItem(
          id: 'leave.encash',
          title: 'EL Encashment',
          subtitle: 'Bulk post Earned Leave encashment',
          icon: Icons.payments_outlined,
          adminOnly: true,
        ),
      ]),
      MenuGroup('Payroll', [
        MenuItem(
          id: 'pay.salary',
          title: 'Salary Master',
          subtitle: 'Salary components, OT rate, PF/ESI/PT/TDS, bank details',
          icon: Icons.payments,
        ),
        MenuItem(
          id: 'pay.statutory',
          title: 'Statutory Setup (EPF / ESI)',
          subtitle: 'EPF exceed, Admin fixed EPF, EPF / ESI rules',
          icon: Icons.gavel_outlined,
        ),
        MenuItem(
          id: 'pay.reconcile',
          title: 'Payroll Attendance Reconciliation',
          subtitle: 'Payable days review before salary processing',
          icon: Icons.rule_folder_outlined,
        ),
        MenuItem(
          id: 'pay.csv',
          title: 'Attendance & OT CSV Import',
          subtitle: 'Upload employee_code, payable_days and ot_hours',
          icon: Icons.table_view,
        ),
        MenuItem(
          id: 'pay.process',
          title: 'Process Payroll',
          subtitle: 'Calculate earnings, OT and deductions',
          icon: Icons.calculate_outlined,
        ),
        MenuItem(
          id: 'pay.register',
          title: 'Payroll Register & Lock',
          subtitle: 'Review payroll, payslips and final salary lock',
          icon: Icons.lock_outline,
        ),
        MenuItem(
          id: 'pay.bank',
          title: 'Bank Salary Statement',
          subtitle: 'Bank account / IFSC / net salary month-wise',
          icon: Icons.account_balance_outlined,
        ),
      ]),
      MenuGroup('Training', [
        MenuItem(
          id: 'train.manage',
          title: 'Training Management',
          subtitle: 'Topics, calendar, sessions, verification, retraining',
          icon: Icons.menu_book_outlined,
        ),
        MenuItem(
          id: 'train.dashboard',
          title: 'Training Dashboard',
          subtitle: 'Training KPIs, hours and compliance',
          icon: Icons.dashboard_customize_outlined,
        ),
      ]),
      MenuGroup('Communication', [
        MenuItem(
          id: 'comm.announcements',
          title: 'HR Announcements',
          subtitle: 'Publish a message shown once on every employee home page',
          icon: Icons.campaign_outlined,
        ),
      ]),
      MenuGroup('Reports', [
        MenuItem(
          id: 'reports.downloads',
          title: 'HR Downloads & MIS',
          subtitle: 'Leave, comp off, attendance and monthly MIS',
          icon: Icons.download_outlined,
        ),
      ]),
      MenuGroup('Masters & Settings', [
        MenuItem(
          id: 'set.holidays',
          title: 'Holiday Calendar',
          subtitle: 'Government & local holiday master',
          icon: Icons.beach_access_outlined,
        ),
        MenuItem(
          id: 'set.machines',
          title: 'Machine / Work Area Master',
          subtitle: 'Machines, work areas and manpower requirement',
          icon: Icons.precision_manufacturing_outlined,
        ),
        MenuItem(
          id: 'set.profilecontrol',
          title: 'Employee Profile Edit Control',
          subtitle: 'Enable or lock employee profile self-edit',
          icon: Icons.toggle_on_outlined,
        ),
        MenuItem(
          id: 'set.dob',
          title: 'DOB Self-Update Control',
          subtitle: 'Enable or lock employee self-entry of Date of Birth',
          icon: Icons.cake,
        ),
      ]),
    ]);
  }

  return [
    for (final group in groups)
      MenuGroup(
        group.title,
        [
          for (final item in group.items)
            if (!item.adminOnly || user.isAdmin) item,
        ],
      ),
  ].where((g) => g.items.isNotEmpty).toList();
}
