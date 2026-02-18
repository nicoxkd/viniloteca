import 'package:flutter/material.dart';

class TermsAndConditionsScreen extends StatelessWidget {
  const TermsAndConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE6D5B5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF800000),
        foregroundColor: Colors.white,
        title: const Text('Términos y Condiciones'),
        centerTitle: true,
        elevation: 2,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('1. IDENTIFICACIÓN DEL RESPONSABLE'),
            _buildParagraph(
              'Viniloteca es una plataforma digital operada por VINILOTECA S.L., '
              'con domicilio en España. El presente documento regula el acceso y uso '
              'de la aplicación móvil Viniloteca y los servicios ofrecidos a través de ella.'
            ),

            _buildSectionTitle('2. OBJETO Y ÁMBITO DE APLICACIÓN'),
            _buildParagraph(
              'Viniloteca es una plataforma que permite a los usuarios registrados '
              'comprar, vender e intercambiar vinilos y productos relacionados con '
              'la música. La plataforma actúa como intermediario, facilitando el '
              'contacto entre compradores y vendedores, sin participar directamente '
              'en las transacciones realizadas entre usuarios.'
            ),

            _buildSectionTitle('3. REGISTRO DE USUARIOS'),
            _buildParagraph(
              'Para utilizar los servicios de Viniloteca, es necesario registrarse '
              'proporcionando información veraz y actualizada. El usuario se compromete a:\n\n'
              '• Ser mayor de 14 años (conforme a la normativa española de protección de datos)\n'
              '• Proporcionar datos veraces durante el registro\n'
              '• Mantener la confidencialidad de sus credenciales de acceso\n'
              '• Notificar cualquier uso no autorizado de su cuenta'
            ),

            _buildSectionTitle('4. USO DE LA PLATAFORMA'),
            _buildParagraph(
              'El usuario se compromete a utilizar Viniloteca de forma responsable y lícita. '
              'Queda expresamente prohibido:\n\n'
              '• Publicar contenido falso, fraudulento o engañoso\n'
              '• Publicar productos falsificados o de procedencia ilícita\n'
              '• Utilizar la plataforma para fines ilegales\n'
              '• Acosar, amenazar o difamar a otros usuarios\n'
              '• Manipular opiniones o valoraciones\n'
              '• Intentar acceder a cuentas de otros usuarios'
            ),

            _buildSectionTitle('5. COMPRAVENTA ENTRE USUARIOS'),
            _buildParagraph(
              'Las transacciones realizadas entre usuarios son responsabilidad exclusiva '
              'de las partes involucradas. Viniloteca:\n\n'
              '• No garantiza la calidad, autenticidad o legalidad de los productos publicados\n'
              '• No interviene en disputas entre usuarios\n'
              '• Se reserva el derecho de eliminar anuncios que incumplan estas condiciones\n\n'
              'El vendedor es responsable de cumplir con el derecho de desistimiento del '
              'consumidor (14 días naturales) cuando aplique según la Ley de Ordenación '
              'del Comercio Minorista.'
            ),

            _buildSectionTitle('6. PROPIEDAD INTELECTUAL'),
            _buildParagraph(
              'Todo el contenido de la aplicación (diseños, logotipos, textos, código) '
              'es propiedad de Viniloteca o de sus legítimos titulares. Los usuarios '
              'conservan los derechos sobre el contenido que publican, otorgando a '
              'Viniloteca una licencia para mostrarlo dentro de la plataforma.'
            ),

            _buildSectionTitle('7. PROTECCIÓN DE DATOS PERSONALES (RGPD)'),
            _buildParagraph(
              'De conformidad con el Reglamento General de Protección de Datos (RGPD) '
              'y la Ley Orgánica 3/2018 de Protección de Datos, informamos que:\n\n'
              '• Responsable del tratamiento: VINILOTECA S.L.\n'
              '• Finalidad: Gestión de la cuenta de usuario, prestación de servicios, '
              'envío de comunicaciones comerciales (con consentimiento previo)\n'
              '• Base legal: Consentimiento del usuario y ejecución del contrato\n'
              '• Destinatarios: No se cederán datos a terceros salvo obligación legal\n'
              '• Conservación: Los datos se conservarán mientras se mantenga la relación '
              'contractual y durante el tiempo necesario para cumplir obligaciones legales'
            ),

            _buildSectionTitle('8. DERECHOS DEL USUARIO'),
            _buildParagraph(
              'El usuario puede ejercer los siguientes derechos en cualquier momento:\n\n'
              '• Acceso: Conocer qué datos personales tratamos\n'
              '• Rectificación: Corregir datos inexactos o incompletos\n'
              '• Supresión: Solicitar la eliminación de sus datos\n'
              '• Oposición: Oponerse al tratamiento de sus datos\n'
              '• Limitación: Restringir el tratamiento en determinados casos\n'
              '• Portabilidad: Recibir sus datos en formato estructurado\n\n'
              'Para ejercer estos derechos, puede contactarnos a través de la '
              'sección de ayuda de la aplicación o enviando un correo a '
              'privacidad@viniloteca.es'
            ),

            _buildSectionTitle('9. LIMITACIÓN DE RESPONSABILIDAD'),
            _buildParagraph(
              'Viniloteca no será responsable de:\n\n'
              '• Daños derivados de la interrupción del servicio\n'
              '• Pérdidas económicas por transacciones entre usuarios\n'
              '• Contenido publicado por los usuarios\n'
              '• Virus o elementos dañinos introducidos por terceros\n'
              '• Uso indebido de la plataforma por parte de usuarios'
            ),

            _buildSectionTitle('10. MODIFICACIONES'),
            _buildParagraph(
              'Viniloteca se reserva el derecho de modificar estos Términos y Condiciones '
              'en cualquier momento. Los cambios serán comunicados a los usuarios a través '
              'de la aplicación o por correo electrónico. El uso continuado de la plataforma '
              'tras la notificación implica la aceptación de las nuevas condiciones.'
            ),

            _buildSectionTitle('11. LEGISLACIÓN APLICABLE'),
            _buildParagraph(
              'Los presentes Términos y Condiciones se rigen por la legislación española. '
              'Para cualquier controversia que pudiera derivarse del acceso o uso de la '
              'aplicación, las partes se someten a los Juzgados y Tribunales de la ciudad '
              'del domicilio del usuario, cuando este tenga la condición de consumidor.'
            ),

            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF800000).withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.info_outline, color: Color(0xFF800000), size: 28),
                  const SizedBox(height: 8),
                  Text(
                    'Última actualización: ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}',
                    style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // Botón para aceptar
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF800000),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'ENTENDIDO',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Color(0xFF800000),
        ),
      ),
    );
  }

  Widget _buildParagraph(String text) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          height: 1.6,
          color: Colors.black87,
        ),
      ),
    );
  }
}
