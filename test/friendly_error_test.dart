import 'package:acadmix_app/core/utils/friendly_error.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps auth and network errors to readable messages', () {
    expect(friendlyError(Exception('Invalid login credentials')),
        contains('Incorrect email or password'));
    expect(friendlyError('SocketException: Failed host lookup'),
        contains('No internet connection'));
    expect(
        friendlyError(
            'PostgrestException(message: Select valid, distinct term courses, code: P0001)'),
        contains('valid, different courses'));
  });

  test('never leaks raw exception text', () {
    final msg = friendlyError(Exception('{"secret":"x"}'));
    expect(msg, isNot(contains('secret')));
  });
}
