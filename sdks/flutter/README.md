# Tessera Flutter prototype

This package contains the Dart client and widgets. The [example](../examples/flutter/lib/main.dart) uses a reserved, non-routable demo address. For local development, configure a compatible test server through `coreNodeUrl`. The client calls the legacy lookup and registration endpoints without organization credentials. Live service compatibility and end-to-end caller verification remain untested.

Run `flutter pub get` and `flutter test` from this directory to check offline initialization. To analyze the example, run `flutter pub get` and `dart analyze lib` in `../examples/flutter`.
