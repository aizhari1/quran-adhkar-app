import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LastPage extends StateNotifier<int> {
  LastPage() : super(1) {
    SharedPreferences.getInstance().then((p) {
      state = p.getInt('last_page') ?? 1;
    });
  }

  Future<void> save(int page) async {
    state = page;
    final p = await SharedPreferences.getInstance();
    await p.setInt('last_page', page);
  }
}

final lastPageProvider =
    StateNotifierProvider<LastPage, int>((ref) => LastPage());

class Bookmarks extends StateNotifier<List<int>> {
  Bookmarks() : super(const []) {
    SharedPreferences.getInstance().then((p) {
      state = (p.getStringList('bookmarks') ?? []).map(int.parse).toList();
    });
  }

  Future<void> toggle(int page) async {
    state = state.contains(page)
        ? state.where((x) => x != page).toList()
        : ([...state, page]..sort());
    final p = await SharedPreferences.getInstance();
    await p.setStringList('bookmarks', state.map((x) => '$x').toList());
  }
}

final bookmarksProvider =
    StateNotifierProvider<Bookmarks, List<int>>((ref) => Bookmarks());
