import 'package:hive_ce/hive.dart';

import '../models/meal_summary.dart';

class MealSummaryAdapter extends TypeAdapter<MealSummary> {
  @override
  final int typeId = 1;

  @override
  MealSummary read(BinaryReader reader) {
    return MealSummary(
      id: reader.readString(),
      name: reader.readString(),
      category: reader.readString(),
      area: reader.readString(),
      thumb: reader.readString(),
    );
  }

  @override
  void write(BinaryWriter writer, MealSummary obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.name);
    writer.writeString(obj.category);
    writer.writeString(obj.area);
    writer.writeString(obj.thumb);
  }
}
