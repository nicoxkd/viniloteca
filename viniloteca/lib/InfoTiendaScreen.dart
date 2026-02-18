import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart'; 
import 'tiendas.dart'; // Import relativo (misma carpeta)    
import 'public_profile_screen.dart'; // <--- IMPORTANTE: Necesario para ir al perfil
import 'custom_app_bar.dart';
import 'custom_drawer.dart';

class Review {
  final String user;
  final String userId; // El token visual (#TKN...)
  final int numericId; // <--- NUEVO: El ID numérico real para la navegación
  final String date;
  final String text;
  final int rating;
  final Color avatarColor;
  final String? userPhoto;

  Review({
    required this.user,
    required this.userId,
    required this.numericId, // <--- NUEVO
    required this.date,
    required this.text,
    required this.rating,
    required this.avatarColor,
    this.userPhoto,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      user: json['nombre_usuario'] ?? 'Usuario', 
      // Si el backend manda token_usuario lo usamos, si no, fallback
      userId: json['token_usuario'] != null ? "#${json['token_usuario']}" : (json['id_usuario'] != null ? "#${json['id_usuario']}" : '#0000'),
      numericId: json['id_usuario'] ?? 0, // <--- Capturamos el ID para navegar
      date: json['fecha'] ?? '', 
      text: json['texto'] ?? '', 
      // --- CORRECCIÓN ESTRELLAS ---
      // Usamos double.tryParse para aceptar "4.00" de MySQL y luego pasamos a int
      rating: (double.tryParse(json['valoracion'].toString()) ?? 5.0).toInt(),
      avatarColor: Colors.blueAccent,
      // --- CORRECCIÓN FOTOS ---
      // Intentamos leer de varios campos posibles para asegurar que pillamos la foto y hacemos trim
      userPhoto: (json['ruta_foto'] ?? json['foto_usuario'] ?? json['foto'])?.toString().trim(), 
    );
  }
}

class InfoTiendaScreen extends StatefulWidget {
  final Store store;
  final String? nombreUsuario;
  final int? userId; 

  const InfoTiendaScreen({
    super.key, 
    required this.store, 
    this.nombreUsuario,
    this.userId, 
  });

  @override
  State<InfoTiendaScreen> createState() => _InfoTiendaScreenState();
}

class _InfoTiendaScreenState extends State<InfoTiendaScreen> {

  String get baseUrl {
    if (kIsWeb) return "http://localhost:3000";
    return "http://10.0.2.2:3000";
  }
  
  List<Review> _reviews = []; 
  bool _isLoading = true; 

  // --- VARIABLES PARA TUS DATOS REALES ---
  String _myToken = "???";
  String? _myPhotoUrl;

  // Variable para la media de valoraciones
  double _averageRating = 0.0;

  @override
  void initState() {
    super.initState();
    // Inicializamos con la valoración de la tienda
    _averageRating = widget.store.rating.toDouble();
    // Cargamos reseñas y datos de usuario al iniciar
    _fetchReviews(); 
    _fetchMyUserData(); 
  }

  // Calcular la media de las valoraciones
  void _calculateAverageRating() {
    if (_reviews.isEmpty) {
      if (mounted) {
        setState(() {
          _averageRating = widget.store.rating.toDouble();
        });
      }
      return;
    }
    double total = 0;
    for (var review in _reviews) {
      total += review.rating;
    }
    if (mounted) {
      setState(() {
        _averageRating = total / _reviews.length;
      });
    }
  }

  // Carga tus datos (Token y Foto) para usarlos si comentas
  Future<void> _fetchMyUserData() async {
    if (widget.userId == null) return;
    try {
      final response = await http.get(Uri.parse('$baseUrl/profile?id=${widget.userId}'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final userData = data['data'];
          if (mounted) {
            setState(() {
              _myToken = userData['token'] ?? "UNKNOWN"; 
              _myPhotoUrl = userData['ruta_foto']; 
            });
          }
        }
      }
    } catch (e) {
      print("Error cargando datos de usuario: $e");
    }
  }

