// Les documents de sortie : fiches à signer et situations budgétaires.
// Chaque méthode renvoie une page HTML complète (voir html_base.dart pour le style).
//
// Pour ajouter un document : copie une méthode, change le contenu, puis ajoute un bouton
// dans lib/ui/pages/page_documents.dart.

import '../config/valeurs.dart';
import '../core/format.dart';
import '../data/depot.dart';
import '../data/parametres.dart';
import '../domain/calculateur.dart';
import '../domain/entites.dart';
import 'html_base.dart' as h;

class GenerateurDocuments {
  final DepotDonnees depot;
  final Utilisateur utilisateur;
  final DateTime Function() maintenant;
  GenerateurDocuments(this.depot, this.utilisateur, {DateTime Function()? horloge})
      : maintenant = horloge ?? DateTime.now;

  Calculateur get _calc => Calculateur(depot);
  String get _aujourdhui => fmtDate(maintenant());
  String get _devise => depot.parametres.devise;
  String get _sigDemandeur => depot.parametres.texte(Cle.signatureDemandeur);
  String get _sigBudget => depot.parametres.texte(Cle.signatureBudget);
  String get _sigDirection => depot.parametres.texte(Cle.signatureDirection);

  /// En-tête commun : organisation et application viennent des paramètres.
  String _entete(String reference) => h.entete(
        reference: reference,
        date: _aujourdhui,
        organisation: depot.parametres.nomOrganisation,
        application: depot.parametres.nomApplication,
      );

  String get _editePar => 'Édité par ${utilisateur.nom} (${utilisateur.role})';

  String _exerciceTexte(String id) => 'Exercice ${depot.exercice(id)?.annee ?? id}';

  // ======================================================== FICHES À SIGNER

  /// Fiche d'engagement, avec cases de signature (demandeur, budget, visa direction).
  String ficheEngagement(Engagement e) {
    final lb = depot.ligneBudget(e.idLigneBud);
    final p = lb == null ? null : depot.ligneParam(lb.idLigneParam);
    final sit = lb == null ? null : _calc.situations(e.idExercice)[lb.id];
    final corps = StringBuffer()
      ..write(_entete('Fiche n° ${e.numero}'))
      ..write(h.titre("Fiche d'engagement", _exerciceTexte(e.idExercice)))
      ..write(h.ficheTable([
        MapEntry('N° de fiche', h.esc(e.numero)),
        MapEntry('Date', h.esc(fmtDate(e.date))),
        MapEntry('Structure', h.esc('${e.codeStructure} — ${depot.nomStructure(e.codeStructure)}')),
        MapEntry('Ligne budgétaire', h.esc('${p?.code ?? ''} — ${p?.intitule ?? e.idLigneBud}')),
        MapEntry('Objet', h.esc(e.objet)),
        MapEntry('Montant engagé', '<b>${h.montant(e.montant)} $_devise</b>'),
        MapEntry('Statut du visa', h.esc(e.statutVisa)),
        if (e.viseur.isNotEmpty) MapEntry('Visé par', h.esc(depot.nomUtilisateur(e.viseur))),
        if (e.observations.isNotEmpty) MapEntry('Observations', h.esc(e.observations)),
      ]));
    if (sit != null) {
      corps
        ..write('<b>Situation de la ligne à la date d\'édition</b>')
        ..write(h.ficheTable([
          MapEntry('Budget actuel', '${h.montant(sit.actuel)} $_devise'),
          MapEntry('Déjà engagé (fiches visées)', '${h.montant(sit.engage)} $_devise'),
          MapEntry('Disponible pour engagement', '${h.montant(sit.dispoEngagement)} $_devise'),
        ]));
    }
    corps
      ..write(h.signatures([
        _sigDemandeur,
        _sigBudget,
        '${_sigDirection} (visa)',
      ]))
      ..write(h.pied(_editePar));
    return h.page(titreOnglet: 'Fiche ${e.numero}', corps: corps.toString());
  }

