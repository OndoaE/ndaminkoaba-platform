import 'package:flutter_test/flutter_test.dart';
import 'package:ndaminkoaba_app/core/utils/email_validator.dart';

void main() {
  group('isValidEmail', () {
    test('accepts ordinary addresses', () {
      for (final email in [
        'admin@ndaminkoaba.com',
        'etienne_ondoa@cabtal.org',
        'first.last+tag@mail.example.co.uk',
        '  padded@example.com  ',
      ]) {
        expect(isValidEmail(email), isTrue, reason: email);
      }
    });

    test('rejects numbers and other non-emails', () {
      for (final email in [
        '',
        '   ',
        '12345',
        '677123456',
        'abc',
        'user@',
        '@domain.com',
        'a@b',
        'user@domain',
        'a@b.c',
        'x@@y.com',
        'two words@example.com',
        'dot..dot@example.com',
        '.leading@example.com',
        'trailing.@example.com',
        'user@-bad.com',
      ]) {
        expect(isValidEmail(email), isFalse, reason: email);
      }
    });
  });
}
