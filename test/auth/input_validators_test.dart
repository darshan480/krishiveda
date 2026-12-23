import 'package:flutter_test/flutter_test.dart';
import 'package:krishiveda/core/utils/input_validators.dart';

void main() {
  test('Email validation accepts valid addresses and rejects invalid ones', () {
    expect(InputValidators.validateEmail('farmer@krishiveda.org'), isNull);
    expect(InputValidators.validateEmail('  test.user+1@domain.co.in '), isNull);
    expect(InputValidators.validateEmail(''), isNotNull);
    expect(InputValidators.validateEmail('not-an-email'), isNotNull);
    expect(InputValidators.validateEmail('a@b'), isNotNull);
  });

  test('Password and confirmation validation enforce length and match', () {
    expect(InputValidators.validatePassword('SecurePass1'), isNull);
    expect(InputValidators.validatePassword('short'), isNotNull);
    expect(InputValidators.validatePassword(''), isNotNull);

    expect(
      InputValidators.validateConfirmPassword('SecurePass1', 'SecurePass1'),
      isNull,
    );
    expect(
      InputValidators.validateConfirmPassword('Mismatch123', 'SecurePass1'),
      isNotNull,
    );
  });

  test('Full name and optional phone validation work correctly', () {
    expect(InputValidators.validateFullName('Darshan'), isNull);
    expect(InputValidators.validateFullName('A'), isNotNull);
    expect(InputValidators.validateFullName('   '), isNotNull);

    expect(InputValidators.validateOptionalPhone(''), isNull);
    expect(InputValidators.validateOptionalPhone('+91 9876543210'), isNull);
    expect(InputValidators.validateOptionalPhone('abc'), isNotNull);
  });
}
