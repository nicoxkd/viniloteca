import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'login_screen.dart';

class MyAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String? nombreUsuario;
  final int? userId;

  const MyAppBar({super.key, this.nombreUsuario, this.userId});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFe6d5b5),
        border: Border(bottom: BorderSide(color: Colors.black, width: 3.0)),
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Botón Hamburguesa que ABRE el Drawer
            Expanded(
              flex: 1,
              child: IconButton(
                icon: const Icon(Icons.menu, size: 35, color: Colors.black),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
            
            // Logo Central (Vuelve a Home)
            Expanded(
              flex: 2,
              child: GestureDetector(
                onTap: () => Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => HomeScreen(nombreUsuario: nombreUsuario, userId: userId)), (route) => false),
                child: Image.asset('assets/logo.png', fit: BoxFit.contain, height: 70),
              ),
            ),

            // Icono de Perfil
            _buildProfileIcon(context),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileIcon(BuildContext context) {
    return Expanded(
      flex: 1,
      child: Container(
        height: double.infinity,
        color:Colors.red,
        child: nombreUsuario == null
            ? IconButton(icon: const Icon(Icons.person, color: Colors.white, size: 35), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const LoginScreen())))
            : PopupMenuButton<String>(
                icon: const Icon(Icons.person, color: Colors.white, size: 35),
                onSelected: (val) {
                  if (val == 'profile') Navigator.push(context, MaterialPageRoute(builder: (context) => ProfileScreen(userId: userId!)));
                  if (val == 'logout') Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const HomeScreen()), (route) => false);
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'profile', child: Text("Ver Perfil")),
                  const PopupMenuItem(value: 'logout', child: Text("Cerrar Sesión")),
                ],
              ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(80);
}