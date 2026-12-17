import 'package:flutter_test/flutter_test.dart';
import 'package:loopdrift/features/kiosk/kiosk_controller.dart';

void main() {
  test('hides the chrome after three idle seconds', () {
    final kiosk = KioskController()..enter();

    expect(kiosk.isChromeVisible, isTrue);
    expect(kiosk.tick(const Duration(seconds: 2)), KioskAction.none);
    expect(kiosk.tick(const Duration(seconds: 1)), KioskAction.hideChrome);
    expect(kiosk.isChromeVisible, isFalse);
  });

  test('interaction reveals the chrome and resets the timer', () {
    final kiosk = KioskController()..enter();
    kiosk.tick(const Duration(seconds: 3));

    kiosk.interact();
    expect(kiosk.isChromeVisible, isTrue);
    expect(kiosk.tick(const Duration(seconds: 2)), KioskAction.none);
  });

  test('exit always leaves kiosk mode', () {
    final kiosk = KioskController()..enter();

    expect(kiosk.requestExit(), KioskAction.exit);
    expect(kiosk.isActive, isFalse);
  });

  test('inactive kiosk ignores ticks and exit', () {
    final kiosk = KioskController();

    expect(kiosk.tick(const Duration(minutes: 5)), KioskAction.none);
    expect(kiosk.requestExit(), KioskAction.none);
  });
}
