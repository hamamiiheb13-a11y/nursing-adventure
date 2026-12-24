import 'package:flutter/material.dart';

class GastroBossInfo {
  final String name;
  final String title;
  final String description;
  final Color auraColor;
  final IconData icon;
  final String dangerLevel;

  const GastroBossInfo({
    required this.name,
    required this.title,
    required this.description,
    required this.auraColor,
    required this.icon,
    this.dangerLevel = 'ÉLEVÉ',
  });
}

class GastroWorld {
  final int id; // 1-7
  final String name;
  final String subtitle;
  final String theme; // 'anatomy', 'symptoms', 'treatment', 'exams', 'family', 'nursing', 'revision'
  final String description;
  final Color primaryColor;
  final Color secondaryColor;
  final List<int> questionIds; // which of the 27 official question IDs belong here
  final String bossName;
  final String bossDescription;
  final String bossDangerLevel;
  final String environmentDescription;
  bool isUnlocked;
  bool isCompleted;
  int starsEarned; // 0-3

  // Visuals and progression
  final IconData icon;
  final String guideWelcome;
  final String organZone;
  final String stageMechanicHint;
  final List<String> acquiredSkills;
  final Color? tunnelDeepColorCustom;
  final Color? tunnelWallColorCustom;
  final Color? tunnelFringeColorCustom;
  final String? unlockedWeaponNameCustom;

  GastroWorld({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.theme,
    required this.description,
    required this.primaryColor,
    required this.secondaryColor,
    required this.questionIds,
    required this.bossName,
    required this.bossDescription,
    required this.environmentDescription,
    this.bossDangerLevel = 'MODÉRÉ',
    this.isUnlocked = false,
    this.isCompleted = false,
    this.starsEarned = 0,
    this.icon = Icons.biotech_rounded,
    this.guideWelcome = '',
    this.organZone = '',
    this.stageMechanicHint = '',
    this.acquiredSkills = const [],
    this.tunnelDeepColorCustom,
    this.tunnelWallColorCustom,
    this.tunnelFringeColorCustom,
    this.unlockedWeaponNameCustom,
  });

  // Backward compatibility getters
  String get title => name;
  int get startLevel => questionIds.isNotEmpty ? questionIds.first : 1;
  int get endLevel => questionIds.isNotEmpty ? questionIds.last : 27;
  int get questionCount => questionIds.length;
  Color get accentColor => secondaryColor;
  Color get tunnelDeepColor => tunnelDeepColorCustom ?? primaryColor.withValues(alpha: 0.25);
  Color get tunnelWallColor => tunnelWallColorCustom ?? primaryColor;
  Color get tunnelFringeColor => tunnelFringeColorCustom ?? secondaryColor;
  String get unlockedWeaponName => unlockedWeaponNameCustom ?? 'Arme Niveau $id';

  GastroBossInfo get boss => GastroBossInfo(
        name: bossName,
        title: bossDescription.split('.').first,
        description: bossDescription,
        auraColor: primaryColor,
        icon: icon,
        dangerLevel: bossDangerLevel,
      );

