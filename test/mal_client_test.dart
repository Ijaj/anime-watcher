import 'dart:typed_data';

import 'package:anime_watcher/services/mal_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records every request and answers with [respond]; never touches the network.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter([ResponseBody Function(RequestOptions options)? respond])
    : _respond = respond ?? ((_) => ResponseBody.fromString('{"data": []}', 200, headers: _json));

  static const _json = {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  };

  final ResponseBody Function(RequestOptions options) _respond;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return _respond(options);
  }

  @override
  void close({bool force = false}) {}
}

/// A Dio wired like the production one: the client ID lives in the headers.
Dio _dioFor(_FakeAdapter adapter, String clientId) =>
    Dio(BaseOptions(baseUrl: 'https://api.myanimelist.net/v2', headers: {'X-MAL-Client-ID': clientId}))
      ..httpClientAdapter = adapter;

void main() {
  group('without a client ID', () {
    test('hasClientId is false for empty and blank IDs', () {
      expect(MalClient(dio: _dioFor(_FakeAdapter(), '')).hasClientId, isFalse);
      expect(MalClient(dio: _dioFor(_FakeAdapter(), '   ')).hasClientId, isFalse);
    });

    test('search and details throw MalNoClientIdException without sending a request', () async {
      final adapter = _FakeAdapter((_) => fail('no request should be made without a client ID'));
      final client = MalClient(dio: _dioFor(adapter, ''));

      await expectLater(client.search('frieren'), throwsA(isA<MalNoClientIdException>()));
      await expectLater(client.details(52991), throwsA(isA<MalNoClientIdException>()));
      expect(adapter.requests, isEmpty);
    });

    test('the exception is a MalException with the S4 message', () {
      const e = MalNoClientIdException();
      expect(e, isA<MalException>());
      expect(e.message, 'Add a MyAnimeList client ID in Settings to fetch covers and details.');
      expect(e.toString(), e.message);
    });
  });

  test('setting clientId flips hasClientId and the header sent with later requests', () async {
    final adapter = _FakeAdapter();
    final client = MalClient(dio: _dioFor(adapter, ''));
    expect(client.hasClientId, isFalse);

    client.clientId = 'abc123';
    expect(client.clientId, 'abc123');
    expect(client.hasClientId, isTrue);
    await client.search('frieren');
    expect(adapter.requests.single.headers['X-MAL-Client-ID'], 'abc123');

    client.clientId = '  ';
    expect(client.hasClientId, isFalse);
    await expectLater(client.search('frieren'), throwsA(isA<MalNoClientIdException>()));
    expect(adapter.requests, hasLength(1), reason: 'the blank ID must not reach the network');
  });

  group('rejected client ID', () {
    for (final status in [401, 403]) {
      test('HTTP $status maps to the S7 message on search', () async {
        final client = MalClient(dio: _dioFor(_FakeAdapter((_) => ResponseBody.fromString('{}', status)), 'bad-id'));

        await expectLater(
          client.search('frieren'),
          throwsA(
            isA<MalException>().having(
              (e) => e.message,
              'message',
              'MyAnimeList rejected the client ID. Check it in Settings.',
            ),
          ),
        );
      });

      test('HTTP $status maps to the S7 message on details', () async {
        final client = MalClient(dio: _dioFor(_FakeAdapter((_) => ResponseBody.fromString('{}', status)), 'bad-id'));

        await expectLater(
          client.details(1),
          throwsA(
            isA<MalException>().having(
              (e) => e.message,
              'message',
              'MyAnimeList rejected the client ID. Check it in Settings.',
            ),
          ),
        );
      });
    }
  });
}
