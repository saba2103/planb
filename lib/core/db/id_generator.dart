import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

part 'id_generator.g.dart';

/// Pure Dart UUID generator interface so repositories always create
/// device-generated UUID v4 row IDs and tests can inject deterministic IDs.
abstract interface class IdGenerator {
  String nextId();
}

/// Production [IdGenerator] producing RFC 4122 UUID v4 strings.
class UuidV4Generator implements IdGenerator {
  const UuidV4Generator([this._uuid = const Uuid()]);

  final Uuid _uuid;

  @override
  String nextId() => _uuid.v4();
}

@Riverpod(keepAlive: true)
IdGenerator idGenerator(Ref ref) => const UuidV4Generator();
