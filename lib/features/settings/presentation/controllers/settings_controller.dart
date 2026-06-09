import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

enum MultiNumberSendMode {
  primaryOnly,
  askEveryTime,
}

class SettingsController extends GetxController {
  static const _boxKeyMultiNumberMode = 'multi_number_send_mode';

  final _box = GetStorage();

  late final Rx<MultiNumberSendMode> multiNumberSendMode;

  @override
  void onInit() {
    super.onInit();

    final raw = _box.read<String>(_boxKeyMultiNumberMode);
    multiNumberSendMode = Rx<MultiNumberSendMode>(
      _decodeMode(raw) ?? MultiNumberSendMode.askEveryTime,
    );

    ever<MultiNumberSendMode>(multiNumberSendMode, (mode) {
      _box.write(_boxKeyMultiNumberMode, mode.name);
    });
  }

  MultiNumberSendMode? _decodeMode(String? raw) {
    if (raw == null) return null;
    for (final m in MultiNumberSendMode.values) {
      if (m.name == raw) return m;
    }
    return null;
  }
}

