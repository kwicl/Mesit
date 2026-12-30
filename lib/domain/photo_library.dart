/// Photo intégrée, dans `assets/photos/[key].jpg`.
class LibraryPhoto {
  const LibraryPhoto(this.key, this.label, this.keywords);

  final String key;
  final String label;

  /// Débuts de mots, sans accent.
  final List<String> keywords;
}

const defaultPhotoKey = 'nature';

/// L'ordre compte : la première photo qui correspond est proposée.
const photoLibrary = [
  LibraryPhoto('gym', 'Salle de sport', [
    'gym',
    'muscu',
    'sport',
    'fitness',
    'pompe',
    'squat',
    'abdo',
    'halter',
    'crossfit',
    'entrainement',
  ]),
  LibraryPhoto('running', 'Course à pied', [
    'cour',
    'footing',
    'jogging',
    'running',
    'marathon',
  ]),
  LibraryPhoto('cycling', 'Vélo', ['velo', 'cycl', 'bicyclette']),
  LibraryPhoto('swimming', 'Natation', ['nage', 'natation', 'piscine']),
  LibraryPhoto('yoga', 'Yoga', ['yoga', 'etirement', 'stretch', 'pilates']),
  LibraryPhoto('hiking', 'Randonnée', ['rando', 'montagne', 'trek']),
  LibraryPhoto('dog', 'Chien', ['chien', 'promener le chien', 'animal']),
  LibraryPhoto('walking', 'Marche', ['march', 'pas', 'promenade', 'balade']),
  LibraryPhoto('football', 'Football', ['foot', 'football', 'soccer']),
  LibraryPhoto('meditation', 'Méditation', [
    'medit',
    'respir',
    'calme',
    'relax',
    'gratitude',
  ]),
  LibraryPhoto('prayer', 'Prière', [
    'prier',
    'priere',
    'salat',
    'coran',
    'mosquee',
    'dhikr',
  ]),
  LibraryPhoto('sleep', 'Sommeil', [
    'dorm',
    'sommeil',
    'couch',
    'lit',
    'sieste',
    'reveil',
    'nuit',
  ]),
  LibraryPhoto('water', 'Eau', ['eau', 'boire', 'hydrat', 'verre']),
  LibraryPhoto('salad', 'Repas sain', [
    'legume',
    'salade',
    'manger',
    'repas',
    'regime',
    'nutrition',
  ]),
  LibraryPhoto('fruit', 'Fruits', ['fruit', 'pomme', 'vitamine']),
  LibraryPhoto('cooking', 'Cuisine', ['cuisin', 'recette']),
  LibraryPhoto('tea', 'Thé', ['the', 'tisane', 'infusion']),
  LibraryPhoto('coffee', 'Café', ['cafe', 'cafeine']),
  LibraryPhoto('reading', 'Lecture', ['lire', 'lecture', 'livre', 'roman']),
  LibraryPhoto('writing', 'Écriture', ['ecri', 'journal', 'carnet', 'planifi']),
  LibraryPhoto('study', 'Études', [
    'etud',
    'revis',
    'apprend',
    'cours',
    'langue',
    'anglais',
    'examen',
  ]),
  LibraryPhoto('coding', 'Programmation', ['cod', 'program', 'develop']),
  LibraryPhoto('guitar', 'Guitare', ['guitare', 'musique', 'chant']),
  LibraryPhoto('piano', 'Piano', ['piano', 'clavier', 'solfege']),
  LibraryPhoto('painting', 'Peinture', ['peint', 'dessin', 'aquarelle', 'art']),
  LibraryPhoto('photography', 'Photo', ['photo']),
  LibraryPhoto('cleaning', 'Ménage', [
    'menage',
    'nettoy',
    'rang',
    'lessive',
    'vaisselle',
  ]),
  LibraryPhoto('gardening', 'Plantes', ['plante', 'jardin', 'arros']),
  LibraryPhoto('friends', 'Amis', ['ami', 'sortie', 'social']),
  LibraryPhoto('family', 'Famille', [
    'famille',
    'enfant',
    'parent',
    'maman',
    'papa',
  ]),
  LibraryPhoto('savings', 'Épargne', [
    'argent',
    'epargne',
    'budget',
    'econom',
    'depense',
  ]),
  LibraryPhoto('phone', 'Téléphone', [
    'telephone',
    'ecran',
    'reseaux',
    'appel',
  ]),
  LibraryPhoto('work', 'Travail', ['travail', 'bureau', 'projet', 'boulot']),
  LibraryPhoto('nature', 'Nature', ['nature', 'foret', 'dehors', 'air']),
];

/// Photo suggérée par le nom de l'habitude, ou null.
String? suggestPhoto(String name) {
  final words = _fold(name).split(RegExp('[^a-z0-9]+'));
  bool matches(String keyword) => words.any(
    // Un mot-clé court (« the », « art ») doit être le mot entier.
    (word) => keyword.length <= 3 ? word == keyword : word.startsWith(keyword),
  );
  for (final photo in photoLibrary) {
    if (photo.keywords.any(matches)) return photo.key;
  }
  return null;
}

String _fold(String text) {
  const from = 'àâäáãçéèêëîïíôöóùûüúÿñ';
  const to = 'aaaaaceeeeiiiooouuuuyn';
  return text.toLowerCase().replaceAll('œ', 'oe').split('').map((char) {
    final index = from.indexOf(char);
    return index < 0 ? char : to[index];
  }).join();
}
