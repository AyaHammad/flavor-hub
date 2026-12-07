import '../data/pagination_remote_data_source.dart';

class PaginationRepository {
  PaginationRepository({required PaginationRemoteDataSource remoteDataSource})
    : _remoteDataSource = remoteDataSource;

  final PaginationRemoteDataSource _remoteDataSource;

  Future<RecipePage> fetchRecipes({int limit = 10, int skip = 0}) {
    return _remoteDataSource.fetchRecipes(limit: limit, skip: skip);
  }
}
