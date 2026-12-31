import 'package:dppl_hrms/logic/encashment_rules.dart';
import 'package:dppl_hrms/logic/login_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps username to dpplhrms.local email', () {
    expect(toAuthEmail('DPPL-S170'), 'dppl-s170@dpplhrms.local');
    expect(toAuthEmail('hr@devendranplastic.com'), 'hr@devendranplastic.com');
    expect(validateLoginId('ab'), isNotNull);
    expect(validateLoginId('dppl-s170'), isNull);
  });

  test('rejects encashment above available EL', () {
    final rows = previewEncashment([
      EncashmentRowInput(employeeCode: 'E1', days: 5, availableEl: 3),
      EncashmentRowInput(employeeCode: 'E2', days: 2, availableEl: 4),
    ]);
    expect(rows[0].ok, isFalse);
    expect(rows[1].ok, isTrue);
  });

  test('popup window is inclusive and honours acknowledgement', () {
    expect(
      noticeVisibleOn(
        today: DateTime(2027, 1, 1),
        encashmentDate: DateTime(2027, 1, 1),
        showUntil: DateTime(2027, 1, 7),
        acknowledged: false,
      ),
      isTrue,
    );
    expect(
      noticeVisibleOn(
        today: DateTime(2027, 1, 7),
        encashmentDate: DateTime(2027, 1, 1),
        showUntil: DateTime(2027, 1, 7),
        acknowledged: false,
      ),
      isTrue,
    );
    expect(
      noticeVisibleOn(
        today: DateTime(2027, 1, 8),
        encashmentDate: DateTime(2027, 1, 1),
        showUntil: DateTime(2027, 1, 7),
        acknowledged: false,
      ),
      isFalse,
    );
    expect(
      noticeVisibleOn(
        today: DateTime(2027, 1, 3),
        encashmentDate: DateTime(2027, 1, 1),
        showUntil: DateTime(2027, 1, 7),
        acknowledged: true,
      ),
      isFalse,
    );
  });
}
