import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:viniloteca/foros.dart';
import 'package:viniloteca/public_profile_screen.dart'; // <--- ¡ASEGÚRATE DE TENER ESTE IMPORT!

// Clase auxiliar para el árbol de comentarios
class CommentNode {
  final Map<String, dynamic> data;
  final List<CommentNode> children;
  CommentNode(this.data) : children = [];
}

class TopicDetailScreen extends StatefulWidget {
  final ForumPost post; 
  final int currentUserId;

  const TopicDetailScreen({super.key, required this.post, required this.currentUserId});

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
  List<CommentNode> _commentTree = [];
  bool _isLoading = true;
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  String _replyingToUserName = '';
  int? _replyingToCommentId; 

  // Ajusta la IP si es necesario (localhost para Chrome)
  final String baseUrl = "http://localhost:3000"; 

  @override
  void initState() {
    super.initState();
    _fetchComments();
  }

  // --- NAVEGACIÓN A PERFILES ---
  
  // 1. Ir al perfil del CREADOR del tema
  void _goToUserProfile() {
    print("Navegando al perfil del creador: ${widget.post.creatorId}"); // Debug
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PublicProfileScreen(userId: widget.post.creatorId),
      ),
    );
  }

  // 2. Ir al perfil de un COMENTARISTA
  void _goToCommenterProfile(int userId) {
    print("Navegando al perfil del comentarista: $userId"); // Debug
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PublicProfileScreen(userId: userId),
      ),
    );
  }

  // --- LÓGICA DE COMENTARIOS ---

  List<CommentNode> _buildCommentTree(List<dynamic> rawComments) {
    final Map<int, CommentNode> nodeMap = {};
    for (var c in rawComments) { nodeMap[c['id_comentario']] = CommentNode(c); }
    final List<CommentNode> roots = [];
    for (var c in rawComments) {
      final node = nodeMap[c['id_comentario']]!;
      final parentId = c['id_respuesta_a'];
      if (parentId == null) { roots.add(node); }
      else {
        if (nodeMap.containsKey(parentId)) { nodeMap[parentId]!.children.add(node); }
        else { roots.add(node); } // Si el padre no existe, lo mostramos como raíz
      }
    }
    return roots;
  }

  Future<void> _fetchComments() async {
    try {
      final url = '$baseUrl/comentarios?id_tema=${widget.post.id}&user_id=${widget.currentUserId}';
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          if (mounted) {
            setState(() {
              _commentTree = _buildCommentTree(data['data']);
              _isLoading = false;
            });
          }
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      print("Error Conexión: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- WIDGET RECURSIVO PARA PINTAR COMENTARIOS ---
  Widget _buildCommentNodeWidget(CommentNode node, {int depth = 0}) {
    final com = node.data;
    final bool isMine = com['id_usuario'] == widget.currentUserId;
    final int currentVote = com['mi_voto'] ?? 0;
    final int commenterId = com['id_usuario']; // ID del usuario que comentó

    Widget commentCard = Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade400),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // FOTO DEL COMENTARISTA (CLICABLE)
              GestureDetector(
                onTap: () => _goToCommenterProfile(commenterId),
                child: CircleAvatar(
                  radius: 12,
                  backgroundImage: com['ruta_foto'] != null ? NetworkImage(com['ruta_foto']) : null,
                  child: com['ruta_foto'] == null ? const Icon(Icons.person, size: 15) : null,
                ),
              ),
              const SizedBox(width: 8),
              
              // NOMBRE DEL COMENTARISTA (CLICABLE)
              Expanded(
                child: GestureDetector(
                  onTap: () => _goToCommenterProfile(commenterId),
                  child: Text(
                    com['nombre'], 
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, decoration: TextDecoration.underline),
                  ),
                ),
              ),
              
              Text(com['fecha_formateada'], style: const TextStyle(fontSize: 10, color: Colors.grey)),
              
              if (isMine)
                GestureDetector(
                  onTap: () => _deleteComment(com['id_comentario']),
                  child: const Padding(
                    padding: EdgeInsets.only(left: 8.0),
                    child: Icon(Icons.delete, color: Colors.red, size: 16),
                  ),
                )
            ],
          ),
          const SizedBox(height: 4),
          Text(com['texto'], style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 8),
          
          // BOTONES DE ACCIÓN
          Row(
            children: [
              GestureDetector(onTap: () => _voteComment(com, 1), child: Row(children: [Icon(currentVote == 1 ? Icons.thumb_up : Icons.thumb_up_alt_outlined, color: currentVote == 1 ? Colors.blue : Colors.grey[700], size: 16), const SizedBox(width: 4), Text('${com['likes'] ?? 0}', style: const TextStyle(fontSize: 12))])),
              const SizedBox(width: 15),
              GestureDetector(onTap: () => _voteComment(com, -1), child: Row(children: [Icon(currentVote == -1 ? Icons.thumb_down : Icons.thumb_down_alt_outlined, color: currentVote == -1 ? Colors.red : Colors.grey[700], size: 16), const SizedBox(width: 4), Text('${com['dislikes'] ?? 0}', style: const TextStyle(fontSize: 12))])),
              const SizedBox(width: 15),
              GestureDetector(onTap: () => _setReplyTarget(com['id_comentario'], com['nombre']), child: const Text('Responder', style: TextStyle(color: Color(0xFF800000), fontWeight: FontWeight.bold, fontSize: 12))),
            ],
          ),
        ],
      ),
    );

    if (node.children.isEmpty) return commentCard;
    return Column(children: [commentCard, Container(margin: const EdgeInsets.only(left: 10), padding: const EdgeInsets.only(left: 10), decoration: BoxDecoration(border: Border(left: BorderSide(color: Colors.grey.shade400, width: 2))), child: Column(children: node.children.map((childNode) => _buildCommentNodeWidget(childNode, depth: depth + 1)).toList()))]);
  }

  // --- MÉTODOS DE ACCIÓN (Votar, Publicar, Borrar) ---
  
  Future<void> _voteComment(Map<String, dynamic> comment, int tipo) async {
    if (widget.currentUserId == 0) return;
    final commentId = comment['id_comentario'];
    final oldVote = comment['mi_voto'] ?? 0;
    setState(() {
      if (oldVote == tipo) { comment['mi_voto'] = 0; if (tipo == 1) comment['likes']--; else comment['dislikes']--; } 
      else { if (oldVote == 1) comment['likes']--; if (oldVote == -1) comment['dislikes']--; comment['mi_voto'] = tipo; if (tipo == 1) comment['likes']++; else comment['dislikes']++; }
    });
    try { await http.post(Uri.parse('$baseUrl/votar_comentario'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'id_usuario': widget.currentUserId, 'id_comentario': commentId, 'tipo': tipo})); } catch (e) { _fetchComments(); }
  }

  Future<void> _postComment() async {
    if (widget.currentUserId == 0) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Inicia sesión para comentar"), backgroundColor: Colors.red)); return; }
    if (_commentController.text.trim().isEmpty) return;
    try {
      final response = await http.post(Uri.parse('$baseUrl/publicar_comentario'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({ 'id_tema': widget.post.id, 'id_usuario': widget.currentUserId, 'texto': _commentController.text, 'id_respuesta_a': _replyingToCommentId }));
      if (response.statusCode == 200) {
        _commentController.clear();
        setState(() { _replyingToCommentId = null; _replyingToUserName = ''; });
        FocusScope.of(context).unfocus();
        await _fetchComments();
      }
    } catch (e) { print(e); }
  }

  void _setReplyTarget(int commentId, String userName) {
    setState(() { _replyingToCommentId = commentId; _replyingToUserName = userName; });
    FocusScope.of(context).requestFocus(FocusNode());
  }

  Future<void> _deleteComment(int commentId) async {
    try {
      final response = await http.post(Uri.parse('$baseUrl/borrar_comentario'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({ 'id_comentario': commentId, 'id_usuario': widget.currentUserId }));
      if (response.statusCode == 200) { _fetchComments(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Eliminado"))); }
    } catch (e) { print(e); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE6D5B5),
      appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)), title: const Text('Tema', style: TextStyle(color: Colors.black))),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                children: [
                  // --- FICHA DEL TEMA ---
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            // FOTO CREADOR CLICABLE
                            GestureDetector(
                              onTap: _goToUserProfile, // <--- AQUÍ
                              child: CircleAvatar(
                                radius: 30, backgroundColor: Colors.grey[300],
                                backgroundImage: widget.post.creatorImage.isNotEmpty ? NetworkImage(widget.post.creatorImage) : null,
                                child: widget.post.creatorImage.isEmpty ? const Icon(Icons.person, color: Colors.grey) : null,
                              ),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                // NOMBRE CREADOR CLICABLE
                                GestureDetector(
                                  onTap: _goToUserProfile, // <--- AQUÍ
                                  child: Text(widget.post.user, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, decoration: TextDecoration.underline)),
                                ),
                                Text("#${widget.post.creatorToken}", style: const TextStyle(color: Colors.grey)),
                                Text(widget.post.date, style: const TextStyle(fontSize: 12)),
                              ]),
                            )
                          ],
                        ),
                        const SizedBox(height: 15),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black), borderRadius: BorderRadius.circular(10)),
                          child: Text(widget.post.body.isEmpty ? "..." : widget.post.body, style: const TextStyle(fontSize: 16)),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: Colors.black, thickness: 1),
                  
                  // --- ÁRBOL DE COMENTARIOS ---
                  _isLoading 
                    ? const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()))
                    : _commentTree.isEmpty
                      ? const Padding(padding: EdgeInsets.all(20), child: Center(child: Text("Sé el primero en comentar.")))
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 15),
                          child: Column(children: _commentTree.map((node) => _buildCommentNodeWidget(node)).toList()),
                        ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          
          // INPUT
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 5, offset: const Offset(0, -2))]),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_replyingToUserName.isNotEmpty)
                  Container(margin: const EdgeInsets.only(bottom: 5), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), color: Colors.blue[50], child: Row(mainAxisSize: MainAxisSize.min, children: [Text("Respondiendo a $_replyingToUserName", style: const TextStyle(fontSize: 12, color: Colors.blue)), const SizedBox(width: 10), GestureDetector(onTap: () => setState(() { _replyingToCommentId = null; _replyingToUserName = ''; }), child: const Icon(Icons.close, size: 16, color: Colors.blue))])),
                Row(children: [Expanded(child: TextField(controller: _commentController, decoration: const InputDecoration(hintText: "Escribe tu opinión...", border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 5)))), const SizedBox(width: 10), IconButton(icon: const Icon(Icons.send, color: Color(0xFF800000)), onPressed: _postComment)]),
              ],
            ),
          )
        ],
      ),
    );
  }
}