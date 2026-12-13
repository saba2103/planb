import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:planb/core/db/json_converters.dart';

part 'label_model.freezed.dart';
part 'label_model.g.dart';

/// Database record for `public.labels`.
///
/// Labels own colours via [colourKey] (palette key such as `'blue'`, never a
/// hex code), resolved per theme via `LabelColour.fromKey(colourKey)`.
@freezed
abstract class LabelModel with _$LabelModel {
  const factory LabelModel({
    required String id,
    @JsonKey(name: 'user_id') required String userId,
    required String name,
    @JsonKey(name: 'colour_key') required String colourKey,
    @JsonKey(name: 'created_at')
    @UtcDateTimeConverter()
    required DateTime createdAt,
    @JsonKey(name: 'updated_at')
    @UtcDateTimeConverter()
    required DateTime updatedAt,
    @JsonKey(name: 'sort_order') @Default(0) int sortOrder,
    @JsonKey(name: 'deleted_at')
    @NullableUtcDateTimeConverter()
    DateTime? deletedAt,
  }) = _LabelModel;

  const LabelModel._();

  factory LabelModel.fromJson(Map<String, Object?> json) =>
      _$LabelModelFromJson(json);

  bool get isDeleted => deletedAt != null;
}
