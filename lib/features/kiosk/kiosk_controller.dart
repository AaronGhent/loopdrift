enum KioskAction { none, hideChrome, exit }

class KioskController {
  KioskController({this.hideChromeAfter = const Duration(seconds: 3)});

  final Duration hideChromeAfter;

  bool _active = false;
  bool _chromeVisible = true;
  Duration _idle = Duration.zero;

  bool get isActive => _active;
  bool get isChromeVisible => _chromeVisible;

  void enter() {
    _active = true;
    _chromeVisible = true;
    _idle = Duration.zero;
  }

  void interact() {
    if (!_active) return;
    _idle = Duration.zero;
    _chromeVisible = true;
  }

  KioskAction tick(Duration delta) {
    if (!_active || !_chromeVisible) return KioskAction.none;
    _idle += delta;
    if (_idle >= hideChromeAfter) {
      _chromeVisible = false;
      return KioskAction.hideChrome;
    }
    return KioskAction.none;
  }

  KioskAction requestExit() {
    if (!_active) return KioskAction.none;
    _active = false;
    return KioskAction.exit;
  }
}