  static List<GastroWorld> worlds = [
    // -------------------------------------------------------------
    // MONDE 1 : Cardia Gastrique & Anatomie Digestive
    // -------------------------------------------------------------
    GastroWorld(
      id: 1,
      name: 'CARDIA GASTRIQUE',
      subtitle: 'Anatomie Digestive & Dépistage',
      theme: 'cardia_aquatic',
      description: 'Naviguez dans les eaux rosées du cardia et découvrez l\'anatomie du grêle et du côlon.',
      primaryColor: const Color(0xFFFB7185),
      secondaryColor: const Color(0xFF38BDF8),
      questionIds: const [27],
      bossName: 'Zone Cardiale',
      bossDescription: 'Chambre d\'exploration du cardia gastrique. Stabilisez les foyers du secteur.',
      bossDangerLevel: 'EXPLORATION',
      environmentDescription: 'Eaux gastriques nacrées corail-azur parcourues de courants fluides lumineux.',
      organZone: 'Cardia & Entrée de l\'Estomac',
      stageMechanicHint: 'Courants gastriques doux guidant votre capsule dans le fluide',
      acquiredSkills: const ['Villosités & longueur du grêle (6 m)', 'Rôle du côlon (eau)', 'Dépistage du cancer du côlon'],
      isUnlocked: true,
      icon: Icons.water_drop_rounded,
      guideWelcome: 'Bienvenue dans l\'estomac aquatique ! Pilotez librement votre capsule au curseur ou au tactile.',
      tunnelDeepColorCustom: const Color(0xFF144266),
      tunnelWallColorCustom: const Color(0xFF287494),
      tunnelFringeColorCustom: const Color(0xFFFDA4AF),
      unlockedWeaponNameCustom: 'Double Laser Océan',
    ),

    // -------------------------------------------------------------
    // MONDE 2 : Fundus Aquatique & Sémiologie
    // -------------------------------------------------------------
    GastroWorld(
      id: 2,
      name: 'FUNDUS AQUATIQUE',
      subtitle: 'Endoscopie, Rémission & Manifestations',
      theme: 'fundus_aquatic',
      description: 'Explorez le fundus baigné de lueurs ambrées pour distinguer rémission clinique et atteintes articulaires.',
      primaryColor: const Color(0xFFFB923C),
      secondaryColor: const Color(0xFFFBBF24),
      questionIds: const [12],
      bossName: 'Zone du Fundus',
      bossDescription: 'Bassin du fundus gastrique avec gouttelettes acides ascendantes et foyers à apaiser.',
      bossDangerLevel: 'EXPLORATION',
      environmentDescription: 'Cavité gastrique chaleureuse corail-abricot avec bulles digestives flottantes.',
      organZone: 'Fundus & Voûte Gastrique',
      stageMechanicHint: 'Gouttelettes gastriques douces et replis muqueux mobiles',
      acquiredSkills: const ['Coloscopie de dépistage', 'Rémission clinique ≠ guérison', 'Douleurs articulaires'],
      icon: Icons.opacity_rounded,
      guideWelcome: 'En route vers le Fundus ! Observez la différence essentielle entre rémission et guérison.',
      tunnelDeepColorCustom: const Color(0xFF164A6B),
      tunnelWallColorCustom: const Color(0xFF0E7490),
      tunnelFringeColorCustom: const Color(0xFFFDBA74),
      unlockedWeaponNameCustom: 'Canon Antibactérien',
    ),

    // -------------------------------------------------------------
    // MONDE 3 : Corps Gastrique & Biothérapies Anti-TNF
    // -------------------------------------------------------------
    GastroWorld(
      id: 3,
      name: 'CORPS GASTRIQUE',
      subtitle: 'Biothérapies Anti-TNF',
      theme: 'corpus_tnf',
      description: 'Glissez entre les grands plis gastriques pour maîtriser la sécurité et l\'action des anti-TNF.',
      primaryColor: const Color(0xFF14B8A6),
      secondaryColor: const Color(0xFF34D399),
      questionIds: const [2, 3],
      bossName: 'Zone Thérapeutique',
      bossDescription: 'Chambre du corps gastrique dédiée aux mécanismes immunitaires des biothérapies.',
      bossDangerLevel: 'CLINIQUES',
      environmentDescription: 'Fluides turquoise cristallins et plis muqueux souples ondulant dans l\'eau.',
      organZone: 'Corps de l\'Estomac & Grands Plis',
      stageMechanicHint: 'Plis gastriques rhythmés et bulles énergétiques régénérantes',
      acquiredSkills: const ['Sécurité anti-TNF & cancers solides', 'Combothérapie & immunosuppresseurs'],
      icon: Icons.medication_rounded,
      guideWelcome: 'Dans les eaux du Corps Gastrique, découvrez comment agissent les biothérapies anti-TNF.',
      tunnelDeepColorCustom: const Color(0xFF0E4952),
      tunnelWallColorCustom: const Color(0xFF0F766E),
      tunnelFringeColorCustom: const Color(0xFF5EEAD4),
      unlockedWeaponNameCustom: 'Projectiles Thérapeutiques',
    ),

    // -------------------------------------------------------------
    // MONDE 4 : Antre Pylorique & Immunosuppresseurs
    // -------------------------------------------------------------
    GastroWorld(
      id: 4,
      name: 'ANTRE PYLORIQUE',
      subtitle: 'Immunosuppresseurs & Décision Clinique',
      theme: 'antrum_immuno',
      description: 'Franchissez le passage pylorique et évaluez la surveillance cutanée, gynécologique et endoscopique.',
      primaryColor: const Color(0xFF0EA5E9),
      secondaryColor: const Color(0xFF34D399),
      questionIds: const [5, 7],
      bossName: 'Passage Pylorique',
      bossDescription: 'Zone pylorique dynamique avec contractions péristaltiques modérées.',
      bossDangerLevel: 'CLINIQUES',
      environmentDescription: 'Eaux azur lumineuses ponctuées de passages pyloriques et ondes douces.',
      organZone: 'Antre Gastrique & Pylore',
      stageMechanicHint: 'Passages pyloriques progressifs à franchir en souplesse',
      acquiredSkills: const ['Suivi dermatologique & écran total', 'Suivi gynécologique régulier', 'Bilan avant arrêt du traitement'],
      icon: Icons.science_rounded,
      guideWelcome: 'À l\'approche du Pylore, approfondissons la surveillance sous immunosuppresseurs.',
      tunnelDeepColorCustom: const Color(0xFF10416E),
      tunnelWallColorCustom: const Color(0xFF0284C7),
      tunnelFringeColorCustom: const Color(0xFF6EE7B7),
      unlockedWeaponNameCustom: 'Onde Anti-Inflammatoire',
    ),

    // -------------------------------------------------------------
    // MONDE 5 : Confluence Duodénale, CRP & Nutrition
    // -------------------------------------------------------------
    GastroWorld(
      id: 5,
      name: 'FLUX DUODÉNAL',
      subtitle: 'Marqueurs CRP, Fatigue & Nutrition',
      theme: 'duodenum_nutrition',
      description: 'Traversez un milieu turquoise-lavande riche en fiches cliniques sur la CRP, le fer et l\'alimentation.',
      primaryColor: const Color(0xFFA78BFA),
      secondaryColor: const Color(0xFFFB7185),
      questionIds: const [],
      bossName: 'Secteur Nutritionnel',
      bossDescription: 'Secteur duodénal riche en informations médicales et filaments cellulaires.',
      bossDangerLevel: 'PÉDAGOGIQUE',
      environmentDescription: 'Chambre duodénale opalescente aux villosités souples et filaments lumineux.',
      organZone: 'Jonction Pyloro-Duodénale & Villosités',
      stageMechanicHint: 'Trois étapes d\'apprentissage immersif : CRP, carence en fer et nutrition',
      acquiredSkills: const ['CRP élevée persistante', 'Recherche de carence en fer', 'Alimentation variée vs régime sans résidu'],
      icon: Icons.local_hospital_rounded,
      guideWelcome: 'Bienvenue dans le Flux Duodénal : trois fiches cliniques clés vous attendent sur la route.',
      tunnelDeepColorCustom: const Color(0xFF282C6B),
      tunnelWallColorCustom: const Color(0xFF5B3CC4),
      tunnelFringeColorCustom: const Color(0xFFFDA4AF),
      unlockedWeaponNameCustom: 'Bouclier Déflecteur Pulsé',
    ),

    // -------------------------------------------------------------
    // MONDE 6 : Bassin Colique — Produits Laitiers & Maternité
    // -------------------------------------------------------------
    GastroWorld(
      id: 6,
      name: 'BASSIN COLIQUE',
      subtitle: 'Produits Laitiers, Fertilité & Grossesse',
      theme: 'colon_maternity',
      description: 'Explorez les eaux cobalt-dorées pour lever les idées reçues sur le lait, la conception et l\'accouchement.',
      primaryColor: const Color(0xFF38BDF8),
      secondaryColor: const Color(0xFFFBBF24),
      questionIds: const [16],
      bossName: 'Secteur Périnatal',
      bossDescription: 'Bassin aquatique aux haustrations souples et courants nourriciers.',
      bossDangerLevel: 'EXPLORATION',
      environmentDescription: 'Eaux cobalt et or douces baignées de reflets aquatiques apaisants.',
      organZone: 'Muqueuse Colique & Harmonie Hydrique',
      stageMechanicHint: 'Haustrations coliques et capsules lactées à recueillir',
      acquiredSkills: const ['Produits laitiers autorisés', 'Contrôle de la MICI avant conception', 'Accouchement par voie basse'],
      icon: Icons.favorite_rounded,
      guideWelcome: 'Cap sur le Bassin Colique : calcium, fertilité et accouchement en toute sérénité !',
      tunnelDeepColorCustom: const Color(0xFF103F70),
      tunnelWallColorCustom: const Color(0xFF1D5EB8),
      tunnelFringeColorCustom: const Color(0xFFFCD34D),
      unlockedWeaponNameCustom: 'Plasma Bio-Émeraude',
    ),

    // -------------------------------------------------------------
    // MONDE 7 : Sanctuaire Gastrique — Grossesse, Allaitement & Avenir
    // -------------------------------------------------------------
    GastroWorld(
      id: 7,
      name: 'SANCTUAIRE FINAL',
      subtitle: 'Périnatalité, Allaitement & Avenir de l\'Enfant',
      theme: 'sanctuary_aquatic',
      description: 'Clôturez l\'expédition dans un sanctuaire turquoise-doré autour du nouveau-né et de l\'enfant.',
      primaryColor: const Color(0xFFFBBF24),
      secondaryColor: const Color(0xFF22D3EE),
      questionIds: const [30],
      bossName: 'Sanctuaire Final',
      bossDescription: 'Chambre terminale lumineuse couronnant votre parcours clinique MICI.',
      bossDangerLevel: 'SYNTHÈSE',
      environmentDescription: 'Sanctuaire aquatique doré et turquoise illuminé de rayons apaisants.',
      organZone: 'Sanctuaire Digestif Complet',
      stageMechanicHint: 'Synthèse complète avec fiches périnatales et QCM final',
      acquiredSkills: const ['Grossesse & prématurité', 'Allaitement & lait maternel', 'Avenir et croissance de l\'enfant'],
      icon: Icons.workspace_premium_rounded,
      guideWelcome: 'Dernière étape ! Rassemblez toutes vos connaissances cliniques dans le Sanctuaire.',
      tunnelDeepColorCustom: const Color(0xFF12465C),
      tunnelWallColorCustom: const Color(0xFF0E7490),
      tunnelFringeColorCustom: const Color(0xFFFDE047),
      unlockedWeaponNameCustom: 'Rayon Thérapeutique Ultime',
    ),
  ];

