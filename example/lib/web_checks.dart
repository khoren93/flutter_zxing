// The browser checks in one web build, so that `make web-test` builds the
// example twice (dart2js and dart2wasm) instead of once per check:
//
//   flutter build web -t lib/web_checks.dart [--wasm]
//   node tool/web_corpus_test.mjs example/build/web    the corpus (the page)
//   node tool/web_scanner_test.mjs example/build/web   the scanner (?check=scanner)
import 'corpus_web.dart' as corpus;
import 'scanner_web.dart' as scanner;

Future<void> main() async {
  if (Uri.base.queryParameters['check'] == 'scanner') {
    scanner.main();
  } else {
    await corpus.main();
  }
}
