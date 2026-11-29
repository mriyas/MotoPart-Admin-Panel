import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kDebugMode;

import 'http_client.dart' if (dart.library.js_interop) 'http_client_web.dart';

typedef Json = Map<String, dynamic>;

class ApiException implements Exception {
  final int status;
  final String message;
  ApiException(this.status, this.message);
  @override
  String toString() => message;
}

abstract class AdminApi {
  bool get isPreview;
  Future<dynamic> request(
    String method,
    String path, {
    Json? data,
    Json? query,
  });
  Future<Json> upload(String name, Uint8List bytes, String mime);
  Future<List<Json>> options(String resource, {Json? query}) async {
    final items = <Json>[];
    for (var page = 0; ; page++) {
      final result = await request(
        'GET',
        resource,
        query: {...?query, 'page': page, 'size': 100},
      );
      final batch = (result['items'] as List).cast<Json>();
      items.addAll(batch);
      if (items.length >= (result['total'] as int) || batch.isEmpty) {
        return items;
      }
    }
  }

  void close() {}
}

class BackendApi extends AdminApi {
  final String baseUrl;
  final http.Client client;
  String? _csrf;
  void Function()? onUnauthorized;
  BackendApi({String? baseUrl, http.Client? client})
    : baseUrl =
          baseUrl ??
          const String.fromEnvironment('API_BASE_URL'),
      client = client ?? createClient();
  @override
  bool get isPreview => false;
  Uri _uri(String path, [Json? query]) {
    final local =
        kDebugMode &&
        const ['localhost', '127.0.0.1', '::1'].contains(Uri.base.host);
    final configured = baseUrl.isNotEmpty
        ? baseUrl
        : local
        ? Uri(
            scheme: 'http',
            host: Uri.base.host,
            port: 8080,
            path: '/api/v1/admin',
          ).toString()
        : '/api/v1/admin';
    final base = Uri.base.resolve(
      configured.endsWith('/') ? configured : '$configured/',
    );
    final uri = base.resolve(path.startsWith('/') ? path.substring(1) : path);
    return uri.replace(
      queryParameters: query?.map((k, v) => MapEntry(k, '$v')),
    );
  }

  Future<void> _ensureCsrf() async {
    if (_csrf != null) return;
    final response = await client
        .get(_uri('auth/csrf'))
        .timeout(const Duration(seconds: 20));
    final json = _decode(response);
    _csrf = (json as Map)['token'] as String?;
    if (_csrf == null || _csrf!.isEmpty) {
      throw ApiException(502, 'The server did not provide a CSRF token.');
    }
  }

  dynamic _decode(http.Response response) {
    dynamic payload;
    if (response.statusCode == 401) {
      _csrf = null;
      onUnauthorized?.call();
    } else if (response.statusCode == 403) {
      _csrf = null;
    }
    if (response.body.isNotEmpty) {
      try {
        payload = jsonDecode(response.body);
      } catch (_) {
        throw ApiException(
          response.statusCode,
          response.statusCode == 404
              ? 'The admin service is unavailable. Please try again later.'
              : 'The server returned an unexpected response.',
        );
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        response.statusCode,
        payload is Map
            ? (payload['message'] ?? 'Request failed (${response.statusCode}).')
                  .toString()
            : 'Request failed (${response.statusCode}).',
      );
    }
    return payload;
  }

  @override
  Future<dynamic> request(
    String method,
    String path, {
    Json? data,
    Json? query,
  }) async {
    try {
      if (method != 'GET') await _ensureCsrf();
      final req = http.Request(method, _uri(path, query));
      req.headers['Accept'] = 'application/json';
      if (method != 'GET') req.headers['X-CSRF-TOKEN'] = _csrf!;
      if (data != null) {
        req.headers['Content-Type'] = 'application/json';
        req.body = jsonEncode(data);
      }
      final response = await http.Response.fromStream(
        await client.send(req).timeout(const Duration(seconds: 25)),
      );
      final result = _decode(response);
      if (path == 'auth/login' ||
          path == 'auth/logout' ||
          path == 'auth/change-password') {
        _csrf = null;
      }
      return result;
    } on TimeoutException {
      throw ApiException(0, 'The request timed out. Please try again.');
    } on http.ClientException {
      throw ApiException(
        0,
        'Cannot connect to the admin server. Check your connection and API configuration.',
      );
    }
  }

  @override
  Future<Json> upload(String name, Uint8List bytes, String mime) async {
    try {
      await _ensureCsrf();
      final req = http.MultipartRequest('POST', _uri('media'));
      req.headers['X-CSRF-TOKEN'] = _csrf!;
      req.fields['contentType'] = mime;
      req.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: name),
      );
      return Map<String, dynamic>.from(
        _decode(
          await http.Response.fromStream(
            await client.send(req).timeout(const Duration(seconds: 60)),
          ),
        ) as Map,
      );
    } on TimeoutException {
      throw ApiException(0, 'The upload timed out. Please try again.');
    } on http.ClientException {
      throw ApiException(0, 'Image upload failed. Check your connection.');
    }
  }

  @override
  void close() => client.close();
}

