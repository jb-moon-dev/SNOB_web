
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// ============================================================
/// Kakao 장소 검색 결과
/// ============================================================

class KakaoPlace {
  final String id;
  final String name;

  final String? categoryName;

  final String? addressName;
  final String? roadAddressName;

  final String? phone;
  final String? placeUrl;

  final double latitude;
  final double longitude;

  final String? distance;

  const KakaoPlace({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.categoryName,
    this.addressName,
    this.roadAddressName,
    this.phone,
    this.placeUrl,
    this.distance,
  });

  /// 표시할 주소
  String get displayAddress {
    if (roadAddressName != null &&
        roadAddressName!.isNotEmpty) {
      return roadAddressName!;
    }

    return addressName ?? '';
  }

  factory KakaoPlace.fromJson(
    Map<String, dynamic> json,
  ) {
    return KakaoPlace(
      id: json['id']?.toString() ?? '',
      name: json['place_name']?.toString() ?? '',
      categoryName: json['category_name']?.toString(),
      addressName: json['address_name']?.toString(),
      roadAddressName: json['road_address_name']?.toString(),
      phone: json['phone']?.toString(),
      placeUrl: json['place_url']?.toString(),

      // Kakao Local API
      // x = longitude
      // y = latitude
      longitude: double.tryParse(
            json['x']?.toString() ?? '',
          ) ??
          0.0,

      latitude: double.tryParse(
            json['y']?.toString() ?? '',
          ) ??
          0.0,

      distance: json['distance']?.toString(),
    );
  }

  @override
  String toString() {
    return 'KakaoPlace('
        'id: $id, '
        'name: $name, '
        'latitude: $latitude, '
        'longitude: $longitude'
        ')';
  }
}

/// ============================================================
/// Kakao Local Service
///
/// Flutter Web에서 Kakao Local API를 직접 호출하지 않고
/// SNOB 백엔드의 kakao-local-search API를 호출한다.
///
/// 백엔드에서 Kakao REST API Key를 관리한다.
/// ============================================================

class KakaoLocalService {
  KakaoLocalService({
    String? restApiKey,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final http.Client _client;

  /// SNOB 백엔드 주소
  static const String _backendBaseUrl =
      'https://snob-backend.vercel.app';

  /// 백엔드 장소 검색 API 주소
  static const String _searchEndpoint =
      '/api/kakao-local-search';

  /// ============================================================
  /// 장소 키워드 검색
  /// ============================================================

  Future<List<KakaoPlace>> searchPlaces(
    String query, {
    int page = 1,
    int size = 15,
  }) async {
    final trimmed = query.trim();

    if (trimmed.isEmpty) {
      return [];
    }

    if (page < 1) {
      page = 1;
    }

    if (size < 1) {
      size = 15;
    }

    if (size > 15) {
      size = 15;
    }

    final uri = Uri.parse(
      '$_backendBaseUrl$_searchEndpoint',
    ).replace(
      queryParameters: {
        'query': trimmed,
        'page': page.toString(),
        'size': size.toString(),
        'sort': 'accuracy',
      },
    );

    debugPrint(
      '[Kakao Local] 백엔드 검색 요청: $trimmed',
    );

    http.Response response;

    try {
      response = await _client.get(
        uri,
        headers: {
          'Accept': 'application/json',
        },
      );
    } on Exception catch (e) {
      debugPrint(
        '[Kakao Local] 네트워크 요청 실패: $e',
      );

      throw Exception(
        'SNOB 서버에 연결할 수 없습니다.\n'
        '인터넷 연결 또는 백엔드 서버 상태를 확인해주세요.\n\n'
        '$e',
      );
    }

    debugPrint(
      '[Kakao Local] 백엔드 status: '
      '${response.statusCode}',
    );

    if (response.statusCode != 200) {
      String message = '';

      try {
        final data = jsonDecode(response.body);

        if (data is Map) {
          message = data['msg']?.toString() ??
              data['message']?.toString() ??
              '';
        }
      } catch (_) {}

      if (response.statusCode == 401) {
        throw Exception(
          '카카오 REST API 인증에 실패했습니다.\n'
          '백엔드의 KAKAO_REST_API_KEY 설정을 확인해주세요.\n\n'
          'HTTP 401',
        );
      }

      if (response.statusCode == 403) {
        throw Exception(
          '카카오 API 사용 권한이 없습니다.\n'
          'Kakao Developers 설정을 확인해주세요.\n\n'
          'HTTP 403',
        );
      }

      if (response.statusCode == 404) {
        throw Exception(
          '백엔드 장소 검색 API를 찾을 수 없습니다.\n'
          'api/kakao-local-search.js 파일이 배포되었는지 확인해주세요.\n\n'
          'HTTP 404',
        );
      }

      if (response.statusCode == 429) {
        throw Exception(
          '카카오 API 호출량이 초과되었습니다.\n'
          '잠시 후 다시 시도해주세요.\n\n'
          'HTTP 429',
        );
      }

      throw Exception(
        '장소 검색 요청에 실패했습니다.\n'
        '${message.isNotEmpty ? '$message\n' : ''}'
        'HTTP ${response.statusCode}',
      );
    }

    dynamic decoded;

    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw Exception(
        '백엔드 응답을 해석할 수 없습니다.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw Exception(
        '백엔드 응답 형식이 올바르지 않습니다.',
      );
    }

    final documents = decoded['documents'] as List? ?? [];

    debugPrint(
      '[Kakao Local] 검색 결과: ${documents.length}개',
    );

    final places = <KakaoPlace>[];

    for (final item in documents) {
      if (item is! Map) {
        continue;
      }

      try {
        final place = KakaoPlace.fromJson(
          Map<String, dynamic>.from(item),
        );

        if (place.name.isEmpty) {
          continue;
        }

        if (place.latitude == 0 ||
            place.longitude == 0) {
          continue;
        }

        places.add(place);
      } catch (e) {
        debugPrint(
          '[Kakao Local] 결과 변환 실패: $e',
        );
      }
    }

    return places;
  }

  /// ============================================================
  /// 장소명으로 검색
  /// ============================================================

  Future<List<KakaoPlace>> searchByKeyword(
    String keyword,
  ) async {
    return searchPlaces(keyword);
  }

  /// ============================================================
  /// 여러 페이지 검색
  /// ============================================================

  Future<List<KakaoPlace>> searchPlacesMultiplePages(
    String query, {
    int maxPages = 3,
    int size = 15,
  }) async {
    final trimmed = query.trim();

    if (trimmed.isEmpty) {
      return [];
    }

    if (maxPages < 1) {
      maxPages = 1;
    }

    final allResults = <KakaoPlace>[];

    for (
      int page = 1;
      page <= maxPages;
      page++
    ) {
      final results = await searchPlaces(
        trimmed,
        page: page,
        size: size,
      );

      allResults.addAll(results);

      if (results.length < size) {
        break;
      }
    }

    return allResults;
  }

  /// ============================================================
  /// 리소스 정리
  /// ============================================================

  void dispose() {
    _client.close();
  }
}
