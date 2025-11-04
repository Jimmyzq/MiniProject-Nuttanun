import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CreateGroupPage extends StatefulWidget {
  const CreateGroupPage({super.key});

  @override
  State<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends State<CreateGroupPage> {
  final TextEditingController _groupNameController = TextEditingController();
  final currentUser = FirebaseAuth.instance.currentUser!;
  final List<String> selectedUsers = [];
  bool _isCreating = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("สร้างกลุ่มใหม่"),
        backgroundColor: Colors.teal,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _groupNameController,
              decoration: const InputDecoration(
                labelText: "ชื่อกลุ่ม",
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Text(
              "เลือกผู้ใช้เข้ากลุ่ม:",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final users = snapshot.data!.docs
                    .where((doc) => doc.id != currentUser.uid)
                    .toList();

                return ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final data = user.data() as Map<String, dynamic>;
                    final isSelected = selectedUsers.contains(user.id);

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: (data['profileImage'] != null &&
                                data['profileImage'].toString().isNotEmpty)
                            ? NetworkImage(data['profileImage'])
                            : const AssetImage('assets/default_user.png')
                                as ImageProvider,
                      ),
                      title: Text(data['name'] ?? "ไม่ระบุชื่อ"),
                      trailing: Checkbox(
                        value: isSelected,
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              selectedUsers.add(user.id);
                            } else {
                              selectedUsers.remove(user.id);
                            }
                          });
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: _isCreating
                ? const CircularProgressIndicator()
                : ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      minimumSize: const Size.fromHeight(50),
                    ),
                    icon: const Icon(Icons.check),
                    label: const Text("สร้างกลุ่ม"),
                    onPressed: _createGroup,
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _createGroup() async {
    final groupName = _groupNameController.text.trim();
    if (groupName.isEmpty || selectedUsers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("กรุณาใส่ชื่อกลุ่มและเลือกสมาชิก")),
      );
      return;
    }

    setState(() {
      _isCreating = true;
    });

    try {
      // 🔹 เพิ่มตัวเองลงในสมาชิกด้วย
      if (!selectedUsers.contains(currentUser.uid)) {
        selectedUsers.add(currentUser.uid);
      }

      // 🔹 สร้าง Document ใน Collection 'groups'
      final groupDoc = await FirebaseFirestore.instance.collection('groups').add({
        'groupName': groupName,
        'createdBy': currentUser.uid,
        'members': selectedUsers,
        'createdAt': FieldValue.serverTimestamp(),
        'isGroup': true,
      });

      // 🔹 สร้าง Document ใน Collection 'chats' เพื่อเก็บข้อความ
      await FirebaseFirestore.instance.collection('chats').doc(groupDoc.id).set({
        'groupName': groupName,
        'members': selectedUsers,
        'isGroup': true,
        'createdBy': currentUser.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      Navigator.pop(context); // กลับไปหน้า UserListPage
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("เกิดข้อผิดพลาด: $e")),
      );
    } finally {
      setState(() {
        _isCreating = false;
      });
    }
  }

  @override
  void dispose() {
    _groupNameController.dispose();
    super.dispose();
  }
}