  /// Ordre de réaménagement / transfert, avec cases de signature.
  String ficheMouvement(Mouvement m) {
    final src = depot.ligneBudget(m.ligneSource);
    final cib = depot.ligneBudget(m.ligneCible);
    final exId = src?.idExercice ?? '';
    final sits = exId.isEmpty ? <String, SituationLigne>{} : _calc.situations(exId);
    String ligne(LigneBudget? b, String id) {
      if (b == null) return h.esc(id);
      final p = depot.ligneParam(b.idLigneParam);
      return h.esc('${b.id} — ${p?.intitule ?? ''}');
    }

    final titre = m.type == TypeMouvement.reamenagement
        ? 'Ordre de réaménagement budgétaire'
        : 'Ordre de transfert budgétaire';
    final corps = StringBuffer()
      ..write(_entete('Mouvement n° ${m.id}'))
      ..write(h.titre(titre, _exerciceTexte(exId)))
      ..write(h.ficheTable([
        MapEntry('N° de mouvement', h.esc(m.id)),
        MapEntry('Type', h.esc(m.type)),
        MapEntry('Date de la demande', h.esc(fmtDate(m.dateDemande))),
        MapEntry('Structure source', h.esc('${m.structSource} — ${depot.nomStructure(m.structSource)}')),
        MapEntry('Ligne source', ligne(src, m.ligneSource)),
        MapEntry('Disponible avant mouvement (source)',
            sits[m.ligneSource] == null ? '-' : '${h.montant(sits[m.ligneSource]!.dispoEngagement)} $_devise'),
        MapEntry('Structure cible', h.esc('${m.structCible} — ${depot.nomStructure(m.structCible)}')),
        MapEntry('Ligne cible', ligne(cib, m.ligneCible)),
        MapEntry('Montant', '<b>${h.montant(m.montant)} $_devise</b>'),
        MapEntry('Motif', h.esc(m.motif)),
        MapEntry('Statut', h.esc(m.statut)),
        if (m.valideur.isNotEmpty)
          MapEntry('Décision de', h.esc('${depot.nomUtilisateur(m.valideur)} le ${fmtDate(m.dateValidation)}')),
      ]))
      ..write(m.type == TypeMouvement.reamenagement
          ? '<p>Mouvement de crédits au sein d\'une même structure.</p>'
          : '<p>Mouvement de crédits entre deux structures différentes : '
              'signatures des deux structures requises.</p>')
      ..write(h.signatures([
        m.type == TypeMouvement.transfert ? 'Structure source' : _sigDemandeur,
        if (m.type == TypeMouvement.transfert) 'Structure cible',
        _sigBudget,
        _sigDirection,
      ]))
      ..write(h.pied('Le mouvement n\'a d\'effet sur le budget qu\'une fois validé. $_editePar'));
    return h.page(titreOnglet: 'Mouvement ${m.id}', corps: corps.toString());
  }

  // ========================================================== SITUATIONS

