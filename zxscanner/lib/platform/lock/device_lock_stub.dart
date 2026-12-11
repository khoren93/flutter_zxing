import 'package:flutter/foundation.dart';

import '../device_lock.dart';

/// Browsers have no device lock the app can ask.
DeviceLock systemDeviceLock(TargetPlatform platform) => const NoDeviceLock();
