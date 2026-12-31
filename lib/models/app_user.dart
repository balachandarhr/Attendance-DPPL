class AppUser {
  AppUser({
    required this.id,
    required this.role,
    required this.fullName,
    this.employeeCode,
    this.designation,
    this.departmentId,
    this.email,
    this.isKiosk = false,
    this.raw = const {},
  });

  final String id;
  final String role;
  final String fullName;
  final String? employeeCode;
  final String? designation;
  final String? departmentId;
  final String? email;
  final bool isKiosk;
  final Map<String, dynamic> raw;

  bool get isAdmin => role == 'admin';
  bool get isHr => role == 'hr' || role == 'admin';
  bool get isManager =>
      role == 'manager' || role == 'factory_manager' || isHr;
  bool get isCeo => role == 'ceo' || role == 'factory_manager';
  bool get isEmployeeLike =>
      role == 'employee' || role == 'manager' || role == 'factory_manager';

  factory AppUser.fromProfile(Map<String, dynamic> row, {String? email}) {
    return AppUser(
      id: '${row['id']}',
      role: '${row['role'] ?? 'employee'}'.toLowerCase(),
      fullName: '${row['full_name'] ?? row['employee_code'] ?? 'User'}',
      employeeCode: row['employee_code']?.toString(),
      designation: row['designation']?.toString(),
      departmentId: row['department_id']?.toString(),
      email: email,
      isKiosk: row['is_kiosk'] == true,
      raw: row,
    );
  }
}
