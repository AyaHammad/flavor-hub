import '../data/cursor_remote_data_source.dart';

class CursorRepository {
  CursorRepository({required CursorRemoteDataSource remoteDataSource})
    : _remoteDataSource = remoteDataSource;

  final CursorRemoteDataSource _remoteDataSource;

  Future<CountryPage> fetchCountries({int first = 10, String? after}) {
    return _remoteDataSource.fetchCountries(first: first, after: after);
  }
}
