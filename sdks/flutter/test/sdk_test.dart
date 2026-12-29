import 'package:flutter_test/flutter_test.dart';
import 'package:tessera_flutter/tessera_flutter.dart';

void main() {
  test('initializes the shared client without network access', () async {
    const config = TesseraConfig(coreNodeUrl: 'https://example.invalid');
    final client = await TesseraClient.initialize(config);
    expect(TesseraClient.instance, same(client));
  });
}
