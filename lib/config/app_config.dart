// Réglages généraux de l'application. Modifie ici le nom, la devise, etc.

class AppConfig {
  /// Nom affiché en haut et sur les documents imprimés.
  static const nomAppli = 'Gestion Budgétaire';
  static const nomOrganisation = 'Agence de promotion de l\'entrepreneuriat des jeunes';

  /// Devise affichée à côté des montants.
  static const devise = 'DA';

  /// Seuil d'alerte par défaut si un exercice n'en définit pas (85 %).
  static const seuilAlerteParDefaut = 0.85;

  /// Rôles qui voient TOUTES les structures (les autres ne voient que la leur).
  static const rolesGlobaux = ['Super admin', 'Admin'];

  /// Mentions de signature des documents imprimés (titre de chaque case).
  static const signatureDemandeur = 'Le demandeur';
  static const signatureBudget = 'Département Budget';
  static const signatureDirection = 'La Direction';
}
