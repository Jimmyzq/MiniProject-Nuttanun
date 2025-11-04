import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'GroupFeedPage.dart';

class AllGroupsFeedPage extends StatelessWidget {
  const AllGroupsFeedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("ฟีดกลุ่มทั้งหมด"),
        backgroundColor: Colors.teal,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('groups').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final groups = snapshot.data!.docs;
          if (groups.isEmpty) return const Center(child: Text("ยังไม่มีกลุ่ม"));

          return ListView.builder(
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final group = groups[index].data() as Map<String, dynamic>;
              final groupId = groups[index].id;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  leading: const Icon(Icons.group, color: Colors.teal),
                  title: Text(group['groupName'] ?? "ไม่มีชื่อกลุ่ม"),
                  subtitle: Text("สมาชิก: ${(group['members'] as List<dynamic>?)?.length ?? 0}"),
                  trailing: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                    child: const Text("เข้าไปดู"),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => GroupFeedPage(
                            groupId: groupId,
                            groupName: group['groupName'] ?? "กลุ่ม",
                          ),
                        ),
                      );
                    },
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
