/// Configuration de l'application.
class AppConfig {
  /// Adresse de l'API par défaut : 10.0.2.2 désigne l'ordinateur hôte depuis l'émulateur Android.
  /// Sur un téléphone réel, saisir l'adresse IP du PC dans Paramètres > Serveur.
  static const defaultApiUrl = 'http://10.0.2.2:8000/api';

  static const appVersion = '1.0.0';

  /// Taille maximale d'un livrable (identique à la limite du serveur).
  static const maxUploadBytes = 10 * 1024 * 1024;

  static const allowedExtensions = ['pdf', 'docx', 'xlsx', 'png', 'jpg', 'jpeg'];
}
