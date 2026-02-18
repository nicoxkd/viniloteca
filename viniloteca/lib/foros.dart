import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb; 
import 'package:viniloteca/topic_detail_screen.dart';
import 'custom_app_bar.dart';
import 'custom_drawer.dart';

// 1. MODELO DE DATOS
class ForumPost {
  int id;
  String title;
  String body;
  String user;
  int creatorId; // <--- NUEVO: ID del usuario que creó el post
  String creatorToken; 
  String creatorImage; 
  String imagePath;    
  String date;
  int likes;
  int dislikes;
  bool isFavorite;
  int myVote;

  ForumPost({
    required this.id,
    required this.title,
    required this.body,
    required this.user,
    required this.creatorId, // <--- NUEVO
    required this.creatorToken, 
    required this.creatorImage, 
    required this.imagePath,
    required this.date,
    required this.likes,
    required this.dislikes,
    this.isFavorite = false,
    this.myVote = 0,
  });

  factory ForumPost.fromJson(Map<String, dynamic> json) {
    return ForumPost(
      id: json['id_tema'],
      title: json['titulo'],
      body: json['cuerpo_texto'] ?? "",
      user: json['nombre_creador'] ?? 'Anon',
      creatorId: json['id_usuario_creador'] ?? 0, // <--- MAPEO NUEVO
      creatorToken: json['token_creador'] ?? "UNKNOWN", 
      creatorImage: json['foto_creador'] ?? "", 
      imagePath: json['ruta_foto'] ?? "http://localhost:3000/uploads/logo.png",
      date: json['fecha_formateada'] ?? "",
      likes: json['likes'] ?? 0,
      dislikes: json['dislikes'] ?? 0,
      isFavorite: (json['es_favorito'] ?? 0) > 0, 
      myVote: json['mi_voto'] ?? 0,
    );
  }
}

// ... (El resto del archivo ForumListPage se queda EXACTAMENTE IGUAL) ...
// ... Copia el resto de tu archivo foros.dart aquí si lo necesitas, pero solo cambia la clase ForumPost
class ForumListPage extends StatefulWidget {
  final String? nombreUsuario;
  final int? userId; 

  const ForumListPage({super.key, this.nombreUsuario, this.userId});

  @override
  State<ForumListPage> createState() => _ForumListPageState();
}

class _ForumListPageState extends State<ForumListPage> {
  
  List<ForumPost> _allPosts = []; 
  bool _isLoading = true;
  final ImagePicker _picker = ImagePicker();

  final String baseUrl = "http://localhost:3000"; 
  late final String getTemasUrl = "$baseUrl/temas";
  late final String createTemaUrl = "$baseUrl/crear_tema";
  late final String votarUrl = "$baseUrl/votar_tema";
  late final String favUrl = "$baseUrl/toggle_favorito";

  @override
  void initState() {
    super.initState();
    _fetchTemas(); 
  }

