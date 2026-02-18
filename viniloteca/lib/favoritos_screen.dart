import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:viniloteca/foros.dart'; // Importamos el modelo ForumPost
import 'package:viniloteca/topic_detail_screen.dart'; // Para ir al detalle
import 'custom_app_bar.dart';
import 'custom_drawer.dart';

class FavoritosScreen extends StatefulWidget {
  final int userId;
  const FavoritosScreen({super.key, required this.userId});

  @override
  State<FavoritosScreen> createState() => _FavoritosScreenState();
}

class _FavoritosScreenState extends State<FavoritosScreen> {
  List<ForumPost> _favPosts = [];
  bool _isLoading = true;
  
  // URL API (Ajusta a 10.0.2.2 si usas emulador Android)
  final String baseUrl = "http://localhost:3000"; 

  @override
  void initState() {
    super.initState();
    _fetchFavoritos();
  }

  // Cargar favoritos desde la API
  Future<void> _fetchFavoritos() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/mis_favoritos?user_id=${widget.userId}'));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final List<dynamic> list = data['data'];
          if (mounted) {
            setState(() {
              // Convertimos el JSON a objetos ForumPost usando la fábrica que ya creamos en foros.dart
              _favPosts = list.map((json) => ForumPost.fromJson(json)).toList();
              _isLoading = false;
            });
          }
        } else {
          if (mounted) setState(() => _isLoading = false);
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      print("Error cargando favoritos: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Construir la tarjeta (Copia visual de foros.dart para consistencia)
  Widget _buildFavCard(ForumPost post) {
    return GestureDetector(
      onTap: () {
        // Al volver del detalle, recargamos por si el usuario quitó el favorito allí
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => TopicDetailScreen(post: post, currentUserId: widget.userId)),
        ).then((_) => _fetchFavoritos()); 
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFE6D5B5), // Fondo beige
          border: Border.all(color: Colors.black, width: 2),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // IMAGEN
            Container(
              width: 80, 
              height: 80,
              decoration: BoxDecoration(border: Border.all(color: Colors.black54)),
              child: Image.network(
                post.imagePath, 
                fit: BoxFit.cover, 
                errorBuilder: (c,e,s) => const Icon(Icons.broken_image)
              ),
            ),
            const SizedBox(width: 10),
            
            // CONTENIDO
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(post.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text("por ${post.user}", style: TextStyle(fontSize: 12, color: Colors.grey[800])),
                  const SizedBox(height: 5),
                  Text(post.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 10),
                  
                  // ICONOS (Solo visuales en esta pantalla)
                  Row(
                    children: [
                      // Icono de favorito (Siempre lleno aquí porque es la lista de favoritos)
                      const Icon(Icons.favorite, color: Color(0xFF800000), size: 24),
                      const SizedBox(width: 15),
                      
                      // Likes
                      Icon(post.myVote == 1 ? Icons.thumb_up : Icons.thumb_up_alt_outlined, size: 20),
                      const SizedBox(width: 4),
                      Text('${post.likes}'),
                      
                      const SizedBox(width: 15),
                      
                      // Dislikes
                      Icon(post.myVote == -1 ? Icons.thumb_down : Icons.thumb_down_alt_outlined, size: 20),
                      const SizedBox(width: 4),
                      Text('${post.dislikes}'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF800000), // Fondo rojo oscuro
      appBar: MyAppBar(userId: widget.userId),
      drawer: CustomDrawer(userId: widget.userId),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Colors.white))
        : _favPosts.isEmpty
          ? const Center(
              child: Text(
                "No tienes favoritos guardados.", 
                style: TextStyle(color: Colors.white, fontSize: 18)
              )
            )
          : ListView.builder(
              padding: const EdgeInsets.only(top: 20),
              itemCount: _favPosts.length,
              itemBuilder: (ctx, i) => _buildFavCard(_favPosts[i]),
            ),
    );
  }
}