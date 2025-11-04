import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_page.dart';
import 'create_group_page.dart';

class ChatListPage extends StatelessWidget {
  const ChatListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser!;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Chats"),
        backgroundColor: Colors.teal,
        actions: [
          IconButton(
            icon: const Icon(Icons.group_add),
            tooltip: "สร้างกลุ่มแชท",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CreateGroupPage()),
              );
            },
          ),
        ],
      ),

      // ✅ แสดงรายการห้องแชทที่ผู้ใช้มีอยู่
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('group_chats')
            .where('members', arrayContains: currentUser.uid)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final groups = snapshot.data!.docs;

          if (groups.isEmpty) {
            return const Center(child: Text("ยังไม่มีแชทหรือกลุ่ม"));
          }

          return ListView.builder(
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final data = groups[index];
              final groupId = data.id;
              final groupName = data['name'] ?? 'ไม่ระบุชื่อกลุ่ม';
              final members = List<String>.from(data['members'] ?? []);

              return ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Colors.teal,
                  child: Icon(Icons.group, color: Colors.white),
                ),
                title: Text(groupName),
                subtitle: Text("สมาชิก: ${members.length} คน"),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatPage(chatId: groupId),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
