class EncashmentRowInput {
  EncashmentRowInput({
    required this.employeeCode,
    required this.days,
    required this.availableEl,
  });

  final String employeeCode;
  final double days;
  final double availableEl;
}

class EncashmentRowResult {
  EncashmentRowResult({
    required this.employeeCode,
    required this.days,
    required this.ok,
    this.error,
  });

  final String employeeCode;
  final double days;
  final bool ok;
  final String? error;
}

/// Client-side preview of bulk EL encashment. The database RPC is the authority.
List<EncashmentRowResult> previewEncashment(List<EncashmentRowInput> rows) {
  return [
    for (final row in rows)
      if (row.employeeCode.trim().isEmpty)
        EncashmentRowResult(
          employeeCode: row.employeeCode,
          days: row.days,
          ok: false,
          error: 'Employee code is required.',
        )
      else if (row.days <= 0)
        EncashmentRowResult(
          employeeCode: row.employeeCode,
          days: row.days,
          ok: false,
          error: 'Encash days must be greater than zero.',
        )
      else if (row.days > row.availableEl)
        EncashmentRowResult(
          employeeCode: row.employeeCode,
          days: row.days,
          ok: false,
          error:
              'Cannot encash ${row.days} day(s); available EL is ${row.availableEl}.',
        )
      else
        EncashmentRowResult(
          employeeCode: row.employeeCode,
          days: row.days,
          ok: true,
        ),
  ];
}

bool noticeVisibleOn({
  required DateTime today,
  required DateTime encashmentDate,
  required DateTime showUntil,
  required bool acknowledged,
}) {
  if (acknowledged) return false;
  final day = DateTime(today.year, today.month, today.day);
  final start = DateTime(encashmentDate.year, encashmentDate.month, encashmentDate.day);
  final end = DateTime(showUntil.year, showUntil.month, showUntil.day);
  return !day.isBefore(start) && !day.isAfter(end);
}

String formatEncashmentNotice({
  required DateTime encashmentDate,
  required num days,
  required num remainingEl,
}) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final date =
      '${encashmentDate.day.toString().padLeft(2, '0')} ${months[encashmentDate.month - 1]} ${encashmentDate.year}';
  final dayLabel = days == 1 ? 'day' : 'days';
  return 'EL encashed on $date: $days $dayLabel. Remaining EL balance: $remainingEl days';
}
