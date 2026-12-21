import 'package:planb/features/settings/data/label_model.dart';

/// Default label names treated as leisure (R2 "Leisure = Anytime").
///
/// PRODUCT-QUESTION: labels have no `is_leisure` flag. Until one exists, only
/// the default labels Chill and Hobbies (matched by name, case-insensitive)
/// count as leisure.
const Set<String> kLeisureLabelNames = <String>{'chill', 'hobbies'};

/// Whether [label] is a leisure label.
bool isLeisureLabel(LabelModel? label) {
  if (label == null || label.isDeleted) return false;
  return kLeisureLabelNames.contains(label.name.trim().toLowerCase());
}
