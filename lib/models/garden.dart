class Garden {
  const Garden({
    required this.id,
    required this.name,
    required this.area,
    required this.variety,
    required this.sownAt,
    required this.location,
  });

  final String id;
  final String name;
  final double area;
  final String variety;
  final DateTime sownAt;
  final String location;

  int daysSinceSowing(DateTime now) => DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(sownAt.year, sownAt.month, sownAt.day)).inDays;

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'area': area,
    'variety': variety,
    'sownAt': sownAt.toIso8601String(),
    'location': location,
  };

  factory Garden.fromJson(Map<String, dynamic> json) => Garden(
    id: json['id'] as String,
    name: json['name'] as String,
    area: (json['area'] as num).toDouble(),
    variety: json['variety'] as String,
    sownAt: DateTime.parse(json['sownAt'] as String),
    location: json['location'] as String,
  );
}

class GardenActivity {
  const GardenActivity({
    required this.id,
    required this.gardenId,
    required this.text,
    required this.date,
    this.isReminder = false,
    this.done = false,
  });

  final String id;
  final String gardenId;
  final String text;
  final DateTime date;
  final bool isReminder;
  final bool done;

  GardenActivity withDone(bool value) => GardenActivity(
    id: id,
    gardenId: gardenId,
    text: text,
    date: date,
    isReminder: isReminder,
    done: value,
  );

  Map<String, Object> toJson() => {
    'id': id,
    'gardenId': gardenId,
    'text': text,
    'date': date.toIso8601String(),
    'isReminder': isReminder,
    'done': done,
  };

  factory GardenActivity.fromJson(Map<String, dynamic> json) => GardenActivity(
    id: json['id'] as String,
    gardenId: json['gardenId'] as String,
    text: json['text'] as String,
    date: DateTime.parse(json['date'] as String),
    isReminder: json['isReminder'] as bool? ?? false,
    done: json['done'] as bool? ?? false,
  );
}
