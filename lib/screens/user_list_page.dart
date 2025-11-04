import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_page.dart';
import 'create_group_page.dart';

class UserListPage extends StatefulWidget {
  const UserListPage({super.key});

  @override
  State<UserListPage> createState() => _UserListPageState();
}

class _UserListPageState extends State<UserListPage> {
  final currentUser = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("รายชื่อผู้ใช้ทั้งหมด 👥"),
        backgroundColor: Colors.teal,
        actions: [
          IconButton(
            icon: const Icon(Icons.group_add),
            tooltip: "สร้างกลุ่มแชท",
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CreateGroupPage()),
              );
              setState(() {}); // รีเฟรชหน้าเมื่อกลับมา
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Text("แชทกลุ่มทั้งหมด"),
          // ------------------ ส่วนแสดงกลุ่ม ------------------
          SizedBox(
            height: 120,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('groups')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, groupSnapshot) {
                if (groupSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!groupSnapshot.hasData || groupSnapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("ยังไม่มีกลุ่มแชท"));
                }

                final groups = groupSnapshot.data!.docs;

                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    final group = groups[index].data() as Map<String, dynamic>;
                    final groupId = groups[index].id;

                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ChatPage(chatId: groupId),
                          ),
                        );
                      },
                      child: Container(
                        width: 120,
                        margin: const EdgeInsets.all(8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.teal.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.group, size: 32, color: Colors.teal),
                            const SizedBox(height: 8),
                            Text(
                              group['groupName'] ?? "ไม่มีชื่อกลุ่ม", // ✅ แก้ชื่อฟิลด์
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          const Divider(),

          // ------------------ ส่วนแสดงผู้ใช้ ------------------
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("ยังไม่มีผู้ใช้ในระบบ"));
                }

                final users = snapshot.data!.docs
                    .where((doc) => doc.id != currentUser?.uid)
                    .toList();

                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index].data() as Map<String, dynamic>;
                    final uid = users[index].id;
                    final chatId = _generateChatId(currentUser!.uid, uid);

                    return StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('chats')
                          .doc(chatId)
                          .collection('messages')
                          .where('receiverId', isEqualTo: currentUser!.uid)
                          .where('isRead', isEqualTo: false)
                          .snapshots(),
                      builder: (context, msgSnapshot) {
                        int unreadCount = msgSnapshot.data?.docs.length ?? 0;

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.grey.shade300,
                            backgroundImage: (user['profileImage'] != null &&
                                    user['profileImage'].toString().isNotEmpty)
                                ? NetworkImage(user['profileImage'])
                                : const AssetImage('assets/default_user.png')
                                    as ImageProvider,
                          ),
                          title: Text(user['name'] ?? "ไม่มีชื่อ"),
                          subtitle: Text(
                            "${user['username'] ?? 'ไม่มีชื่อผู้ใช้'} • ${user['role'] ?? '-'}",
                            style: const TextStyle(color: Colors.grey),
                          ),
                          trailing: unreadCount > 0
                              ? Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    const Icon(Icons.chat_bubble_outline,
                                        color: Colors.teal),
                                    Positioned(
                                      right: 0,
                                      top: 0,
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          color: Colors.red,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          unreadCount.toString(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : const Icon(Icons.chat_bubble_outline,
                                  color: Colors.teal),
                          onTap: () async {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ChatPage(chatId: chatId),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _generateChatId(String user1, String user2) {
    return user1.hashCode <= user2.hashCode
        ? '${user1}_$user2'
        : '${user2}_$user1';
  }
}
