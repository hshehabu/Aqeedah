import '../../domain/entities/kitab.dart';
import '../../domain/entities/lesson.dart';
import '../../domain/repositories/lessons_repository.dart';
import '../datasources/lessons_asset_data_source.dart';
import '../models/lesson_mapper.dart';

class LessonsRepositoryImpl implements LessonsRepository {
  LessonsRepositoryImpl(this._source);

  final LessonsAssetDataSource _source;
  Future<Map<String, dynamic>>? _catalogue; // read once, shared by both lists

  Future<Map<String, dynamic>> get _json => _catalogue ??= _source.load();

  @override
  Future<List<Lesson>> all() async {
    final byNumber = {for (final k in await kutub()) k.number: k};
    final rows = ((await _json)['lessons'] as List).cast<Map<String, dynamic>>();
    return List.unmodifiable(rows.map((j) => lessonFromJson(j, byNumber)));
  }

  @override
  Future<List<Kitab>> kutub() async =>
      List.unmodifiable(((await _json)['kutub'] as List).cast<Map<String, dynamic>>().map(kitabFromJson));
}
