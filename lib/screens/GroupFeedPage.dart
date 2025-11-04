import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class GroupFeedPage extends StatefulWidget {
  final String groupId;
  final String groupName;

  const GroupFeedPage({super.key, required this.groupId, required this.groupName});

  @override
  State<GroupFeedPage> createState() => _GroupFeedPageState();
}

class _GroupFeedPageState extends State<GroupFeedPage> {
  final TextEditingController _postController = TextEditingController();
  final currentUser = FirebaseAuth.instance.currentUser!;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.groupName),
        backgroundColor: Colors.teal,
      ),
      body: Column(
        children: [
          // ส่วนโพสต์ใหม่
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _postController,
                    decoration: const InputDecoration(
                      hintText: "เขียนโพสต์...",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.teal),
                  onPressed: _createPost,
                ),
              ],
            ),
          ),
          const Divider(),

          // ส่วน Feed
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('group_posts')
                  .doc(widget.groupId)
                  .collection('posts')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final posts = snapshot.data!.docs;

                if (posts.isEmpty) {
                  return const Center(child: Text("ยังไม่มีโพสต์ในกลุ่มนี้"));
                }

                return ListView.builder(
                  itemCount: posts.length,
                  itemBuilder: (context, index) {
                    final post = posts[index].data() as Map<String, dynamic>;
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: ListTile(
                        title: Text(post['content'] ?? ""),
                        subtitle: Text(
                          post['createdAt'] != null
                              ? (post['createdAt'] as Timestamp).toDate().toString()
                              : "",
                        ),
                      ),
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

  Future<void> _createPost() async {
    final content = _postController.text.trim();
    if (content.isEmpty) return;

    await FirebaseFirestore.instance
        .collection('group_posts')
        .doc(widget.groupId)
        .collection('posts')
        .add({
      'content': content,
      'createdBy': currentUser.uid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    _postController.clear();
  }

  @override
  void dispose() {
    _postController.dispose();
    super.dispose();
  }
}
