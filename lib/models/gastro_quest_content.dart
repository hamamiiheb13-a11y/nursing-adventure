import 'gastro_question.dart';

/// Modèle pour les séquences d'informations pédagogiques intégrées au parcours GASTRO QUEST.
class GastroInfoSegment {
  final String text;
  final bool highlight;

  const GastroInfoSegment(this.text, {this.highlight = false});
}

class GastroInfoCard {
  final String id; // ex: 'info_q4', 'info_q28_q25_q26'
  final List<int> sourceQuestionNumbers; // Numéros originaux du questionnaire PDF
  final int stageId; // Stage 1 à 7
  final String badgeLabel; // ex: 'Q28 • Q25 • Q26'
  final String categoryLabel;
  final String title;
  final String leadSummary;
  final List<List<GastroInfoSegment>> structuredPoints;
  final String keyTakeaway;
  final String diagramType;

  const GastroInfoCard({
    required this.id,
    required this.sourceQuestionNumbers,
    required this.stageId,
    required this.badgeLabel,
    required this.categoryLabel,
    required this.title,
    required this.leadSummary,
    required this.structuredPoints,
    required this.keyTakeaway,
    required this.diagramType,
  });
}

/// Les 8 QCM officiels retenus pour GASTRO QUEST (Q2, Q3, Q5, Q7, Q12, Q16, Q27, Q30).
/// Reproduction exacte mot pour mot des énoncés et de toutes les propositions du questionnaire PDF source.
/// Les questions Q1, Q6, Q8, Q20, Q22 et Q33 ont été supprimées.
/// Note d'organisation : Q16 apparaît à la fois dans les QCM et dans le groupe d'informations Q14/Q15/Q16 ;
/// afin d'éviter toute duplication automatique, Q16 est conservée sous sa forme réelle de QCM unique.
final List<GastroQuestion> gastroQuestQuestions = [
  // Stage 1 : Prévention & dépistage colique — Q27
  const GastroQuestion(
    id: 27,
    worldId: 1,
    questionText:
        'Laquelle parmi les propositions suivantes est fausse concernant le dépistage du cancer du colon ? Un dépistage devrait être proposé à tous les patients atteints de rectocolite hémorragique :',
    options: [
      'A) Qui n\'affecte que le rectum',
      'B) Qui évolue depuis 8 - 10 ans',
      'C) Qui a débuté avant l\'âge de 50 ans',
      'D) Je ne sais pas',
    ],
    correctOptionIndex: 0,
    explanation:
        'La proposition A est fausse : une rectocolite hémorragique strictement limitée au rectum (rectite isolée) n\'augmente pas significativement le risque de cancer colorectal et ne justifie pas le protocole spécifique de dépistage endoscopique systématique.',
    anatomicalTheme: 'Dépistage & Surveillance Colique',
    ficheTitle: 'RECTITE ISOLÉE VS COLITE ÉTENDUE',
    fichePoints: [
      'Une atteinte limitée uniquement au rectum n\'impose pas de dépistage systématique rapproché.',
      'Une colite évoluant depuis 8 à 10 ans (surtout étendue ou débutée jeune) requiert une surveillance.',
      'En cas de cholangite sclérosante primitive associée, le dépistage est annuel dès le diagnostic.',
    ],
    whyOthersWrong:
        'Une colite évoluant depuis 8 à 10 ans (B) ou ayant débuté précocement avant 50 ans (C) constitue au contraire une situation à risque justifiant un dépistage endoscopique.',
    diagramType: 'biomarker_labs',
  ),

  // Stage 2 : Atteintes extra-digestives — Q12
  const GastroQuestion(
    id: 12,
    worldId: 2,
    questionText:
        'Un patient atteint de MICI a plus de risque d’avoir, par rapport à la population générale :',
    options: [
      'A) Des douleurs articulaires',
      'B) Des maladies du cœur',
      'C) Des maladies des poumons',
      'D) Des maladies des reins',
      'E) Je ne sais pas',
    ],
    correctOptionIndex: 0,
    explanation:
        'Les douleurs articulaires (arthralgies, arthrites périphériques, spondylarthrite ou sacro-iliite) représentent les manifestations extra-digestives les plus fréquentes des MICI, concernant environ 20 à 30 % des patients.',
    anatomicalTheme: 'Atteintes Extra-Digestives',
    ficheTitle: 'MANIFESTATIONS ARTICULAIRES DES MICI',
    fichePoints: [
      '20 à 30 % des patients présentent des douleurs ou inflammations articulaires.',
      'Les arthrites périphériques accompagnent souvent les poussées digestives.',
      'Les atteintes axiales (rachis, bassin) peuvent évoluer indépendamment de la muqueuse.',
    ],
    whyOthersWrong:
        'Les cardiopathies (B), pneumopathies (C) et néphropathies (D) ne constituent pas les manifestations extra-digestives caractéristiques les plus fréquentes des MICI.',
    diagramType: 'systemic_mici',
  ),

  // Stage 3 : Biothérapies Anti-TNF — Q2
  const GastroQuestion(
    id: 2,
    worldId: 3,
    questionText: 'Les biothérapies anti-TNF :',
    options: [
      'A) Favorisent la survenue d’un cancer du colon',
      'B) Ne favorisent pas la survenue des cancers « solides » (exemples : cancer du sein, de la prostate, du poumon...)',
      'C) Augmentent la survenue des cancers du sang ou des ganglions',
      'D) Sont systématiquement contre-indiqués chez les patients ayant déjà eu un cancer',
      'E) Je ne sais pas',
    ],
    correctOptionIndex: 1,
    explanation:
        'Les grands registres de pharmacovigilance montrent que les biothérapies anti-TNF en monothérapie ne favorisent pas l\'apparition de tumeurs solides (sein, prostate, poumon). En éteignant l\'inflammation chronique, elles protègent même indirectement contre le cancer colorectal lié à la colite.',
    anatomicalTheme: 'Biothérapies Anti-TNF',
    ficheTitle: 'SÉCURITÉ ONCOLOGIQUE DES ANTI-TNF',
    fichePoints: [
      'Pas de sur-risque démontré de cancers solides (sein, prostate, poumon) en monothérapie.',
      'Contrôler l\'inflammation colique diminue le risque néoplasique colorectal.',
      'Un antécédent de cancer guéri nécessite une concertation onco-gastrologique, sans contre-indication absolue systématique.',
    ],
    whyOthersWrong:
        'Les anti-TNF n\'induisent pas de cancer du côlon (A), n\'élèvent pas significativement les hémopathies en monothérapie (C) et se discutent au cas par cas après antécédent cancéreux (D).',
    diagramType: 'biotherapy_tnf',
  ),

  // Stage 3 : Biothérapies Anti-TNF & Immunomodulation — Q3
  const GastroQuestion(
    id: 3,
    worldId: 3,
    questionText: 'Concernant les biothérapies anti-TNF :',
    options: [
      'A) L’efficacité du traitement ne diminue jamais avec le temps',
      'B) Si l’efficacité du traitement n’est pas visible au bout d’un mois, cela veut dire que le traitement ne fonctionne pas',
      'C) L’efficacité du traitement peut être modulée par la prise simultanée d’immunosuppresseurs',
      'D) Si l’efficacité du traitement diminue il faut nécessairement changer de traitement',
      'E) Je ne sais pas',
    ],
    correctOptionIndex: 2,
    explanation:
        'L\'association simultanée d\'un immunosuppresseur (azathioprine ou méthotrexate) à un anti-TNF réduit la formation d\'anticorps dirigés contre la biothérapie, stabilise les taux sériques du médicament et améliore ou restaure son efficacité clinique.',
    anatomicalTheme: 'Biothérapies Anti-TNF',
    ficheTitle: 'COMBOTHÉRAPIE & PHARMACOCINÉTIQUE',
    fichePoints: [
      'L\'immunosuppresseur limite l\'immunisation contre l\'anticorps anti-TNF.',
      'L\'induction thérapeutique peut nécessiter plusieurs semaines avant d\'obtenir la réponse maximale.',
      'En cas d\'échappement, on peut parfois optimiser la dose ou l\'intervalle avant de changer de molécule.',
    ],
    whyOthersWrong:
        'Une perte d\'efficacité secondaire est possible (A), la réponse complète dépasse parfois un mois (B) et une optimisation posologique ou l\'ajout d\'un immunosuppresseur évite souvent un changement immédiat (D).',
    diagramType: 'biotherapy_tnf',
  ),

  // Stage 4 : Femmes sous immunosuppresseurs — Q5
  const GastroQuestion(
    id: 5,
    worldId: 4,
    questionText: 'Les femmes atteintes de MICI traitées par immunosuppresseurs :',
    options: [
      'A) N\'ont pas plus de risque de développer un cancer que la population générale',
      'B) Doivent avoir un suivi gynécologique régulier',
      'C) Ont un risque de développer un cancer du col de l\'utérus identique à la population générale',
      'D) Ont une fertilité réduite par rapport à la population générale du fait du traitement',
      'E) Je ne sais pas',
    ],
    correctOptionIndex: 1,
    explanation:
        'Les immunosuppresseurs diminuent la clairance immunitaire du papillomavirus humain (HPV), augmentant le risque de dysplasie et de cancer du col de l\'utérus. Un suivi gynécologique régulier (frottis / test HPV et vaccination recommandée) est indispensable.',
    anatomicalTheme: 'Immunosuppresseurs & Suivi',
    ficheTitle: 'SUIVI GYNÉCOLOGIQUE SOUS IMMUNOSUPPRESSEURS',
    fichePoints: [
      'Frottis cervico-utérin / dépistage HPV régulier recommandé chez toute patiente sous immunosuppresseur.',
      'Les thiopurines et anti-TNF n\'altèrent pas directement la fertilité féminine en période de rémission.',
      'Coordination essentielle entre gastro-entérologue et gynécologue.',
    ],
    whyOthersWrong:
        'Le traitement majore légèrement certains risques cutanés et cervicaux liés au HPV (A et C sont fausses) et ne réduit pas directement la fertilité (D).',
    diagramType: 'pregnancy_care',
  ),

  // Stage 4 : Arrêt du traitement sans symptômes — Q7
  const GastroQuestion(
    id: 7,
    worldId: 4,
    questionText:
        'Chez un patient avec une MICI traitée par immunosuppresseurs ou anti-TNF, et qui n\'a plus de symptômes (douleur, diarrhée, fatigue...) :',
    options: [
      'A) Il faut rapidement arrêter le traitement pour éviter les effets secondaires',
      'B) Le dosage des marqueurs inflammatoires (CRP, calprotectine, VS...) n’interviennent pas dans la décision d’arrêter le traitement',
      'C) Une surveillance médicale régulière n’est plus nécessaire',
      'D) La réalisation d’une endoscopie (coloscopie...) ou d’un examen d’imagerie (entéro-IRM) est importante pour décider de l’arrêt du traitement',
      'E) Je ne sais pas',
    ],
    correctOptionIndex: 3,
    explanation:
        'Même lorsque les symptômes disparaissent, des lésions inflammatoires profondes peuvent persister sur la muqueuse. Avant toute désescalade thérapeutique, le médecin s\'appuie sur les marqueurs biologiques (CRP, calprotectine fécale) ET sur la preuve d\'une cicatrisation muqueuse par endoscopie ou entéro-IRM.',
    anatomicalTheme: 'Décision Thérapeutique en Rémission',
    ficheTitle: 'CICATRISATION MUQUEUSE AVANT DÉSESCALADE',
    fichePoints: [
      'Ne jamais interrompre un traitement de fond dès la disparition des symptômes.',
      'La décision repose sur un faisceau d\'arguments : clinique, marqueurs biologiques et bilan morphologique.',
      'Coloscopie ou entéro-IRM permettent d\'objectiver la cicatrisation muqueuse profonde.',
    ],
    whyOthersWrong:
        'Arrêter rapidement sans bilan expose à une rechute sévère (A), les biomarqueurs inflammatoires sont déterminants (B) et la surveillance médicale reste indispensable au long cours (C).',
    diagramType: 'colonoscopy_watch',
  ),

  // Stage 6 : Produits laitiers & MICI — Q16
  const GastroQuestion(
    id: 16,
    worldId: 6,
    questionText: 'Les patients atteints de MICI ne devraient jamais manger de produits laitiers :',
    options: [
      'A) Vrai',
      'B) Faux',
      'C) Je ne sais pas',
    ],
    correctOptionIndex: 1,
    explanation:
        'Faux. L\'exclusion systématique et définitive des produits laitiers n\'est pas justifiée chez la majorité des patients atteints de MICI. Ils apportent du calcium, de la vitamine D et des protéines essentiels pour prévenir l\'ostéopénie, sauf intolérance au lactose objectivée lors d\'une poussée.',
    anatomicalTheme: 'Alimentation & Calcium',
    ficheTitle: 'PRODUITS LAITIERS & CAPITAL OSSEUX',
    fichePoints: [
      'Aucune interdiction permanente des produits laitiers en l\'absence d\'intolérance au lactose.',
      'Indispensables pour couvrir les besoins en calcium et protéines (prévention de l\'ostéoporose).',
      'En cas de poussée avec ballonnements, préférer temporairement les fromages à pâte pressée cuite ou laits pauvres en lactose.',
    ],
    whyOthersWrong:
        'Interdire systématiquement tous les produits laitiers (« Vrai ») favorise inutilement les carences calciques et la déminéralisation osseuse.',
    diagramType: 'nutrition_balance',
  ),

  // Stage 7 : Enfant atteint de MICI — Q30
  const GastroQuestion(
    id: 30,
    worldId: 7,
    questionText: 'Si un enfant est atteint de MICI, il ou elle ne pourra pas :',
    options: [
      'A) Vivre au delà de 45 ans',
      'B) Être aussi grand que ses amis',
      'C) Suivre des études supérieures',
      'D) Toutes les réponses sont fausses',
      'E) Je ne sais pas',
    ],
    correctOptionIndex: 3,
    explanation:
        'Toutes les réponses A, B et C sont fausses. Avec une prise en charge précoce, un soutien nutritionnel adapté et les traitements actuels, l\'enfant atteint de MICI a une espérance de vie normale, rattrape son potentiel staturo-pondéral et peut suivre librement ses études supérieures et projets de vie.',
    anatomicalTheme: 'Pronostic Pédiatrique & Qualité de Vie',
    ficheTitle: 'AVENIR & CROISSANCE DE L\'ENFANT MICI',
    fichePoints: [
      'Espérance de vie normale comparable à la population générale.',
      'Croissance staturale préservée lorsque l\'inflammation et la dénutrition sont contrôlées.',
      'Scolarité, sport et études supérieures tout à fait accessibles avec accompagnement soignant.',
    ],
    whyOthersWrong:
        'Les affirmations A, B et C reposent sur des idées reçues obsolètes : une MICI bien suivie permet de vivre longtemps, de grandir normalement et de réussir ses études.',
    diagramType: 'systemic_mici',
  ),
];