  Future<void> _fetchTemas() async {
    try {
      final uri = Uri.parse('$getTemasUrl?user_id=${widget.userId ?? 0}');
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final List<dynamic> list = data['data'];
          if (!mounted) return;
          setState(() {
            _allPosts = list.map((json) => ForumPost.fromJson(json)).toList();
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      print("Error cargando temas: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _createTopic(String title, String body, XFile? imageFile) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse(createTemaUrl));
      request.fields['titulo'] = title;
      request.fields['cuerpo'] = body;
      request.fields['id_usuario'] = widget.userId.toString();

      if (imageFile != null) {
        if (kIsWeb) {
          var bytes = await imageFile.readAsBytes();
          request.files.add(http.MultipartFile.fromBytes('image', bytes, filename: 'topic.jpg'));
        } else {
          request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));
        }
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        _fetchTemas(); 
        if (!mounted) return;
        Navigator.pop(context); 
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tema publicado'), backgroundColor: Colors.green));
      }
    } catch (e) {
      print("Error creando tema: $e");
    }
  }

  Future<void> _vote(int index, int tipo) async {
    if (widget.userId == null) return; 
    final post = _allPosts[index];
    final oldVote = post.myVote;
    final oldLikes = post.likes;
    final oldDislikes = post.dislikes;

    setState(() {
      if (post.myVote == tipo) { 
        post.myVote = 0;
        if(tipo == 1) post.likes--; else post.dislikes--;
      } else { 
        if(post.myVote == 1) post.likes--; 
        if(post.myVote == -1) post.dislikes--; 
        post.myVote = tipo;
        if(tipo == 1) post.likes++; else post.dislikes++;
      }
    });

    try {
      await http.post(Uri.parse(votarUrl), 
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id_usuario': widget.userId, 'id_tema': post.id, 'tipo': tipo})
      );
    } catch (e) {
      setState(() {
        post.myVote = oldVote;
        post.likes = oldLikes;
        post.dislikes = oldDislikes;
      });
    }
  }

  Future<void> _toggleFav(int index) async {
    if (widget.userId == null) return;
    final post = _allPosts[index];
    setState(() => post.isFavorite = !post.isFavorite); 

    try {
      await http.post(Uri.parse(favUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id_usuario': widget.userId, 'id_tema': post.id})
      );
    } catch (e) {
      setState(() => post.isFavorite = !post.isFavorite); 
    }
  }

  void _showCreateDialog() {
    if (widget.userId == null) {
       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Debes iniciar sesión"), backgroundColor: Colors.red));
       return;
    }
    
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    XFile? selectedImage;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder( 
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text("Nuevo Tema"),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: "Título", border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  TextField(controller: bodyCtrl, maxLines: 3, decoration: const InputDecoration(labelText: "Cuerpo del mensaje", border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () async {
                          final img = await _picker.pickImage(source: ImageSource.gallery);
                          if (img != null) { setDialogState(() => selectedImage = img); }
                        },
                        icon: const Icon(Icons.image),
                        label: const Text("Añadir Foto"),
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF800000), foregroundColor: Colors.white),
                      ),
                      const SizedBox(width: 10),
                      if (selectedImage != null) const Icon(Icons.check_circle, color: Colors.green)
                    ],
                  )
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
              ElevatedButton(
                onPressed: () {
                  if (titleCtrl.text.isNotEmpty) {
                    _createTopic(titleCtrl.text, bodyCtrl.text, selectedImage);
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF800000), foregroundColor: Colors.white),
                child: const Text("Publicar"),
              )
            ],
          );
        }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MyAppBar(nombreUsuario: widget.nombreUsuario, userId: widget.userId),
       drawer: CustomDrawer(nombreUsuario: widget.nombreUsuario, userId: widget.userId),
      backgroundColor: const Color(0xFF800000),
      body: Column(
        children: [
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: _showCreateDialog,
              child: Container(
                margin: const EdgeInsets.only(right: 20, bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                decoration: BoxDecoration(color: const Color(0xFFE6D5B5), border: Border.all(color: Colors.black)),
                child: const Text("NUEVO TEMA", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ),
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : _allPosts.isEmpty
                ? const Center(child: Text("No hay temas aún.", textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 18)))
                : ListView.builder(
                    itemCount: _allPosts.length,
                    itemBuilder: (ctx, i) => _buildPostCard(i),
                  ),
          )
        ],
      ),
    );
  }

  Widget _buildPostCard(int index) {
    final post = _allPosts[index];
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TopicDetailScreen(
              post: post, 
              currentUserId: widget.userId ?? 0 
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: const Color(0xFFE6D5B5), border: Border.all(color: Colors.black, width: 2)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(border: Border.all(color: Colors.black54)),
              child: Image.network(post.imagePath, fit: BoxFit.cover, errorBuilder: (c,e,s) => const Icon(Icons.broken_image)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(post.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text("por ${post.user} - ${post.date}", style: TextStyle(fontSize: 12, color: Colors.grey[800])),
                  const SizedBox(height: 5),
                  Text(post.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      InkWell(
                        onTap: () => _toggleFav(index),
                        child: Icon(post.isFavorite ? Icons.favorite : Icons.favorite_border, color: post.isFavorite ? const Color(0xFF800000) : Colors.black),
                      ),
                      const SizedBox(width: 15),
                      InkWell(
                        onTap: () => _vote(index, 1),
                        child: Row(children: [
                          Icon(post.myVote == 1 ? Icons.thumb_up : Icons.thumb_up_alt_outlined, color: post.myVote == 1 ? Colors.blue : Colors.black, size: 20),
                          const SizedBox(width: 4), Text('${post.likes}'),
                        ]),
                      ),
                      const SizedBox(width: 15),
                      InkWell(
                        onTap: () => _vote(index, -1),
                        child: Row(children: [
                          Icon(post.myVote == -1 ? Icons.thumb_down : Icons.thumb_down_alt_outlined, color: post.myVote == -1 ? Colors.red : Colors.black, size: 20),
                          const SizedBox(width: 4), Text('${post.dislikes}'),
                        ]),
                      ),
                    ],
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}