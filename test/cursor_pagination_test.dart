import 'package:flutter_test/flutter_test.dart';
import 'package:flavor_hub/data/cursor_remote_data_source.dart';
import 'package:flavor_hub/services/cursor_repository.dart';
import 'package:flavor_hub/state/cursor_pagination_state.dart';
import 'package:dio/dio.dart';

class FakeCursorRemoteDataSource extends CursorRemoteDataSource {
  FakeCursorRemoteDataSource() : super(dio: Dio());

  final requestedCursors = <String?>[];

  @override
  Future<CountryPage> fetchCountries({int first = 10, String? after}) async {
    requestedCursors.add(after);

    if (after == null) {
      return const CountryPage(
        countries: [
          {'id': '1', 'name': 'Item 1'},
          {'id': '2', 'name': 'Item 2'},
        ],
        nextCursor: 'cursor-page-2',
        hasNextPage: true,
      );
    }

    return const CountryPage(
      countries: [
        {'id': '3', 'name': 'Item 3'},
      ],
      nextCursor: null,
      hasNextPage: false,
    );
  }
}

void main() {
  test('loads next page using cursor and stops at the end', () async {
    final remote = FakeCursorRemoteDataSource();
    final repository = CursorRepository(remoteDataSource: remote);
    final state = CursorPaginationState(repository: repository);

    await state.loadNextPage();

    expect(state.countries.length, 2);
    expect(state.nextCursor, 'cursor-page-2');
    expect(state.hasNextPage, isTrue);

    await state.loadNextPage();

    expect(state.countries.length, 3);
    expect(state.nextCursor, isNull);
    expect(state.hasNextPage, isFalse);
    expect(remote.requestedCursors, [null, 'cursor-page-2']);

    await state.loadNextPage();

    expect(remote.requestedCursors, [null, 'cursor-page-2']);

    state.dispose();
  });
}
