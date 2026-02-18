import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;


class ProfileScreen extends StatefulWidget {
  final int userId;

  const ProfileScreen({super.key, required this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _descriptionController = TextEditingController();
  bool _isEditingDescription = false;
  bool _isLoading = true;

  final ImagePicker _picker = ImagePicker();

  String _userName = "";
  String _userToken = "";
  int _userContributions = 0;
  String _memberSince = "";
  String _profileImageUrl = "";

  // Cambia localhost si usas Android o móvil físico
  final String baseUrl = "http://localhost:3000";

  late final String getProfileUrl = "$baseUrl/profile";
  late final String updateDescUrl = "$baseUrl/update_description";
  late final String uploadPhotoUrl = "$baseUrl/upload_profile_picture";

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  // ------------------------------------------------------------
  //               OBTENER DATOS DEL PERFIL
  // ------------------------------------------------------------
  Future<void> _fetchProfileData() async {
    try {
      final response = await http.get(Uri.parse('$getProfileUrl?id=${widget.userId}'));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['success'] == true) {
          final userData = data['data'];
          if (!mounted) return;

          String rawUrl = userData['ruta_foto'] ?? "";

          // Asegurar URL absoluta
          if (rawUrl.isNotEmpty) {
            rawUrl = rawUrl.trim();

            if (!rawUrl.startsWith("http")) {
              // Evitar doble slash
              if (rawUrl.startsWith("/")) {
                rawUrl = rawUrl.substring(1);
              }
              rawUrl = "$baseUrl/$rawUrl";
            }

            // Anti-caché para Web
            if (kIsWeb) {
              rawUrl += "?v=${DateTime.now().millisecondsSinceEpoch}";
            }
          }

          setState(() {
            _userName = userData['nombre'] ?? "Usuario";
            _userToken = userData['token'] ?? "UNKNOWN";
            _userContributions = userData['aportaciones'] ?? 0;
            _memberSince = userData['fecha_union'] ?? "";
            _descriptionController.text = userData['descripcion'] ?? "";
            _profileImageUrl = rawUrl;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      print("Error perfil: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ------------------------------------------------------------
  //               SUBIR/ACTUALIZAR FOTO PERFIL
  // ------------------------------------------------------------
  Future<void> _pickAndUploadImage() async {
    try {
      final XFile? pickedFile =
          await _picker.pickImage(source: ImageSource.gallery);

      if (pickedFile == null) return;

      setState(() => _isLoading = true);

      var request = http.MultipartRequest('POST', Uri.parse(uploadPhotoUrl));
      request.fields['id_usuario'] = widget.userId.toString();
      request.fields['token'] = _userToken;

      if (kIsWeb) {
        var bytes = await pickedFile.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes('image', bytes,
            filename: 'upload.jpg'));
      } else {
        request.files
            .add(await http.MultipartFile.fromPath('image', pickedFile.path));
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['success'] == true) {
          String newUrl = data['data']['url'] ?? "";

          // Asegurar URL absoluta
          if (newUrl.isNotEmpty && !newUrl.startsWith("http")) {
            if (newUrl.startsWith("/")) newUrl = newUrl.substring(1);
            newUrl = "$baseUrl/$newUrl";
          }

          // Anti-caché obligatorio
          newUrl += "?v=${DateTime.now().millisecondsSinceEpoch}";

          setState(() {
            _profileImageUrl = newUrl;
            _isLoading = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Foto actualizada'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          _showError(data['message']);
          setState(() => _isLoading = false);
        }
      } else {
        _showError('Error al subir imagen');
        setState(() => _isLoading = false);
      }
    } catch (e) {
      _showError('Error: $e');
      setState(() => _isLoading = false);
    }
  }

  // ------------------------------------------------------------
  //                   GUARDAR DESCRIPCIÓN
  // ------------------------------------------------------------
  Future<void> _saveDescription() async {
    try {
      final response = await http.post(
        Uri.parse(updateDescUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id_usuario': widget.userId,
          'descripcion': _descriptionController.text
        }),
      );

      if (response.statusCode == 200) {
        setState(() => _isEditingDescription = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Descripción guardada'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      _showError('Error al guardar: $e');
    }
  }

  // ------------------------------------------------------------
  //                        ERRORES
  // ------------------------------------------------------------
  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  // ------------------------------------------------------------
  //              WIDGET DE IMAGEN DE PERFIL SEGURO
  // ------------------------------------------------------------
  Widget _buildSafeProfileImage() {
    if (_profileImageUrl.isEmpty) {
      return Container(
        width: 100,
        height: 100,
        decoration:
            BoxDecoration(shape: BoxShape.circle, color: Colors.grey[300]),
        child: const Icon(Icons.person, size: 60, color: Colors.grey),
      );
    }

    return ClipOval(
      child: Container(
        width: 100,
        height: 100,
        color: Colors.grey[300],
        child: Image.network(
          _profileImageUrl,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return const Icon(Icons.person, size: 60, color: Colors.grey);
          },
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  //                        UI / WIDGET TREE
  // ------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFE6D5B5),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF800000)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFE6D5B5),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Mi Perfil',
          style: TextStyle(
              color: Colors.black, fontWeight: FontWeight.bold, fontSize: 22),
        ),
      ),

      // ------------------------------------------------------------
      //                          CUERPO
      // ------------------------------------------------------------
      body: SingleChildScrollView(
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      GestureDetector(
                        onTap: _pickAndUploadImage,
                        child: _buildSafeProfileImage(),
                      ),
                      GestureDetector(
                        onTap: _pickAndUploadImage,
                        child: CircleAvatar(
                          radius: 18,
                          backgroundColor: Colors.red[800],
                          child: const Icon(Icons.camera_alt,
                              color: Colors.white, size: 18),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 20),

                  // INFO DEL PERFIL
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _userName,
                          style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.black),
                        ),
                        Text(
                          '#$_userToken',
                          style: TextStyle(
                              fontSize: 16, color: Colors.grey[700]),
                        ),
                        const SizedBox(height: 15),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Aportaciones: $_userContributions',
                              style: const TextStyle(
                                  fontSize: 14, color: Colors.black87),
                            ),
                            Text(
                              'Desde: $_memberSince',
                              style: const TextStyle(
                                  fontSize: 14, color: Colors.black87),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // ------------------------------------------------------------
              //                       DESCRIPCIÓN
              // ------------------------------------------------------------
              const Text(
                'Descripción:',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black),
              ),
              const SizedBox(height: 8),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.black, width: 1.5),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _isEditingDescription
                          ? TextFormField(
                              controller: _descriptionController,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                hintText: 'Escribe algo sobre ti...',
                                isDense: true,
                              ),
                              style: const TextStyle(fontSize: 16),
                            )
                          : Text(
                              _descriptionController.text.isEmpty
                                  ? "Sin descripción..."
                                  : _descriptionController.text,
                              style: const TextStyle(
                                  fontSize: 16, color: Colors.black87),
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 8.0),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            if (_isEditingDescription) {
                              _saveDescription();
                            } else {
                              _isEditingDescription = true;
                            }
                          });
                        },
                        child: Icon(
                          _isEditingDescription
                              ? Icons.check_circle
                              : Icons.edit,
                          color: _isEditingDescription
                              ? Colors.green
                              : Colors.black,
                          size: 24,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
