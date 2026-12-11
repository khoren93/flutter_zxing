import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/import/import_models.dart';
import 'shared/shared_files.dart' as shared;

/// Takes the files and text shared to the app from another one, each
/// once. On the web they come through the service worker (Web Share
/// Target); elsewhere sharing arrives by other ways (C5-02).
typedef TakeShared = Future<List<ImportFile>> Function();

/// The system's shared files; tests put a fake in its place.
final Provider<TakeShared> sharedFilesProvider = Provider<TakeShared>(
  (Ref ref) => shared.takeSharedFiles,
);
