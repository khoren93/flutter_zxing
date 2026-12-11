import 'package:zxscanner/platform/scan_caller.dart';

/// Another app waiting for a code, or none when [waiting] is `null`.
class FakeScanCaller implements ScanCaller {
  FakeScanCaller({this.waiting});

  final ScanRequest? waiting;

  /// What went back to the app.
  final List<ScanReply> replies = <ScanReply>[];

  /// How many times it was told nothing was scanned.
  int cancels = 0;

  @override
  Future<ScanRequest?> request() async => waiting;

  @override
  Future<void> reply(ScanReply reply) async => replies.add(reply);

  @override
  Future<void> cancel() async => cancels++;
}
