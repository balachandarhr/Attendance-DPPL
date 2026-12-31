# Dppl-HRMS parity checklist

Reference: compiled live web app `dppl_hrms` 1.10.0+19 at https://dpplhrms.netlify.app/ and its Supabase calls.

Status key:

- **Rebuilt**: screen exists and calls the same table/RPC names found in the live build.
- **Partial**: screen exists, but some live workflow details could not be recovered from the compiled app.
- **Not reproduced**: listed for the owner; needs live credentials or original SQL to finish.

| Area | Live feature | Status | Notes |
| --- | --- | --- | --- |
| Auth | Username or email login | Rebuilt | Username maps to `@dpplhrms.local` |
| Auth | Role load from `profiles.role` | Rebuilt | Roles: employee, manager, hr, admin, ceo, factory_manager |
| Auth | Kiosk detection via `kiosk_whoami` | Rebuilt | Opens Gate Kiosk punch screen |
| Auth | Mobile OTP password reset | Partial | Login page documents the live rule; OTP send/verify UI is not fully rebuilt |
| Employee | Today at DPPL / Mark Attendance | Rebuilt | Home cards, balances, announcements |
| Employee | Scan Gate QR + GPS | Partial | Camera scan and `mark_attendance_scan`; device permissions vary by browser |
| Employee | My Attendance History | Rebuilt | `attendance_sessions` |
| Employee | Apply Leave | Rebuilt | `leave_types`, `submit_employee_leave`, DPPL-W hides CL |
| Employee | My Leave Balance | Rebuilt | `leave_balance_summary` |
| Employee | My Comp Off | Partial | Summary + claim RPC; eligible-date picker is simplified |
| Employee | My Payslips | Rebuilt | `payroll_items` |
| Employee | My Profile / change password | Partial | Profile fields and password update; photo and mobile OTP are partial |
| Employee | My Training / QR / assessment | Partial | Assigned training list; conduct/assessment workflow is partial |
| Employee | Announcement on home | Partial | Shows active `hr_announcements`; one-time close store not fully rebuilt |
| Employee | EL encashment popup | Rebuilt | New feature; needs additive migration |
| Manager | Team Leave Approvals | Rebuilt | Manager-only approval path |
| Manager | Team Attendance Regularization | Partial | Daily summary grid |
| Manager | Team Roster Grid / Monthly Roster | Partial | Roster tables listed; tap/hold swap not fully rebuilt |
| Manager | Team Machine / Work Allocation | Partial | Covered under workforce screens |
| Manager | Manager Training Responsibility | Partial | Training schedule list |
| HR/Admin | Factory Status | Rebuilt | `v_daily_department_manpower_status` |
| HR/Admin | Today's Employee Status | Rebuilt | `v_attendance_daily_summary` |
| HR/Admin | Celebrations | Rebuilt | `today_employee_celebrations` |
| HR/Admin | Employee Directory | Partial | Search/list; add/edit/deactivate forms are partial |
| Admin | Employee Logins & Reset | Partial | `hr_admin_employee_logins`; password reset Edge Function not rebuilt |
| HR/Admin | Work & Personal Profile | Partial | Directory view |
| HR/Admin | Profile Change Approvals | Partial | `list_pending_profile_changes` |
| HR/Admin | Organisation Structure | Rebuilt | Reporting-manager listing |
| HR/Admin | Bulk DOB Upload | Partial | CSV paste to `hr_bulk_update_employee_dob` |
| HR/Admin | Missed Check-out Requests | Partial | List only; approve/edit/reject actions partial |
| HR/Admin | Attendance Exceptions | Partial | List only |
| HR/Admin | Attendance Register | Rebuilt | Session list |
| HR/Admin | Month-end Reconciliation | Partial | Refresh RPC + list |
| Admin | Attendance Calendar | Partial | Daily summary list |
| HR/Admin | Late Comers (Top 10) | Partial | RPC wired; ranking UI simplified |
| HR/Admin | Outstation / Attendance Mode | Partial | Mode listing |
| HR/Admin | Gate Kiosk admin | Partial | `kiosk_list_devices`; PIN slips / ID cards partial |
| HR/Admin | Shift Pattern Setup | Partial | Pattern table list |
| HR/Admin | Tomorrow Roster | Rebuilt | Next-day roster rows |
| HR/Admin | Replacement / Temporary Move | Partial | Allocation history list |
| HR/Admin | Leave Approvals + opening balance | Rebuilt | Approvals and CL/EL opening balance |
| HR/Admin | Direct Leave Entry | Rebuilt | `hr_direct_leave_entry` |
| HR/Admin | Comp Off Approvals | Partial | Claim list; approve/reject buttons partial |
| Admin/HR | EL Encashment | Rebuilt | New feature |
| HR/Admin | Salary Master | Rebuilt | `v_salary_master_admin` |
| HR/Admin | Statutory Setup | Partial | Rules list |
| HR/Admin | Payroll Attendance Reconciliation | Partial | Shared reconciliation action |
| HR/Admin | Attendance & OT CSV Import | Partial | CSV paste |
| HR/Admin | Process Payroll | Partial | `process_payroll` |
| HR/Admin | Payroll Register & Lock | Partial | Period list; lock/unlock buttons partial |
| HR/Admin | Bank Salary Statement | Partial | Payroll items list |
| HR/Admin | Training Management | Partial | Schedule list |
| HR/Admin | Training Dashboard | Partial | Participation view |
| CEO | CEO Dashboard / Training Dashboard | Partial | Monthly analysis view |
| HR/Admin | HR Announcements | Rebuilt | Publish and list |
| HR/Admin | HR Downloads & MIS | Partial | Calls live download RPCs |
| HR/Admin | Holiday Calendar | Rebuilt | `company_holidays` |
| HR/Admin | Machine / Work Area Master | Rebuilt | `machines` |
| HR/Admin | Profile Edit Control | Rebuilt | Getter/setter RPCs |
| HR/Admin | DOB Self-Update Control | Rebuilt | Getter/setter RPCs |
| Theme | Corporate navy/grey | Rebuilt | Centralised in `lib/theme/app_theme.dart` |

## Could not reproduce exactly

- Pixel-level layout of the lost Flutter source.
- Exact RPC argument lists where the compiled names were incomplete.
- Edge Functions such as `update-my-login` and employee login creation.
- Full payroll calculation, training assessment, kiosk PIN slips, and ID-card printing.
- Live signed-in screenshots, because this rebuild has no employee passwords and must not write to production.