  /// Situation budgétaire : une section par structure, séparée en DÉPENSES et RECETTES.
  /// `codeBudget` (facultatif) limite la situation à un seul budget (ex : BUD-FONC).
  String situationBudgetaire(String idExercice, List<String> codesStructures, {String codeBudget = ''}) {
    final toutes = _calc.situations(idExercice).values.where((s) {
      if (!codesStructures.contains(s.ligne.codeStructure)) return false;
      return codeBudget.isEmpty || s.param?.codeBudget == codeBudget;
    }).toList();
    final nomBudget = codeBudget.isEmpty ? 'Tous les budgets' : _nomBudget(idExercice, codeBudget);
    final corps = StringBuffer()
      ..write(_entete('Situation budgétaire'))
      ..write(h.titre('Situation budgétaire', '${_exerciceTexte(idExercice)} — $nomBudget'));

    for (final recette in [false, true]) {
      final sits = toutes.where((s) => s.estRecette == recette).toList();
      if (sits.isEmpty) continue;
      corps.write('<h2>${recette ? 'RECETTES' : 'DÉPENSES'}</h2>');
      final tete = recette
          ? '''<tr><th>Code</th><th>Ligne</th><th class="n">Objectif</th><th class="n">Recouvré</th>
            <th class="n">Reste à recouvrer</th><th class="n">Taux de réalisation</th>
            <th class="n">Nbr prévu</th><th class="n">Nbr réalisé</th><th>Contrôle</th></tr>'''
          : '''<tr><th>Code</th><th>Ligne budgétaire</th><th class="n">Notifié</th>
            <th class="n">Réaménag.</th><th class="n">Transferts</th><th class="n">Budget actuel</th>
            <th class="n">Engagé</th><th class="n">Consommé</th><th class="n">Dispo. engag.</th>
            <th class="n">Reste</th><th class="n">Taux conso.</th><th class="n">Nbr prévu</th>
            <th class="n">Nbr réalisé</th><th>Contrôle</th></tr>''';
      final general = Totaux();
      for (final code in codesStructures) {
        final lignes = sits.where((s) => s.ligne.codeStructure == code).toList()
          ..sort((a, b) => a.codeLigne.compareTo(b.codeLigne));
        if (lignes.isEmpty) continue;
        corps.write('<h3>${h.esc(code)} — ${h.esc(depot.nomStructure(code))}</h3><table>$tete');
        for (final s in lignes) {
          corps.write(recette ? _ligneRecette(s) : _ligneDepense(s));
          general.ajouter(s);
        }
        corps.write(_ligneTotal('Total ${h.esc(code)}', _calc.totaux(lignes), recette));
        corps.write('</table>');
      }
      if (codesStructures.length > 1) {
        corps.write('<h3>Total général ${recette ? 'des recettes' : 'des dépenses'}</h3>'
            '<table>$tete${_ligneTotal('TOTAL', general, recette)}</table>');
      }
    }
    corps
      ..write(h.signatures([_sigBudget, _sigDirection]))
      ..write(h.pied('Budget actuel = notifié + réaménagements et transferts validés. '
          'Engagé = fiches visées. Consommé = opérations comptabilisées. '
          'Les recettes ne sont jamais additionnées aux dépenses. $_editePar'));
    return h.page(titreOnglet: 'Situation budgétaire', corps: corps.toString(), paysage: true);
  }

  String _nomBudget(String idExercice, String codeBudget) {
    for (final p in depot.nomenclatureDe(idExercice)) {
      if (p.codeBudget == codeBudget && Niveau.profondeur(p.niveau) == 0) return p.intitule;
    }
    return codeBudget;
  }

  String _nbr(SituationLigne s, double v) =>
      s.suiviQuantite ? '${h.montant(v)} ${h.esc(s.unite)}' : '';

  String _ligneDepense(SituationLigne s) => '<tr><td>${h.esc(s.codeLigne)}</td><td>${h.esc(s.intitule)}</td>'
      '<td class="n">${h.montant(s.notifie)}</td><td class="n">${h.montant(s.reamenag)}</td>'
      '<td class="n">${h.montant(s.transfert)}</td><td class="n">${h.montant(s.actuel)}</td>'
      '<td class="n">${h.montant(s.engage)}</td><td class="n">${h.montant(s.consomme)}</td>'
      '<td class="n">${h.montant(s.dispoEngagement)}</td><td class="n">${h.montant(s.reste)}</td>'
      '<td class="n">${h.esc(fmtPct(s.tauxConso))}</td>'
      '<td class="n">${_nbr(s, s.qtePrevue)}</td><td class="n">${_nbr(s, s.qteRealisee)}</td>'
      '<td class="${h.classeAlerte(s.alerte)}">${h.esc(s.alerte)}</td></tr>';

