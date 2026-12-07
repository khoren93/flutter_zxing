// What the app measures of itself, as the system counts it.
import 'dart:io';

export 'works_native.dart'
    show cpuSeconds, deviceModel, energyCounted, energyJoules, trimMemory;

/// Whether [cpuSeconds] is the CPU time of the app: it is, here.
const cpuCounted = true;

/// The app's resident memory now, in bytes.
int memoryBytes() => ProcessInfo.currentRss;

/// Whether [memoryBytes] counts here.
const memoryCounted = true;

/// The system and its version.
String systemName() =>
    '${Platform.operatingSystem} ${Platform.operatingSystemVersion}';
