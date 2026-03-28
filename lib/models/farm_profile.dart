class FarmProfile {
  final double landSize;
  final String irrigationType;
  final int monthsToHarvest;
  final String cropToPlant;

  FarmProfile({
    required this.landSize,
    required this.irrigationType,
    required this.monthsToHarvest,
    required this.cropToPlant,
  });

  Map<String, String> toMap() {
    return {
      'landSize': landSize.toString(),
      'irrigationType': irrigationType,
      'monthsToHarvest': monthsToHarvest.toString(),
      'cropToPlant': cropToPlant,
    };
  }

  factory FarmProfile.fromMap(Map<String, String> map) {
    return FarmProfile(
      landSize: double.parse(map['landSize'] ?? '0.0'),
      irrigationType: map['irrigationType'] ?? 'Drip',
      monthsToHarvest: int.parse(map['monthsToHarvest'] ?? '4'),
      cropToPlant: map['cropToPlant'] ?? 'Rice',
    );
  }
}
