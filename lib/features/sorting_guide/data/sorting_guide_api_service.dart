import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../auth/data/auth_api_service.dart';
import 'models/sorting_guide_models.dart';

// Herite d'AuthApiException pour que AuthSession.authorizedCall rejoue les 401.
class SortingGuideApiException extends AuthApiException {
  const SortingGuideApiException(super.message, {super.statusCode});
}

class SortingGuideApiService {
  SortingGuideApiService({String? baseUrl, http.Client? client})
    : _baseUrl = (baseUrl ?? _defaultBaseUrl).replaceFirst(RegExp(r'/$'), ''),
      _client = client ?? http.Client();

  static const String _defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  final String _baseUrl;
  final http.Client _client;

  Future<SortingGuideState> fetchState(String accessToken) {
    return _call(
      () => _client.get(
        _uri('/api/sorting-guide'),
        headers: _headers(accessToken),
      ),
      (dynamic body) =>
          SortingGuideState.fromJson(body as Map<String, dynamic>),
    );
  }

  Future<AnswerResult> submitAnswer(
    String accessToken, {
    required String questionId,
    required String answerId,
  }) {
    return _call(
      () => _client.post(
        _uri('/api/sorting-guide/questions/$questionId/answer'),
        headers: _headers(accessToken),
        body: jsonEncode(<String, dynamic>{'answer_id': answerId}),
      ),
      (dynamic body) => AnswerResult.fromJson(body as Map<String, dynamic>),
    );
  }

  Future<T> _call<T>(
    Future<http.Response> Function() send,
    T Function(dynamic body) parse,
  ) async {
    try {
      final http.Response response = await send();
      final dynamic body = response.bodyBytes.isEmpty
          ? null
          : jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200) {
        return parse(body);
      }
      throw SortingGuideApiException(
        _errorMessage(response.statusCode, body),
        statusCode: response.statusCode,
      );
    } on FormatException {
      throw const SortingGuideApiException('Réponse invalide du serveur.');
    } on TypeError {
      throw const SortingGuideApiException('Réponse invalide du serveur.');
    } on http.ClientException {
      throw const SortingGuideApiException(
        'Impossible de contacter le serveur. Vérifiez votre connexion.',
      );
    }
  }

  String _errorMessage(int statusCode, dynamic body) {
    if (body is Map<String, dynamic> && body['detail'] is String) {
      return body['detail'] as String;
    }
    return statusCode == 401
        ? 'Session expirée ou invalide.'
        : 'Le serveur a retourné une erreur inattendue.';
  }

  Map<String, String> _headers(String accessToken) => <String, String>{
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Authorization': 'Bearer $accessToken',
  };

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');
}
