import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'post_page.dart';
import 'login_page.dart';
import 'comment_page.dart';
import 'profile_page.dart';
import 'user_list_page.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart'; //หก
import 'AllGroupsFeedPage.dart';
class _VideoPlayerWidget extends StatefulWidget {
  final String videoUrl;
  const _VideoPlayerWidget({required this.videoUrl});

  @override
  State<_VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<_VideoPlayerWidget> {
  late VideoPlayerController _videoController;
  ChewieController? _chewieController;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    _videoController = VideoPlayerController.network(widget.videoUrl);
    await _videoController.initialize();

    _chewieController = ChewieController(
      videoPlayerController: _videoController,
      autoPlay: false,
      looping: false,
      aspectRatio: _videoController.value.aspectRatio,
    );

    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _videoController.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_chewieController == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Chewie(controller: _chewieController!);
  }
}
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  // ✅ ดึงข้อมูลผู้ใช้
  Future<Map<String, String>> _getUserData(String userId) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      if (doc.exists) {
        final data = doc.data();
        return {
          'name': (data?['name'] ?? 'ไม่ระบุ').toString(),
          'profileImage': (data?['profileImage'] ?? '').toString(),
        };
      }
    } catch (e) {
      debugPrint("Error getting user data: $e");
    }
    return {'name': 'ไม่ระบุ', 'profileImage': ''};
  }

  String _formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return "";
    final dateTime = timestamp.toDate();
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inSeconds < 60) return "เมื่อสักครู่";
    if (diff.inMinutes < 60) return "${diff.inMinutes} นาทีที่แล้ว";
    if (diff.inHours < 24) return "${diff.inHours} ชั่วโมงที่แล้ว";
    if (diff.inDays < 7) return "${diff.inDays} วันที่แล้ว";

    return DateFormat('dd MMM yyyy เวลา HH:mm').format(dateTime);
  }

  // ✅ ฟังก์ชันกดถูกใจ / ยกเลิกถูกใจ
  Future<void> _toggleLike(String postId, String uid, List<dynamic> currentLikes) async {
    final postRef = FirebaseFirestore.instance.collection('posts').doc(postId);

    if (currentLikes.contains(uid)) {
      // 👉 ยกเลิกถูกใจ
      await postRef.update({
        'likes': FieldValue.arrayRemove([uid]),
      });
    } else {
      // ❤️ ถูกใจ
      await postRef.update({
        'likes': FieldValue.arrayUnion([uid]),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
  title: const Text("Comtech Social"),
  backgroundColor: Colors.teal,
  actions: [
    IconButton(
      icon: const Icon(Icons.chat),
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const UserListPage()),
      ),
    ),
    IconButton(
      icon: const Icon(Icons.group),
      tooltip: "ฟีดกลุ่ม",
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const AllGroupsFeedPage()),
      ),
    ),
    IconButton(
      icon: const Icon(Icons.person),
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ProfilePage()),
      ),
    ),
    IconButton(
      icon: const Icon(Icons.logout),
      onPressed: () async {
        await FirebaseAuth.instance.signOut();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage()),
        );
      },
    ),
  ],
),


      // ✅ ฟีดโพสต์
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('posts')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(child: Text('ยังไม่มีโพสต์ในฟีด 😢'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();
              final userId = data['userId'] ?? '';
              final text = data['text'] ?? '';
              final imageUrl = data['imageUrl'] ?? '';
              final videoUrl = data['videoUrl'] ?? '';
              final timestamp = data['timestamp'] as Timestamp?;
              final isOwner = currentUser != null && currentUser.uid == userId;
              final likes = List<String>.from(data['likes'] ?? []);
              final isLiked = currentUser != null && likes.contains(currentUser.uid);

              return FutureBuilder<Map<String, String>>(
                future: _getUserData(userId),
                builder: (context, userSnapshot) {
                  final userName = userSnapshot.data?['name'] ?? 'ไม่ระบุ';
                  final profileImage = userSnapshot.data?['profileImage'] ?? '';

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 🧑‍💻 ชื่อผู้ใช้ + เวลา + ลบ/แก้ไข
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor: Colors.grey[300],
                                    backgroundImage: profileImage.isNotEmpty
                                        ? NetworkImage(profileImage)
                                        : const AssetImage('assets/default_user.png') as ImageProvider,
                                  ),
                                  const SizedBox(width: 10),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        userName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text(
                                        _formatTimestamp(timestamp),
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (isOwner)
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, color: Colors.blue),
                                      onPressed: () {
                                        _editPostDialog(context, doc.id, text);
                                      },
                                    ),
                                    InkWell(
                                      onTap: () => _deletePost(context, doc.id),
                                      child: CircleAvatar(
                                        radius: 18,
                                        backgroundColor: Colors.redAccent,
                                        child: const Icon(Icons.delete_forever,
                                            color: Colors.white, size: 22),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),

                          const SizedBox(height: 10),
                          Text(text, style: const TextStyle(fontSize: 15, height: 1.4)),
                          const SizedBox(height: 10),

                          // 🖼 รูปภาพ
                          if (imageUrl.isNotEmpty)
  ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: Image.network(imageUrl),
  )
else if (videoUrl.isNotEmpty)
  ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: SizedBox(
      height: 220, // fix ขนาดวิดีโอ
      width: double.infinity,
      child: _VideoPlayerWidget(videoUrl: videoUrl),
    ),
  ),
                          const SizedBox(height: 10),

                          // ❤️ แสดงปุ่มความรู้สึก + ความคิดเห็น
                          Row(
                            children: [
                              IconButton(
                                icon: Icon(
                                  isLiked ? Icons.favorite : Icons.favorite_border,
                                  color: isLiked ? Colors.red : Colors.grey,
                                ),
                                onPressed: () {
                                  if (currentUser != null) {
                                    _toggleLike(doc.id, currentUser.uid, likes);
                                  }
                                },
                              ),
                              Text(
                                '${likes.length}',
                                style: const TextStyle(fontSize: 14, color: Colors.grey),
                              ),
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => CommentPage(postId: doc.id),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.comment, color: Colors.teal),
                                label: const Text("ความคิดเห็น"),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),

      floatingActionButton: FloatingActionButton(
        heroTag: "postBtn",
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const PostPage()),
          );
          if (result == true) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('โพสต์ใหม่ถูกเพิ่มแล้ว!')),
            );
          }
        },
        backgroundColor: Colors.teal,
        child: const Icon(Icons.add),
      ),
    );
  }

  // ✅ ลบโพสต์
  void _deletePost(BuildContext context, String postId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยืนยันการลบ'),
        content: const Text('คุณแน่ใจหรือไม่ว่าต้องการลบโพสต์นี้?'),
        actions: [
          TextButton(child: const Text('ยกเลิก'), onPressed: () => Navigator.pop(context, false)),
          TextButton(
            child: const Text('ลบ', style: TextStyle(color: Colors.red)),
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseFirestore.instance.collection('posts').doc(postId).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ลบโพสต์เรียบร้อยแล้ว')),
      );
    }
  }

  // ✅ แก้ไขโพสต์
  void _editPostDialog(BuildContext context, String postId, String oldText) {
    final controller = TextEditingController(text: oldText);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('แก้ไขโพสต์'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'แก้ไขข้อความ...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            child: const Text('ยกเลิก'),
            onPressed: () => Navigator.pop(context),
          ),
          TextButton(
            child: const Text('บันทึก'),
            onPressed: () async {
              final newText = controller.text.trim();
              if (newText.isNotEmpty) {
                await FirebaseFirestore.instance
                    .collection('posts')
                    .doc(postId)
                    .update({'text': newText});
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('แก้ไขโพสต์เรียบร้อยแล้ว')),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
