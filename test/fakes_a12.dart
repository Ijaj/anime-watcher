import 'package:anime_watcher/services/mal_client.dart';

/// A [MalClient] with no client ID that counts calls to `search` / `details`.
class NoIdMalClient extends MalClient {
  int searchCalls = 0;
  int detailsCalls = 0;

  NoIdMalClient() : super(clientId: '');

  @override
  Future<List<MalSearchResult>> search(String query) {
    searchCalls++;
    return super.search(query);
  }

  @override
  Future<Map<String, dynamic>> details(int id) {
    detailsCalls++;
    return super.details(id);
  }
}
