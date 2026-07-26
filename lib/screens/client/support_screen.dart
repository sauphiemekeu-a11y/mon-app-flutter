import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../theme/app_theme.dart';

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  // Fonction pour appeler le service client (similaire à celle du livreur)
  Future<void> _callSupport(BuildContext context) async {
    final Uri launchUri = Uri(scheme: 'tel', path: '+237698973161'); // Remplacez par votre vrai numéro de support
    
    try {
      if (await canLaunchUrl(launchUri)) {
        await launchUrl(launchUri);
      } else {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de lancer l\'appel.')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur : $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aide et Support'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Section Contact
          Card(
            color: AppTheme.primaryContainer.withOpacity(0.3),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppTheme.primary)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  const Icon(Icons.support_agent, size: 48, color: AppTheme.primary),
                  const SizedBox(height: 8),
                  const Text('Besoin d\'aide immédiate ?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('Notre service client est disponible 7j/7 de 8h à 22h.', textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => _callSupport(context),
                    icon: const Icon(Icons.phone, color: Colors.white),
                    label: const Text('Appeler le support', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.success,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  )
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          
          // Section FAQ
          const Text('Questions fréquentes (FAQ)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: const [
                ExpansionTile(
                  title: Text('Comment annuler une commande ?', style: TextStyle(fontWeight: FontWeight.w500)),
                  children: [
                    Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text('Vous pouvez annuler une commande tant qu\'elle n\'a pas encore été acceptée par un livreur. Allez dans vos commandes et cliquez sur "Annuler".'),
                    )
                  ],
                ),
                ExpansionTile(
                  title: Text('Quels sont les délais de livraison ?', style: TextStyle(fontWeight: FontWeight.w500)),
                  children: [
                    Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text('En moyenne, nos livraisons s\'effectuent entre 30 et 45 minutes selon votre zone géographique et l\'état du trafic.'),
                    )
                  ],
                ),
                ExpansionTile(
                  title: Text('Les paiements sont-ils sécurisés ?', style: TextStyle(fontWeight: FontWeight.w500)),
                  children: [
                    Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Text('Vous payez directement à la livraison, en espèces ou par Mobile Money. C\'est 100% sécurisé et sans risque pour vous.'),
                    )
                  ],
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}