import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class UsersManagementPage extends StatelessWidget {
  const UsersManagementPage({super.key});

  Future<void> deleteUser(String userId) async {
    await FirebaseDatabase.instance.ref("users/$userId").remove();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Users Management"),
        backgroundColor: Colors.blue,
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: FirebaseDatabase.instance.ref("users").onValue,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.snapshot.value as Map?;
          if (data == null) {
            return const Center(child: Text("No users found"));
          }

          final List<Map<String, dynamic>> users = [];

          data.forEach((key, value) {
            final userMap = Map<String, dynamic>.from(value as Map);
            users.add({
              "id": key,
              ...userMap,
            });
          });

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final userId = user["id"].toString();
              final name = (user["name"] ?? "No name").toString();
              final email = (user["email"] ?? "No email").toString();
              final phone = (user["phone"] ?? "No phone").toString();
              final emailVerified = user["emailVerified"] == true;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CircleAvatar(
                        radius: 24,
                        backgroundColor: Color(0xff7ec8e3),
                        child: Icon(Icons.person, color: Colors.black),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text("Email: $email"),
                            Text("Phone: $phone"),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Text(
                                  "Verified: ",
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  emailVerified ? "Yes" : "No",
                                  style: TextStyle(
                                    color: emailVerified
                                        ? Colors.green
                                        : Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text("Delete User"),
                              content: Text(
                                "Are you sure you want to delete $name?",
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text("Cancel"),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    Navigator.pop(context);
                                    await deleteUser(userId);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text("User deleted"),
                                      ),
                                    );
                                  },
                                  child: const Text("Delete"),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}