import 'package:dppl_hrms/logic/login_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('login validation accepts live-app username pattern', () {
    expect(validateLoginId('dppl-s170'), isNull);
  });
}