const catalogResources = [
  'vehicle-types',
  'makes',
  'models',
  'years',
  'series',
  'parts',
  'subparts',
  'cities',
];
const catalogLabels = [
  'Vehicle types',
  'Makes',
  'Models',
  'Years',
  'Series',
  'Parts',
  'Subparts',
  'Cities',
];
const parentFields = [
  'vehicleTypeId',
  'makeId',
  'modelId',
  'yearId',
  'seriesId',
  'partId',
];

/// Explicit, disposable preview data. This class never authenticates a real user.
class PreviewApi extends AdminApi {
  final Map<String, List<Json>> records = {};
  bool autoApproval = true;
  int _id = 100;
  PreviewApi() {
    const names = [
      [
        ('Car', 'سيارة'),
        ('Boat', 'قارب'),
        ('Bus', 'حافلة'),
        ('Van', 'شاحنة صغيرة'),
      ],
      [('Toyota', 'تويوتا'), ('Nissan', 'نيسان'), ('BMW', 'بي إم دبليو')],
      [
        ('Land Cruiser', 'لاند كروزر'),
        ('Patrol', 'باترول'),
        ('3 Series', 'الفئة الثالثة'),
      ],
      [('2024', '2024'), ('2023', '2023'), ('2022', '2022')],
      [('GXR', 'جي إكس آر'), ('VXR', 'في إكس آر')],
      [
        ('Engine & transmission', 'المحرك وناقل الحركة'),
        ('Body & exterior', 'الهيكل الخارجي'),
        ('Wheels & tires', 'العجلات والإطارات'),
      ],
      [('Alternator', 'مولد كهربائي'), ('Gearbox', 'علبة التروس')],
      [('Dubai', 'دبي'), ('Abu Dhabi', 'أبو ظبي')],
    ];
    for (var level = 0; level < names.length; level++) {
      records[catalogResources[level]] = List.generate(
        names[level].length,
        (i) => {
          'id': '${level + 1}-${i + 1}',
          'nameEn': names[level][i].$1,
          'nameAr': names[level][i].$2,
          'active': true,
          'sortOrder': i,
          if (level == 7) 'currencyCode': 'AED',
          'version': 1,
          for (var p = 0; p < (level == 7 ? 0 : level); p++)
            parentFields[p]: '${p + 1}-${(p == 1 || p == 2) ? i % 3 + 1 : 1}',
        },
      );
    }
    records['advertisements'] = [
      {
        'id': 'ad-1',
        'nameEn': 'The right part. The right fit.',
        'nameAr': 'القطعة المناسبة لسيارتك',
        'textEn': 'Find your next upgrade on Moto Part.',
        'textAr': 'اعثر على قطع الغيار المناسبة',
        'clickUrl': 'https://example.com',
        'imageUrl': '',
        'active': true,
        'sortOrder': 0,
        'version': 1,
      },
    ];
    final titles = [
      'Land Cruiser original alloy wheels',
      'Looking for a Patrol gearbox',
      'BMW 320i front bumper',
      'Toyota alternator in excellent condition',
      'Marine outboard engine',
    ];
    records['posts'] = List.generate(
      titles.length,
      (i) => {
        'id': 'MP-${2401 + i}',
        'title': titles[i],
        'description': 'Original vehicle part, carefully maintained. Contact the seller to discuss compatibility and condition.',
        'status': [
          'PENDING',
          'PENDING',
          'APPROVED',
          'SUSPENDED',
          'APPROVED',
        ][i],
        'sellBuy': i == 1 ? 'BUY' : 'SELL',
        'vehicleTypeId': i == 4 ? '1-2' : '1-1',
        'vehicleType': i == 4 ? 'Boat' : 'Car',
        'make': ['Toyota', 'Nissan', 'BMW', 'Toyota', 'Yamaha'][i],
        'model': ['Land Cruiser', 'Patrol', '320i', 'Corolla', 'F150'][i],
        'year': '2023',
        'series': 'GXR',
        'part': 'Engine & transmission',
        'subpart': 'Alternator',
        'city': ['Dubai', 'Sharjah', 'Abu Dhabi', 'Dubai', 'Ajman'][i],
        'seller': [
          'Ahmed Al Ali',
          'Omar Hassan',
          'Sara Ahmed',
          'Khalid Saeed',
          'Mohammed Ali',
        ][i],
        'price': ['2400', '1800', '650', '350', '9200'][i],
        'currency': 'AED',
        'images': <String>[],
        'createdAt': '2026-11-09T${10 - i}:20:00Z',
        'version': 1,
      },
    );
    records['audit'] = [];
  }
  @override
  bool get isPreview => true;
  @override
  Future<Json> upload(String name, Uint8List bytes, String mime) async => {
    'objectKey': 'preview/${_id++}/$name',
    'url': 'data:$mime;base64,${base64Encode(bytes)}',
  };
  @override
  Future<dynamic> request(
    String method,
    String path, {
    Json? data,
    Json? query,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 160));
    if (path == 'auth/me') {
      return {'username': 'Preview administrator', 'role': 'ADMIN'};
    }
    if (path == 'auth/logout' || path == 'auth/change-password') return null;
    if (path == 'dashboard') {
      final posts = records['posts']!;
      return {
        'totalPosts': posts.length,
        'pendingPosts': posts.where((p) => p['status'] == 'PENDING').length,
        'approvedPosts': posts.where((p) => p['status'] == 'APPROVED').length,
        'activeAds': records['advertisements']!
            .where((a) => a['active'] == true)
            .length,
        'catalogRecords': catalogResources.fold<int>(
          0,
          (n, k) => n + records[k]!.length,
        ),
        'recentPosts': posts.take(5).toList(),
        'recentActivity': records['audit']!.reversed.take(5).toList(),
      };
    }
    if (path == 'settings') {
      if (method != 'GET') {
        autoApproval = data!['autoApproval'] as bool;
        _audit('Updated approval settings');
      }
      return {'autoApproval': autoApproval, 'version': 1};
    }
    final segments = path.split('/');
    final resource = segments.first;
    final list = records[resource];
    if (list == null) throw ApiException(404, 'Resource not found.');
    if (method == 'GET' && segments.length == 1) {
      final q = (query?['search'] ?? '').toString().toLowerCase();
      final filtered = list
          .where(
            (r) =>
                (r['deleted'] != true || resource == 'posts') &&
                (q.isEmpty || jsonEncode(r).toLowerCase().contains(q)) &&
                [
                  'status',
                  'sellBuy',
                  'vehicleTypeId',
                  'city',
                  ...parentFields,
                ].every(
                  (k) =>
                      query?[k] == null ||
                      query![k] == '' ||
                      r[k].toString() == query[k].toString(),
                ) &&
                (query?['active'] == null ||
                    r['active'].toString() == query!['active'].toString()) &&
                (query?['dateFrom'] == null ||
                    (r['createdAt'] ?? '').toString().compareTo(
                          query!['dateFrom'].toString(),
                        ) >=
                        0) &&
                (query?['dateTo'] == null ||
                    (r['createdAt'] ?? '').toString().compareTo(
                          '${query!['dateTo']}T23:59:59Z',
                        ) <=
                        0),
          )
          .toList();
      if (resource == 'years') {
        filtered.sort((a, b) {
          final first = int.tryParse('${a['nameEn']}') ?? 0;
          final second = int.tryParse('${b['nameEn']}') ?? 0;
          return second.compareTo(first);
        });
      }
      final page = int.tryParse('${query?['page'] ?? 0}') ?? 0;
      final size = int.tryParse('${query?['size'] ?? 10}') ?? 10;
      return {
        'items': filtered.skip(page * size).take(size).toList(),
        'total': filtered.length,
      };
    }
    if (method == 'POST' && segments.length == 1) {
      final record = {...?data, 'id': 'new-${_id++}', 'version': 1};
      list.add(record);
      _audit('Created ${record['nameEn'] ?? resource}');
      return record;
    }
    final index = list.indexWhere((r) => r['id'] == segments[1]);
    if (index < 0) throw ApiException(404, 'Record not found.');
    if (method == 'GET' &&
        segments.length == 3 &&
        segments.last == 'dependencies') {
      final id = segments[1];
      final children = <Json>[];
      for (final resource in catalogResources) {
        for (final r in records[resource]!) {
          if (parentFields.any((f) => r[f] == id)) {
            children.add({...r, 'resource': resource});
          }
        }
      }
      return {
        'items': children,
        'posts': 0,
        'activeDependents': children.where((r) => r['active'] == true).length,
        'total': children.length,
      };
    }
    if (method == 'GET') return {...list[index]};
    if (data?['version'] != null &&
        data!['version'] != list[index]['version']) {
      throw ApiException(409, 'This record changed. Refresh and try again.');
    }
    if (method == 'DELETE') {
      list[index] = {
        ...list[index],
        'archivedAt': DateTime.now().toUtc().toIso8601String(),
        'active': false,
        'deleted': true,
        'version': (list[index]['version'] as int) + 1,
      };
    } else {
      list[index] = {
        ...list[index],
        ...?data,
        'version': (list[index]['version'] as int) + 1,
      };
    }
    _audit(
      'Updated ${list[index]['title'] ?? list[index]['nameEn'] ?? resource}',
    );
    return list[index];
  }

  void _audit(String action) => records['audit']!.add({
    'id': 'event-${_id++}',
    'action': action,
    'actor': 'Preview administrator',
    'createdAt': DateTime.now().toUtc().toIso8601String(),
  });
}
