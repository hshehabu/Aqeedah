import '../entities/kitab.dart';

/// The kitabs as the student arranged them.
class ShelfOrder {
  const ShelfOrder();

  /// [books] come in the order of study; [order] has the numbers of the kitabs, or is empty when nothing
  /// was moved. A kitab added in a later version is not in it: it stands after the one it follows in study.
  List<KitabLessons> call(List<KitabLessons> books, List<int> order) {
    if (order.isEmpty) return books;
    final byNumber = {for (final b in books) b.kitab.number: b};
    final shelf = [for (final n in order.toSet()) ?byNumber[n]];
    for (final (i, book) in books.indexed) {
      if (!shelf.contains(book)) shelf.insert(i == 0 ? 0 : shelf.indexOf(books[i - 1]) + 1, book);
    }
    return shelf;
  }
}