  String _ligneRecette(SituationLigne s) => '<tr><td>${h.esc(s.codeLigne)}</td><td>${h.esc(s.intitule)}</td>'
      '<td class="n">${h.montant(s.actuel)}</td><td class="n">${h.montant(s.consomme)}</td>'
      '<td class="n">${h.montant(s.reste)}</td><td class="n">${h.esc(fmtPct(s.tauxConso))}</td>'
      '<td class="n">${_nbr(s, s.qtePrevue)}</td><td class="n">${_nbr(s, s.qteRealisee)}</td>'
      '<td class="${h.classeAlerte(s.alerte)}">${h.esc(s.alerte)}</td></tr>';

  String _ligneTotal(String libelle, Totaux t, bool recette) => recette
      ? '<tr class="total"><td colspan="2">$libelle</td><td class="n">${h.montant(t.actuel)}</td>'
          '<td class="n">${h.montant(t.consomme)}</td><td class="n">${h.montant(t.reste)}</td>'
          '<td class="n">${h.esc(fmtPct(t.tauxConso))}</td><td colspan="3"></td></tr>'
      : '<tr class="total"><td colspan="2">$libelle</td>'
          '<td class="n">${h.montant(t.notifie)}</td><td class="n">${h.montant(t.reamenag)}</td>'
          '<td class="n">${h.montant(t.transfert)}</td><td class="n">${h.montant(t.actuel)}</td>'
          '<td class="n">${h.montant(t.engage)}</td><td class="n">${h.montant(t.consomme)}</td>'
          '<td class="n">${h.montant(t.dispoEngagement)}</td><td class="n">${h.montant(t.reste)}</td>'
          '<td class="n">${h.esc(fmtPct(t.tauxConso))}</td><td colspan="3"></td></tr>';

  /// Consommation mois par mois d'une structure (lignes × 12 mois).
  String situationMensuelle(String idExercice, String codeStructure) {
    final sits = _calc.situations(idExercice).values.where((s) => s.ligne.codeStructure == codeStructure).toList()
      ..sort((a, b) => a.codeLigne.compareTo(b.codeLigne));
    final corps = StringBuffer()
      ..write(_entete('Situation mensuelle'))
      ..write(h.titre('Situation mensuelle (consommation / recouvrement)',
          '${_exerciceTexte(idExercice)} — $codeStructure ${depot.nomStructure(codeStructure)}'))
      ..write('<table><tr><th>Ligne budgétaire</th>');
    for (final m in kMoisCourts) {
      corps.write('<th class="n">${h.esc(m)}</th>');
    }
    corps.write('<th class="n">Total</th><th class="n">Budget actuel</th></tr>');
    final somme = List<double>.filled(12, 0);
    var totalG = 0.0, actuelG = 0.0;
    for (final s in sits) {
      final mois = _calc.consoParMois(idExercice, structures: {codeStructure}, idLigneBud: s.ligne.id);
      final tot = mois.fold<double>(0, (a, b) => a + b);
      corps.write('<tr><td>${h.esc(s.intitule)}</td>');
      for (var i = 0; i < 12; i++) {
        somme[i] += mois[i];
        corps.write('<td class="n">${mois[i] == 0 ? '' : h.montant(mois[i])}</td>');
      }
      corps.write('<td class="n"><b>${h.montant(tot)}</b></td><td class="n">${h.montant(s.actuel)}</td></tr>');
      totalG += tot;
      actuelG += s.actuel;
    }
    corps.write('<tr class="total"><td>TOTAL</td>');
    for (var i = 0; i < 12; i++) {
      corps.write('<td class="n">${h.montant(somme[i])}</td>');
    }
    corps
      ..write('<td class="n">${h.montant(totalG)}</td><td class="n">${h.montant(actuelG)}</td></tr></table>')
      ..write(h.signatures([_sigBudget, _sigDirection]))
      ..write(h.pied(_editePar));
    return h.page(titreOnglet: 'Situation mensuelle', corps: corps.toString(), paysage: true);
  }

