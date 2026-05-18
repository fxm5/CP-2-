import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class UserDatabaseService {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  Future<void> addUser(String uid, Map<String, dynamic> userData) async {
    await _db.child("users").child(uid).set(userData);
  }

  Future<void> saveFavouriteStory({
    required String title,
    required String subtitle,
    required List<Map<String, dynamic>> pages,
    String ageGroup = '',
    String length = '',
    String theme = '',
    String languageCode = 'en',
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final favRef =
        _db.child("users").child(user.uid).child("favourites").push();

    await favRef.set({
      "title": title,
      "subtitle": subtitle,
      "pages": pages,
      "ageGroup": ageGroup,
      "length": length,
      "theme": theme,
      "languageCode": languageCode,
      "createdAt": ServerValue.timestamp,
    });
  }

  Future<List<Map<String, dynamic>>> getFavouriteStories() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    final snapshot = await _db
        .child("users")
        .child(user.uid)
        .child("favourites")
        .get();

    if (!snapshot.exists || snapshot.value == null) {
      return [];
    }

    final data = Map<String, dynamic>.from(snapshot.value as Map);
    final List<Map<String, dynamic>> stories = [];

    data.forEach((key, value) {
      final item = Map<String, dynamic>.from(value);
      item["id"] = key;
      stories.add(item);
    });

    return stories;
  }

  Future<void> deleteFavouriteStory(String favouriteId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await _db
        .child("users")
        .child(user.uid)
        .child("favourites")
        .child(favouriteId)
        .remove();
  }
}