  Future<void> _fetchReviews() async {
    try {
      final url = Uri.parse('$baseUrl/reviews?id_tienda=${widget.store.id}');
      print("Fetching reviews from: $url"); // Depuración

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final List<dynamic> reviewsJson = data['data'];
          if (mounted) {
            setState(() {
              _reviews = reviewsJson.map((json) => Review.fromJson(json)).toList();
              _isLoading = false;
            });
            _calculateAverageRating(); // Calculamos la media después de cargar
          }
        } else {
          print("API Error: ${data['message']}");
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
            _calculateAverageRating();
          }
        }
      } else {
        print("Server Error: ${response.statusCode}");
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          _calculateAverageRating();
        }
      }
    } catch (e) {
      print("Connection Error: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _calculateAverageRating();
      }
    }
  }

  Future<void> _postReview(String text, int rating) async {
    if (widget.userId == null) {
       ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error: Inicia sesión para opinar.")),
      );
      return;
    }

    // 1. CREAMOS LA RESEÑA VISUALMENTE (Optimistic UI)
    // Ahora usamos los datos reales (_myToken y _myPhotoUrl) que cargamos al inicio
    final newReview = Review(
      user: widget.nombreUsuario ?? "Yo",
      userId: "#$_myToken", 
      numericId: widget.userId!, // <--- ID Real
      date: "Ahora", 
      text: text,
      rating: rating,
      avatarColor: Colors.teal[200]!,
      userPhoto: _myPhotoUrl, // <--- Foto real
    );

    setState(() {
      _reviews.insert(0, newReview);
    });
    _calculateAverageRating(); // Recalculamos la media al añadir

    try {
      final bodyData = {
          'id_tienda': widget.store.id,
          'id_usuario': widget.userId, 
          'text': text,
          'rating': rating,
      };

      final response = await http.post(
        Uri.parse('$baseUrl/add_review'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(bodyData),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("¡Reseña guardada!"), backgroundColor: Colors.green),
        );
        // Recargar desde servidor para confirmar que se guardó en BD
        // Esto asegura que si recargas la página, la reseña sigue ahí con los datos correctos
        _fetchReviews(); 
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error al guardar"), backgroundColor: Colors.orange),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error de conexión: $e"), backgroundColor: Colors.red),
      );
    }
  }

  bool _verificarSesion() {
    if (widget.userId == null) { 
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("🔒 Inicia sesión para dejar una reseña"),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
        ),
      );
      return false;
    }
    return true;
  }

  void _mostrarDialogoResena() {
    if (!_verificarSesion()) return;

    final textController = TextEditingController();
    double rating = 5.0;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("Escribe tu reseña"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Publicando como: ${widget.nombreUsuario}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 10),
                  TextField(
                    controller: textController,
                    maxLines: 3,
                    decoration: const InputDecoration(hintText: "Cuéntanos tu experiencia...", border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("Puntuación: "),
                      DropdownButton<double>(
                        value: rating,
                        items: [1, 2, 3, 4, 5].map((e) => DropdownMenuItem(value: e.toDouble(), child: Text(e.toStringAsFixed(0)))).toList(),
                        onChanged: (val) {
                          setDialogState(() => rating = val!);
                        },
                      )
                    ],
                  )
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF800000)),
                  onPressed: () {
                    if (textController.text.isNotEmpty) {
                      Navigator.pop(context); 
                      _postReview(textController.text, rating.toInt());
                    }
                  },
                  child: const Text("Publicar", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Función inteligente para imágenes de tienda (HTTP o Assets)
  Widget _buildStoreImage(String path) {
    if (path.isEmpty) {
        return Container(height: 200, color: Colors.grey, child: const Icon(Icons.store, color: Colors.white));
    }

    final cleanPath = path.trim(); 

    if (cleanPath.startsWith('http')) {
      return Image.network(
        cleanPath, 
        width: double.infinity, height: 200, fit: BoxFit.cover,
        errorBuilder: (c, e, s) => Container(height: 200, color: Colors.grey, child: const Icon(Icons.broken_image, color: Colors.white)),
      );
    }
    
    final assetPath = cleanPath.startsWith('assets/') ? cleanPath : 'assets/$cleanPath';
    return Image.asset(
      assetPath, width: double.infinity, height: 200, fit: BoxFit.cover,
      errorBuilder: (c, e, s) => Container(height: 200, color: Colors.grey, child: const Icon(Icons.store, color: Colors.white)),
    );
  }

  // --- NAVEGACIÓN AL PERFIL ---
  void _goToUserProfile(int userId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PublicProfileScreen(userId: userId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MyAppBar(
        nombreUsuario: widget.nombreUsuario, 
        userId: widget.userId, 
      ),
      drawer: CustomDrawer(nombreUsuario: widget.nombreUsuario, userId: widget.userId),
      backgroundColor: const Color(0xFFE6D5B5), 
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 200, color: Colors.grey[400],
              child: Stack(
                alignment: Alignment.center,
                children: [
                   _buildStoreImage(widget.store.imagePath),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Expanded(child: Text(widget.store.title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, fontFamily: 'Serif'))),
                      // Usamos _averageRating para las estrellas y el texto
                      Row(children: [...List.generate(5, (index) => Icon(index < _averageRating.round() ? Icons.star : Icons.star_border, color: Colors.amber, size: 20)), const SizedBox(width: 5), Text("${_averageRating.toStringAsFixed(1)}/5", style: const TextStyle(fontWeight: FontWeight.bold))]),
                  ]),
                  Text(widget.store.location, style: const TextStyle(fontSize: 14, color: Colors.black87)),
                  const SizedBox(height: 15),
                  Container(decoration: BoxDecoration(border: Border.all(color: Colors.black), color: const Color(0xFFDCC8A8)), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Container(padding: const EdgeInsets.symmetric(vertical: 4), decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.black))), child: const Text("ETIQUETAS", textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold))), Padding(padding: const EdgeInsets.all(8.0), child: Text(widget.store.tags, style: TextStyle(color: Colors.grey[700], fontStyle: FontStyle.italic), textAlign: TextAlign.center))])),
                  const SizedBox(height: 15),
                  Text(widget.store.description, style: const TextStyle(fontSize: 15, height: 1.2)),
                ],
              ),
            ),
            Container(
              color: const Color(0xFF800000), padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Align(alignment: Alignment.centerRight, child: GestureDetector(onTap: _mostrarDialogoResena, child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: const Color(0xFF800000), border: Border.all(color: Colors.white), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 2, offset: const Offset(1,1))]), child: const Text("AÑADIR RESEÑA", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))))),
                  const SizedBox(height: 15),
                  if (_isLoading) const Padding(padding: EdgeInsets.all(20.0), child: CircularProgressIndicator(color: Colors.white))
                  else if (_reviews.isEmpty) const Padding(padding: EdgeInsets.all(20.0), child: Text("No hay reseñas aún. ¡Sé el primero!", style: TextStyle(color: Colors.white70)))
                  else ..._reviews.map((review) => _buildReviewCard(review)).toList(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewCard(Review review) {
    // Usamos un enfoque más robusto para la imagen de perfil con ClipOval y errorBuilder
    Widget profileImage;
    if (review.userPhoto != null && review.userPhoto!.isNotEmpty) {
      final cleanPhoto = review.userPhoto!.trim();
      if (cleanPhoto.startsWith('http')) {
        profileImage = Image.network(
          cleanPhoto,
          width: 50, height: 50, fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => const Icon(Icons.person, size: 30, color: Colors.white),
        );
      } else {
        final assetPath = cleanPhoto.startsWith('assets/') ? cleanPhoto : 'assets/$cleanPhoto';
        profileImage = Image.asset(
          assetPath,
          width: 50, height: 50, fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => const Icon(Icons.person, size: 30, color: Colors.white),
        );
      }
    } else {
      profileImage = const Icon(Icons.person, size: 30, color: Colors.white);
    }

    return Container(
      padding: const EdgeInsets.all(10), margin: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // FOTO DE PERFIL DEL USUARIO (CLICABLE)
              GestureDetector(
                onTap: () => _goToUserProfile(review.numericId),
                child: ClipOval(
                  child: Container(
                    width: 50, height: 50,
                    color: review.avatarColor,
                    child: Center(child: profileImage),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      // NOMBRE (CLICABLE)
                      GestureDetector(
                        onTap: () => _goToUserProfile(review.numericId),
                        child: RichText(text: TextSpan(style: const TextStyle(color: Colors.white), children: [
                          TextSpan(text: review.user, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, decoration: TextDecoration.underline)),
                          const TextSpan(text: "  "),
                          TextSpan(text: review.userId, style: const TextStyle(color: Colors.white54, fontSize: 12, decoration: TextDecoration.none))
                        ])),
                      ),
                      Text(review.date, style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ]),
                  const SizedBox(height: 5),
                  Text(review.text, style: const TextStyle(color: Colors.white, fontSize: 13)),
                  const SizedBox(height: 5),
                  Row(children: List.generate(5, (index) => Icon(
                    index < review.rating ? Icons.star : Icons.star_border, 
                    color: Colors.amber, 
                    size: 16
                  ))),
              ])),
          ]),
      ]),
    );
  }
}