import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../logging/app_logger.dart';
import '../models/academic_petition.dart';

/// Storage boundary for academic petitions.
///
/// The only implementation today is on-device [SharedPreferences]. A future
/// server sync can implement this interface without touching the UI or
/// [AcademicPetitionsService]; no server behaviour is implied here.
abstract interface class PetitionsRepository {
  Future<List<AcademicPetition>> loadAll();
  Future<void> saveAll(List<AcademicPetition> petitions);
}

class SharedPreferencesPetitionsRepository implements PetitionsRepository {
  const SharedPreferencesPetitionsRepository();

  static const storageKey = 'academic_petitions_db';

  @override
  Future<List<AcademicPetition>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const FormatException('Stored petitions are not a list.');
      }
      return decoded
          .map(
            (e) =>
                AcademicPetition.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
    } catch (error, stack) {
      AppLogger.error('petitions.load', error, stack);
      rethrow;
    }
  }

  @override
  Future<void> saveAll(List<AcademicPetition> petitions) async {
    final prefs = await SharedPreferences.getInstance();
    final ok = await prefs.setString(
      storageKey,
      jsonEncode(petitions.map((p) => p.toJson()).toList()),
    );
    if (!ok) {
      throw StateError('Could not save petitions on this device.');
    }
  }
}