  /// Liste de tous les réaménagements et transferts de l'exercice.
  String situationMouvements(String idExercice, List<String> codesStructures) {
    final liste = depot.mouvements.where((m) {
      final src = depot.ligneBudget(m.ligneSource);
      return src?.idExercice == idExercice &&
          (codesStructures.contains(m.structSource) || codesStructures.contains(m.structCible));
    }).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    final corps = StringBuffer()
      ..write(_entete('Situation des mouvements'))
      ..write(h.titre('Situation des réaménagements et transferts', _exerciceTexte(idExercice)))
      ..write('<table><tr><th>N°</th><th>Type</th><th>Date</th><th>Source</th><th>Cible</th>'
          '<th class="n">Montant</th><th>Motif</th><th>Statut</th></tr>');
    var valide = 0.0, attente = 0.0;
    for (final m in liste) {
      if (m.valide) valide += m.montant;
      if (m.enAttente) attente += m.montant;
      corps.write('<tr><td>${h.esc(m.id)}</td><td>${h.esc(m.type)}</td><td>${h.esc(fmtDate(m.dateDemande))}</td>'
          '<td>${h.esc(m.structSource)}<br>${h.esc(m.ligneSource)}</td>'
          '<td>${h.esc(m.structCible)}<br>${h.esc(m.ligneCible)}</td>'
          '<td class="n">${h.montant(m.montant)}</td><td>${h.esc(m.motif)}</td><td>${h.esc(m.statut)}</td></tr>');
    }
    corps
      ..write('<tr class="total"><td colspan="5">Validés : ${h.montant(valide)} — En attente : ${h.montant(attente)}</td>'
          '<td colspan="3"></td></tr></table>')
      ..write(h.signatures([_sigBudget, _sigDirection]))
      ..write(h.pied(_editePar));
    return h.page(titreOnglet: 'Situation des mouvements', corps: corps.toString(), paysage: true);
  }

  /// Liste des fiches d'engagement avec leur consommation.
  String situationEngagements(String idExercice, List<String> codesStructures) {
    final liste = depot.engagements
        .where((e) => e.idExercice == idExercice && codesStructures.contains(e.codeStructure))
        .toList()
      ..sort((a, b) => a.numero.compareTo(b.numero));
    final corps = StringBuffer()
      ..write(_entete('Situation des engagements'))
      ..write(h.titre('Situation des engagements', _exerciceTexte(idExercice)))
      ..write('<table><tr><th>N° fiche</th><th>Date</th><th>Structure</th><th>Objet</th>'
          '<th class="n">Engagé</th><th class="n">Consommé</th><th class="n">Reste</th><th>Visa</th></tr>');
    var totE = 0.0, totC = 0.0;
    for (final e in liste) {
      final conso = depot.operations
          .where((o) => o.numFiche == e.numero && o.comptabilisee)
          .fold<double>(0, (a, o) => a + o.montant);
      if (e.vise) {
        totE += e.montant;
        totC += conso;
      }
      corps.write('<tr><td>${h.esc(e.numero)}</td><td>${h.esc(fmtDate(e.date))}</td><td>${h.esc(e.codeStructure)}</td>'
          '<td>${h.esc(e.objet)}</td><td class="n">${h.montant(e.montant)}</td>'
          '<td class="n">${h.montant(conso)}</td><td class="n">${h.montant(e.montant - conso)}</td>'
          '<td>${h.esc(e.statutVisa)}</td></tr>');
    }
    corps
      ..write('<tr class="total"><td colspan="4">Total des fiches visées</td><td class="n">${h.montant(totE)}</td>'
          '<td class="n">${h.montant(totC)}</td><td class="n">${h.montant(totE - totC)}</td><td></td></tr></table>')
      ..write(h.signatures([_sigBudget, _sigDirection]))
      ..write(h.pied(_editePar));
    return h.page(titreOnglet: 'Situation des engagements', corps: corps.toString(), paysage: true);
  }
}
