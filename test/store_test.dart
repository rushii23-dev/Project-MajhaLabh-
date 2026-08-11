// Covers lib/store.dart. The point of these is the failure modes: a user who
// upgrades the app, or whose stored blob got truncated, must land on a working
// first-run screen rather than a crash loop.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:majhalabh/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('reads back what it wrote', () async {
    final store = Store();
    await store.write({
      'lang': 'mr',
      'profile': {
        'ageBand': '21to40',
        'situations': ['widow']
      },
    });

    final read = await Store().read();
    expect(read['lang'], 'mr');
    expect(read['profile']['ageBand'], '21to40');
    expect(read['profile']['situations'], ['widow']);
  });

  test('stamps the schema version on write', () async {
    await Store().write({'lang': 'en'});
    expect((await Store().read())['v'], Store.schemaVersion);
  });

  test('first run reads as empty, not as an error', () async {
    expect(await Store().read(), isEmpty);
  });

  test('a blob from another schema version is discarded, not half-read',
      () async {
    SharedPreferences.setMockInitialValues({
      'majhalabh': jsonEncode({'v': Store.schemaVersion + 1, 'lang': 'mr'}),
    });
    expect(await Store().read(), isEmpty);
  });

  test('unversioned legacy data is discarded', () async {
    SharedPreferences.setMockInitialValues({
      'majhalabh': jsonEncode({'lang': 'mr'}),
    });
    expect(await Store().read(), isEmpty);
  });

  test('truncated JSON does not throw', () async {
    SharedPreferences.setMockInitialValues({'majhalabh': '{"v":1,"lang":'});
    expect(await Store().read(), isEmpty);
  });

  test('a JSON value that is not an object does not throw', () async {
    SharedPreferences.setMockInitialValues({'majhalabh': '"just a string"'});
    expect(await Store().read(), isEmpty);
  });

  test('clear really removes it', () async {
    final store = Store();
    await store.write({'lang': 'mr', 'profile': {'socialCategory': 'scst'}});
    await store.clear();
    expect(await store.read(), isEmpty);
  });
}