/// Les 9 séquences d'informations pédagogiques intégrées au milieu des missions.
/// Regroupements exacts issus du questionnaire PDF :
/// Q4 ; Q9 ; Q10 ; Q11 & Q18 ; Q13 ; Q14 & Q15 (Q16 traité uniquement en QCM) ;
/// Q28, Q25 & Q26 ; Q24, Q34 & Q36 ; Q39, Q38 & Q37.
final List<GastroInfoCard> gastroQuestInfoCards = [
  // Stage 1 — Q28, Q25 et Q26
  const GastroInfoCard(
    id: 'info_q28_q25_q26',
    sourceQuestionNumbers: [28, 25, 26],
    stageId: 1,
    badgeLabel: 'Q28 • Q25 • Q26',
    categoryLabel: 'ANATOMIE & PHYSIOLOGIE DIGESTIVE',
    title: 'Villosités, Grêle (6 m) & Rôle du Côlon',
    leadSummary:
        'Comprendre la structure du tube digestif permet de relier chaque localisation inflammatoire à ses conséquences cliniques.',
    structuredPoints: [
      [
        GastroInfoSegment('L\'intestin grêle mesure environ '),
        GastroInfoSegment('6 mètres', highlight: true),
        GastroInfoSegment(' de long : il assure l\'essentiel de la digestion et de l\'absorption des nutriments.'),
      ],
      [
        GastroInfoSegment('Sa muqueuse est tapissée de millions de petits replis appelés '),
        GastroInfoSegment('villosités', highlight: true),
        GastroInfoSegment(', multipliant la surface d\'absorption nutritive.'),
      ],
      [
        GastroInfoSegment('Le côlon (gros intestin) a pour fonction principale d\'absorber '),
        GastroInfoSegment('l\'eau', highlight: true),
        GastroInfoSegment(' et les électrolytes pour former les selles.'),
      ],
    ],
    keyTakeaway:
        'Retenir : Grêle (~6 m) + Villosités = absorption des nutriments • Côlon = absorption de l\'eau.',
    diagramType: 'gut_anatomy_flow',
  ),

  // Stage 2 — Q10
  const GastroInfoCard(
    id: 'info_q10',
    sourceQuestionNumbers: [10],
    stageId: 2,
    badgeLabel: 'Q10',
    categoryLabel: 'ENDOSCOPIE DE SURVEILLANCE',
    title: 'Coloscopie de Dépistage en Rémission',
    leadSummary:
        'Chez un patient atteint d\'une MICI colique, l\'absence de symptôme ne dispense pas de la surveillance endoscopique.',
    structuredPoints: [
      [
        GastroInfoSegment('Même sans diarrhée, douleur ni fatigue, une coloscopie programmée '),
        GastroInfoSegment('dépiste les lésions précancéreuses', highlight: true),
        GastroInfoSegment(' (dysplasies) dans le côlon.'),
      ],
      [
        GastroInfoSegment('Elle n\'est pas réservée uniquement aux rechutes ni seulement après 50 ans : la fréquence dépend de '),
        GastroInfoSegment('l\'ancienneté et de l\'étendue', highlight: true),
        GastroInfoSegment(' de la colite.'),
      ],
    ],
    keyTakeaway:
        'Rôle infirmier : rassurer le patient asymptomatique sur l\'intérêt préventif de la coloscopie de surveillance.',
    diagramType: 'colonoscopy_watch',
  ),

  // Stage 2 — Q11 et Q18
  const GastroInfoCard(
    id: 'info_q11_q18',
    sourceQuestionNumbers: [11, 18],
    stageId: 2,
    badgeLabel: 'Q11 • Q18',
    categoryLabel: 'RÉMISSION CLINIQUE VS GUÉRISON',
    title: 'Rémission Clinique ≠ Guérison Définitive',
    leadSummary:
        'Ne jamais confondre l\'accalmie durable des symptômes avec une disparition définitive de la maladie chronique.',
    structuredPoints: [
      [
        GastroInfoSegment('La rémission clinique signifie qu\'il n\'y a '),
        GastroInfoSegment('plus de symptômes', highlight: true),
        GastroInfoSegment(' (ni diarrhées, ni sang dans les selles, ni douleurs abdominales).'),
      ],
      [
        GastroInfoSegment('Même après '),
        GastroInfoSegment('3 ans sans symptôme', highlight: true),
        GastroInfoSegment(', un patient atteint de MICI n\'est pas guéri : c\'est une pathologie inflammatoire chronique évoluant par phases.'),
      ],
      [
        GastroInfoSegment('Une surveillance régulière et le respect du traitement restent essentiels même en période calme.'),
      ],
    ],
    keyTakeaway:
        'Rémission clinique = absence de symptômes sous contrôle thérapeutique, et non guérison ni arrêt du suivi.',
    diagramType: 'remission_vs_cure',
  ),

  // Stage 4 — Q4
  const GastroInfoCard(
    id: 'info_q4',
    sourceQuestionNumbers: [4],
    stageId: 4,
    badgeLabel: 'Q4',
    categoryLabel: 'IMMUNOSUPPRESSEURS • SÉCURITÉ',
    title: 'Immunosuppresseurs & Suivi Dermatologique',
    leadSummary:
        'Les patients traités par immunosuppresseurs conservent une vie sociale normale tout en respectant une vigilance cutanée et biologique.',
    structuredPoints: [
      [
        GastroInfoSegment('Sous immunosuppresseurs, les patients doivent consulter régulièrement un '),
        GastroInfoSegment('dermatologue', highlight: true),
        GastroInfoSegment(' pour surveiller les grains de beauté et lésions cutanées.'),
      ],
      [
        GastroInfoSegment('Ils doivent adopter une photoprotection ('),
        GastroInfoSegment('écran total', highlight: true),
        GastroInfoSegment(' et vêtements adaptés) sans s\'interdire toute sortie ni éviter les lieux publics.'),
      ],
      [
        GastroInfoSegment('Les '),
        GastroInfoSegment('prises de sang de surveillance', highlight: true),
        GastroInfoSegment(' (NFS, bilan hépatique) doivent être poursuivies au-delà d\'un an tant que dure le traitement.'),
      ],
    ],
    keyTakeaway:
        'Suivi dermatologique régulier + protection solaire + bilans sanguins continus = vie quotidienne préservée.',
    diagramType: 'skin_protection',
  ),

  // Stage 5 — Q9
  const GastroInfoCard(
    id: 'info_q9',
    sourceQuestionNumbers: [9],
    stageId: 5,
    badgeLabel: 'Q9',
    categoryLabel: 'MARQUEURS BIOLOGIQUES • CRP',
    title: 'CRP Élevée Persistante : Rester Vigilant',
    leadSummary:
        'La Protéine C-réactive (CRP) est un repère sanguin utile d\'inflammation systémique à interpréter avec rigueur clinique.',
    structuredPoints: [
      [
        GastroInfoSegment('Une élévation de CRP sur plusieurs prises de sang consécutives, même '),
        GastroInfoSegment('sans symptôme apparent', highlight: true),
        GastroInfoSegment(', doit faire réaliser d\'autres examens complémentaires.'),
      ],
      [
        GastroInfoSegment('Une CRP augmentée ne signe pas toujours une poussée de MICI (ex. infection banale), et la '),
        GastroInfoSegment('calprotectine fécale', highlight: true),
        GastroInfoSegment(' reflète plus spécifiquement l\'inflammation intestinale.'),
      ],
    ],
    keyTakeaway:
        'CRP élevée répétée sans symptôme = signal d\'alerte nécessitant un bilan complémentaire avant une poussée.',
    diagramType: 'crp_biomarker',
  ),

  // Stage 5 — Q13
  const GastroInfoCard(
    id: 'info_q13',
    sourceQuestionNumbers: [13],
    stageId: 5,
    badgeLabel: 'Q13',
    categoryLabel: 'ATTEINTES EXTRA-DIGESTIVES • ASTHÉNIE',
    title: 'Fatigue & Recherche de Carence en Fer',
    leadSummary:
        'La fatigue fréquente au cours des MICI possède des causes organiques traitables à explorer systématiquement.',
    structuredPoints: [
      [
        GastroInfoSegment('Devant une fatigue chez un patient atteint de MICI, il faut toujours rechercher une '),
        GastroInfoSegment('carence en fer', highlight: true),
        GastroInfoSegment(' (anémie ferriprive liée aux micro-saignements ou à la malabsorption).'),
      ],
      [
        GastroInfoSegment('Elle est directement liée à '),
        GastroInfoSegment('l\'activité inflammatoire', highlight: true),
        GastroInfoSegment(' et aux déficits nutritionnels, et n\'est ni purement psychologique ni obligatoirement causée par les traitements.'),
      ],
    ],
    keyTakeaway:
        'Réflexe infirmier : fatigue dans une MICI -> évaluer la ferritine, l\'hémoglobine et l\'inflammation.',
    diagramType: 'iron_fatigue',
  ),

  // Stage 5 — Q14 et Q15 (Q16 est gardée uniquement comme QCM en Stage 6 pour éviter le doublon)
  const GastroInfoCard(
    id: 'info_q14_q15',
    sourceQuestionNumbers: [14, 15],
    stageId: 5,
    badgeLabel: 'Q14 • Q15',
    categoryLabel: 'ALIMENTATION & RÉGIME SANS RÉSIDU',
    title: 'Alimentation Variée & Régime Sans Résidu Ponctuel',
    leadSummary:
        'L\'objectif nutritionnel au long cours est d\'éviter les exclusions injustifiées qui favorisent la dénutrition.',
    structuredPoints: [
      [
        GastroInfoSegment('Hors poussée sévère ou préparation endoscopique, les patients atteints de MICI doivent garder une '),
        GastroInfoSegment('alimentation la plus variée possible', highlight: true),
        GastroInfoSegment('.'),
      ],
      [
        GastroInfoSegment('Le '),
        GastroInfoSegment('régime sans résidu', highlight: true),
        GastroInfoSegment(' (pauvre en fibres irritantes) est utile de manière temporaire avant une coloscopie ou pour soulager les symptômes d\'une poussée, mais ne doit pas être suivi de manière constante.'),
      ],
      [
        GastroInfoSegment('On n\'exclut ni le gluten, ni les féculents, ni les viandes rouges sans indication médicale précise.'),
      ],
    ],
    keyTakeaway:
        'Hors poussée ou coloscopie : alimentation variée et équilibrée • Régime sans résidu = mesure transitoire uniquement.',
    diagramType: 'nutrition_balance',
  ),

  // Stage 6 — Q24, Q34 et Q36
  const GastroInfoCard(
    id: 'info_q24_q34_q36',
    sourceQuestionNumbers: [24, 34, 36],
    stageId: 6,
    badgeLabel: 'Q24 • Q34 • Q36',
    categoryLabel: 'FERTILITÉ, PROJET BÉBÉ & ACCOUCHEMENT',
    title: 'Contrôle de la MICI & Mode d\'Accouchement',
    leadSummary:
        'Une patiente atteinte de MICI peut mener sereinement un projet de maternité lorsque la maladie est stabilisée avant la conception.',
    structuredPoints: [
      [
        GastroInfoSegment('Dans la maladie de Crohn, la conception peut être '),
        GastroInfoSegment('plus difficile en phase active', highlight: true),
        GastroInfoSegment(' (poussée, antécédent chirurgical pelvien), mais redevient normale en rémission.'),
      ],
      [
        GastroInfoSegment('Avant d\'essayer d\'avoir un bébé, l\'élément prioritaire est que '),
        GastroInfoSegment('la MICI soit contrôlée', highlight: true),
        GastroInfoSegment(' en concertation avec le médecin (sans arrêter brutalement les traitements compatibles).'),
      ],
      [
        GastroInfoSegment('La majorité des femmes atteintes de MICI peuvent accoucher '),
        GastroInfoSegment('par voie basse', highlight: true),
        GastroInfoSegment(' (césarienne discutée si lésions périnéales actives : fistule/abcès anal).'),
      ],
    ],
    keyTakeaway:
        'Rémission préalable à la grossesse + coordination médico-obstétricale = grossesse sécurisée et voie basse souvent possible.',
    diagramType: 'maternity_pathway',
  ),

  // Stage 7 — Q39, Q38 et Q37
  const GastroInfoCard(
    id: 'info_q39_q38_q37',
    sourceQuestionNumbers: [39, 38, 37],
    stageId: 7,
    badgeLabel: 'Q39 • Q38 • Q37',
    categoryLabel: 'SUITES DE GROSSESSE, NOUVEAU-NÉ & ALLAITEMENT',
    title: 'Poussée, Santé du Nouveau-Né & Allaitement',
    leadSummary:
        'Les connaissances actualisées rassurent les patientes sur les risques fœtaux et encouragent le dialogue autour de l\'allaitement.',
    structuredPoints: [
      [
        GastroInfoSegment('Une femme en poussée pendant la grossesse '),
        GastroInfoSegment('accouche souvent un peu plus tôt', highlight: true),
        GastroInfoSegment(' (risque accru de prématurité si l\'inflammation reste active).'),
      ],
      [
        GastroInfoSegment('Le taux de '),
        GastroInfoSegment('malformations des nouveau-nés', highlight: true),
        GastroInfoSegment(' n\'est pas supérieur à celui de la population générale (sous traitements usuels hors méthotrexate).'),
      ],
      [
        GastroInfoSegment('Les mamans peuvent retrouver de '),
        GastroInfoSegment('petites quantités de médicaments', highlight: true),
        GastroInfoSegment(' dans le lait maternel : l\'allaitement est généralement compatible et doit être discuté avec la sage-femme ou le médecin.'),
      ],
    ],
    keyTakeaway:
        'Maîtriser les poussées prévient la prématurité • Pas de sur-risque global de malformations • Allaitement compatible sous suivi soignant.',
    diagramType: 'newborn_breastfeeding',
  ),
];

/// Utilitaires d'accès strict aux contenus GASTRO QUEST.
List<GastroQuestion> getGastroQuestQuestionsForStage(int stageId) {
  return gastroQuestQuestions.where((q) => q.worldId == stageId).toList();
}

List<GastroInfoCard> getGastroQuestInfosForStage(int stageId) {
  return gastroQuestInfoCards.where((c) => c.stageId == stageId).toList();
}

GastroQuestion? findGastroQuestQuestionById(int id) {
  for (final q in gastroQuestQuestions) {
    if (q.id == id) return q;
  }
  return null;
}

/// Anciennes questions Q1, Q6, Q8, Q20, Q22, Q33 explicitement supprimées.
const Set<int> deletedPdfQuestionNumbers = {1, 6, 8, 20, 22, 33};