  static final GastroWorld revisionWorld = GastroWorld(
    id: 7,
    name: 'RÉVISION FINALE',
    subtitle: 'Consolidation Ciblée des 7 Stages',
    theme: 'revision',
    description:
        'Stage spécial consacré exclusivement aux QCM manqués durant les 7 stages originaux.',
    primaryColor: const Color(0xFFFBBF24),
    secondaryColor: const Color(0xFF22D3EE),
    questionIds: const [],
    bossName: 'Synthèse Finale',
    bossDescription:
        'Épreuve spéciale de révision consolidant vos connaissances cliniques MICI.',
    bossDangerLevel: 'SPÉCIAL',
    environmentDescription:
        'Sanctuaire aquatique saphir et or baigné de reflets liquides dorés.',
    organZone: 'Stage Spécial de Révision (Stages 1–7)',
    stageMechanicHint: 'Rappel ciblé des QCM à consolider sans répétition inutile',
    acquiredSkills: const [
      'Consolidation des acquis MICI',
      'Maîtrise clinique complète',
    ],
    isUnlocked: true,
    icon: Icons.auto_stories_rounded,
    guideWelcome:
        'Bienvenue dans le Stage de Révision ! Revenons uniquement sur les notions à renforcer.',
    tunnelDeepColorCustom: const Color(0xFF103E6E),
    tunnelWallColorCustom: const Color(0xFFB45309),
    tunnelFringeColorCustom: const Color(0xFFFDE047),
    unlockedWeaponNameCustom: 'Rayon Thérapeutique Ultime',
  );

  static GastroWorld getWorldForLevel(int level) {
    if (level <= 0) return worlds.first;
    final clamped = level.clamp(1, worlds.length);
    return worlds[clamped - 1];
  }

  static GastroWorld getWorldForQuestionId(int questionId) {
    for (final world in worlds) {
      if (world.questionIds.contains(questionId)) {
        return world;
      }
    }
    return worlds.first;
  }
}

List<GastroWorld> get allGastroWorlds => GastroWorld.worlds;
