import 'package:cordada/models/outing.dart';
import 'package:cordada/services/api_client.dart';

/// Servei per consultar grups i sortides programades del backend Django.
class OutingsService {
  final ApiClient _api;

  OutingsService(this._api);

  Future<List<Outing>> fetchOutings({String? estat, int? grupId}) async {
    final query = <String, String>{};
    if (estat != null && estat.isNotEmpty) query['estat'] = estat;
    if (grupId != null) query['grup'] = grupId.toString();

    final data = await _api.get(
      '/sortides/',
      queryParameters: query.isEmpty ? null : query,
      authenticated: true,
    );

    final rawList = data is List
        ? data
        : (data is Map<String, dynamic> && data['results'] is List
            ? data['results'] as List
            : const <dynamic>[]);

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(Outing.fromJson)
        .toList();
  }

  Future<Outing> fetchOutingDetail(int outingId) async {
    final data = await _api.get('/sortides/$outingId/', authenticated: true);
    if (data is! Map<String, dynamic>) {
      throw const ApiException(message: 'unexpected_error');
    }
    return Outing.fromJson(data);
  }
}
