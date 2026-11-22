import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motopart_admin/core/api.dart';

void main() {
  test(
    'fetches CSRF before login and rotates it before later mutations',
    () async {
      final requests = <http.Request>[];
      var tokens = 0;
      final api = BackendApi(
        baseUrl: 'https://admin.test/api/v1/admin',
        client: MockClient((r) async {
          requests.add(r);
          if (r.url.path.endsWith('/csrf')) {
            return http.Response(
              jsonEncode({'token': 'csrf-${++tokens}'}),
              200,
            );
          }
          if (r.url.path.endsWith('/login')) {
            expect(r.headers['X-CSRF-TOKEN'], 'csrf-1');
            expect(jsonDecode(r.body), {
              'username': 'owner',
              'password': 'secret',
            });
            return http.Response('{}', 200);
          }
          expect(r.headers['X-CSRF-TOKEN'], 'csrf-2');
          return http.Response('', 204);
        }),
      );
      await api.request(
        'POST',
        'auth/login',
        data: {'username': 'owner', 'password': 'secret'},
      );
      await api.request(
        'PATCH',
        'posts/1/status',
        data: {'status': 'APPROVED', 'version': 1},
      );
      expect(requests.map((r) => r.url.path), [
        '/api/v1/admin/auth/csrf',
        '/api/v1/admin/auth/login',
        '/api/v1/admin/auth/csrf',
        '/api/v1/admin/posts/1/status',
      ]);
    },
  );
  test('403 and 409 remain errors and 401 invalidates identity', () async {
    for (final status in [401, 403, 409]) {
      var expired = false;
      final api =
          BackendApi(
              baseUrl: 'https://admin.test/api/v1/admin',
              client: MockClient(
                (r) async => http.Response('{"message":"rejected"}', status),
              ),
            )
            ..onUnauthorized = () {
              expired = true;
            };
      await expectLater(
        api.request('GET', 'posts'),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', status)),
      );
      expect(expired, status == 401);
    }
  });
  test('does not turn HTML error responses into successful data', () async {
    final api = BackendApi(
      baseUrl: 'https://admin.test/api/v1/admin',
      client: MockClient(
        (r) async => http.Response('<html>proxy error</html>', 502),
      ),
    );
    await expectLater(
      api.request('GET', 'dashboard'),
      throwsA(isA<ApiException>()),
    );
  });
  test(
    'preview moderation persists within the session and rejects stale writes',
    () async {
      final api = PreviewApi();
      final before = await api.request('GET', 'posts/MP-2401');
      await api.request(
        'PATCH',
        'posts/MP-2401/status',
        data: {
          'status': 'APPROVED',
          'version': before['version'],
          'reason': 'Reviewed',
        },
      );
      final filtered = await api.request(
        'GET',
        'posts',
        query: {'status': 'PENDING'},
      );
      expect(
        (filtered['items'] as List).any((r) => r['id'] == 'MP-2401'),
        false,
      );
      await expectLater(
        api.request(
          'PATCH',
          'posts/MP-2401/status',
          data: {'status': 'SUSPENDED', 'version': before['version']},
        ),
        throwsA(isA<ApiException>().having((e) => e.status, 'status', 409)),
      );
    },
  );
}
