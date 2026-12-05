// The national exams of Tunisia that Study Spot accepts documents for.
// Every student preparing the same exam studies the same official programme,
// which is why only these exams are allowed in the Materials section.
//
// To add an exam, track or subject, edit this file. The app downloads the list
// from GET /api/exams, so you don't need to change the Flutter code.

// Subjects, with a few typical words used by the free (no AI) checker.
// The scraper adds many more words from official programmes and past papers.
const SUBJECTS = {
  maths: { name: 'Mathematics', keywords: ['théorème', 'démontrer', 'fonction', 'intégrale', 'matrice', 'suite', 'dérivée', 'limite', 'équation', 'polynôme', 'probabilité', 'vecteur', 'complexe', 'déterminant', 'série', 'convergence'] },
  physics: { name: 'Physics', keywords: ['force', 'énergie', 'vitesse', 'accélération', 'champ', 'tension', 'courant', 'onde', 'fréquence', 'oscillateur', 'circuit', 'condensateur', 'masse', 'mécanique', 'optique', 'électrique'] },
  chemistry: { name: 'Chemistry', keywords: ['réaction', 'molécule', 'solution', 'concentration', 'acide', 'base', 'oxydation', 'réduction', 'mole', 'équilibre', 'cinétique', 'ph', 'ester', 'atome', 'liaison', 'dosage'] },
  computer_science: { name: 'Computer science', keywords: ['algorithme', 'programme', 'fonction', 'variable', 'tableau', 'boucle', 'python', 'récursif', 'complexité', 'liste', 'fichier', 'base de données', 'sql', 'tri', 'pile', 'graphe'] },
  engineering_science: { name: 'Engineering science', keywords: ['système', 'mécanisme', 'moteur', 'transmission', 'automatique', 'asservissement', 'cinématique', 'statique', 'schéma', 'énergie', 'actionneur', 'capteur', 'grafcet', 'liaison'] },
  biology: { name: 'Biology', keywords: ['cellule', 'gène', 'adn', 'protéine', 'enzyme', 'organisme', 'chromosome', 'mitose', 'méiose', 'hormone', 'neurone', 'immunité', 'génétique', 'membrane', 'tissu'] },
  geology: { name: 'Geology', keywords: ['roche', 'séisme', 'plaque', 'sédiment', 'minéral', 'magma', 'volcan', 'faille', 'stratigraphie', 'fossile', 'érosion', 'tectonique', 'croûte'] },
  french: { name: 'French', keywords: ['texte', 'auteur', 'roman', 'poème', 'argument', 'dissertation', 'résumé', 'personnage', 'narrateur', 'style', 'figure', 'commentaire'] },
  english: { name: 'English', keywords: ['text', 'reading', 'comprehension', 'writing', 'essay', 'paragraph', 'vocabulary', 'grammar', 'answer the questions', 'the author'] },
  arabic: { name: 'Arabic', keywords: ['نص', 'الكاتب', 'الشاعر', 'قصيدة', 'المقال', 'الإعراب', 'البلاغة', 'السؤال', 'الفقرة', 'المعنى'] },
  philosophy: { name: 'Philosophy', keywords: ['philosophie', 'vérité', 'liberté', 'conscience', 'raison', 'morale', 'dissertation', 'concept', 'الفلسفة', 'الحقيقة', 'الحرية', 'الوعي'] },
  economics: { name: 'Economics', keywords: ['économie', 'marché', 'croissance', 'inflation', 'demande', 'offre', 'pib', 'monnaie', 'chômage', 'investissement', 'entreprise'] },
  management: { name: 'Management', keywords: ['gestion', 'comptabilité', 'bilan', 'charges', 'produits', 'trésorerie', 'amortissement', 'facture', 'stock', 'résultat', 'compte'] },
  history_geography: { name: 'History and geography', keywords: ['histoire', 'géographie', 'guerre', 'colonisation', 'indépendance', 'population', 'territoire', 'التاريخ', 'الجغرافيا', 'الاستعمار'] },
  islamic_thought: { name: 'Islamic thought', keywords: ['التفكير الإسلامي', 'القرآن', 'الحديث', 'الإسلام', 'الأخلاق', 'العقيدة'] },
  sport: { name: 'Sport science', keywords: ['entraînement', 'physiologie', 'muscle', 'effort', 'endurance', 'performance', 'sport'] },
  technology: { name: 'Technology', keywords: ['système', 'technique', 'mécanique', 'électronique', 'automatisme', 'dessin', 'fabrication', 'matériau'] },
  medicine: { name: 'Medicine (all modules)', keywords: ['patient', 'diagnostic', 'traitement', 'symptôme', 'clinique', 'pathologie', 'syndrome', 'examen', 'infection', 'chirurgie', 'cardiaque', 'insuffisance', 'thérapeutique', 'étiologie'] },
  pharmacy: { name: 'Pharmacy (all modules)', keywords: ['médicament', 'pharmacologie', 'posologie', 'molécule', 'toxicologie', 'galénique', 'biochimie', 'principe actif', 'dosage', 'pharmacocinétique'] },
  dentistry: { name: 'Dentistry (all modules)', keywords: ['dent', 'dentaire', 'parodonte', 'carie', 'pulpe', 'occlusion', 'prothèse', 'orthodontie', 'endodontie', 'mâchoire'] },
  science: { name: 'Science (éveil scientifique)', keywords: ['expérience', 'observation', 'plante', 'animal', 'eau', 'air', 'corps humain', 'énergie'] },
};

const EXAMS = [
  {
    id: 'concours_ingenieurs',
    name: 'Engineering entrance exam (Concours national, Prépa)',
    tracks: [
      { id: 'MP', name: 'Prépa MP', years: ['Year 1', 'Year 2'], subjects: ['maths', 'physics', 'chemistry', 'computer_science', 'engineering_science', 'french', 'english'] },
      { id: 'PC', name: 'Prépa PC', years: ['Year 1', 'Year 2'], subjects: ['maths', 'physics', 'chemistry', 'computer_science', 'engineering_science', 'french', 'english'] },
      { id: 'PT', name: 'Prépa PT', years: ['Year 1', 'Year 2'], subjects: ['maths', 'physics', 'chemistry', 'computer_science', 'engineering_science', 'technology', 'french', 'english'] },
      { id: 'BG', name: 'Prépa BG', years: ['Year 1', 'Year 2'], subjects: ['maths', 'physics', 'chemistry', 'biology', 'geology', 'computer_science', 'french', 'english'] },
      { id: 'T', name: 'Prépa Technology (T)', years: ['Year 1', 'Year 2'], subjects: ['maths', 'physics', 'chemistry', 'technology', 'computer_science', 'french', 'english'] },
    ],
  },
  {
    id: 'medical_ecn',
    name: 'Medicine national exam (ECN / Résidanat)',
    tracks: [
      { id: 'MED', name: 'Medicine', years: ['Final year'], subjects: ['medicine'] },
      { id: 'PHARM', name: 'Pharmacy', years: ['Final year'], subjects: ['pharmacy'] },
      { id: 'DENT', name: 'Dentistry', years: ['Final year'], subjects: ['dentistry'] },
    ],
  },
  {
    id: 'bac',
    name: 'Baccalauréat',
    tracks: [
      { id: 'BAC_MATH', name: 'Bac Mathematics', years: ['4th year'], subjects: ['maths', 'physics', 'chemistry', 'biology', 'computer_science', 'philosophy', 'arabic', 'french', 'english'] },
      { id: 'BAC_SC', name: 'Bac Experimental sciences', years: ['4th year'], subjects: ['maths', 'physics', 'chemistry', 'biology', 'geology', 'computer_science', 'philosophy', 'arabic', 'french', 'english'] },
      { id: 'BAC_TECH', name: 'Bac Technical sciences', years: ['4th year'], subjects: ['maths', 'physics', 'chemistry', 'technology', 'computer_science', 'philosophy', 'arabic', 'french', 'english'] },
      { id: 'BAC_INFO', name: 'Bac Computer science', years: ['4th year'], subjects: ['maths', 'physics', 'chemistry', 'computer_science', 'philosophy', 'arabic', 'french', 'english'] },
      { id: 'BAC_ECO', name: 'Bac Economics and management', years: ['4th year'], subjects: ['economics', 'management', 'maths', 'history_geography', 'computer_science', 'philosophy', 'arabic', 'french', 'english'] },
      { id: 'BAC_LET', name: 'Bac Humanities (Lettres)', years: ['4th year'], subjects: ['arabic', 'french', 'english', 'philosophy', 'history_geography', 'islamic_thought', 'computer_science'] },
      { id: 'BAC_SPORT', name: 'Bac Sport', years: ['4th year'], subjects: ['sport', 'biology', 'physics', 'maths', 'philosophy', 'arabic', 'french', 'english'] },
    ],
  },
  {
    id: 'lycees_pilotes',
    name: 'Pilot high schools entrance exam (9ème)',
    tracks: [{ id: 'NEUVIEME', name: '9th grade', years: ['9th year'], subjects: ['maths', 'physics', 'biology', 'arabic', 'french', 'english'] }],
  },
  {
    id: 'colleges_pilotes',
    name: 'Pilot middle schools entrance exam (6ème)',
    tracks: [{ id: 'SIXIEME', name: '6th grade', years: ['6th year'], subjects: ['maths', 'science', 'arabic', 'french'] }],
  },
];

const DOCUMENT_TYPES = ['COURSE', 'TD', 'PAST_PAPER', 'CORRECTION'];
const DOCUMENT_TYPE_NAMES = { COURSE: 'Course', TD: 'TD (exercises)', PAST_PAPER: 'Past paper', CORRECTION: 'Correction' };

function findExam(examId) {
  return EXAMS.find((e) => e.id === examId);
}

function findTrack(examId, trackId) {
  const exam = findExam(examId);
  return exam ? exam.tracks.find((t) => t.id === trackId) : undefined;
}

/** Returns an error message, or null when exam/track/year/subject/type fit together. */
function checkDocumentCategory({ exam, track, year, subject, type }) {
  if (!findExam(exam)) return 'Choose a national exam from the list';
  const t = findTrack(exam, track);
  if (!t) return 'Choose a track for this exam';
  if (!t.years.includes(year)) return 'Choose a year for this track';
  if (!t.subjects.includes(subject)) return 'Choose a subject for this track';
  if (!DOCUMENT_TYPES.includes(type)) return 'Choose a document type';
  return null;
}

/** The catalog sent to the app, with subject names filled in. */
function publicCatalog() {
  return {
    exams: EXAMS.map((e) => ({
      id: e.id,
      name: e.name,
      tracks: e.tracks.map((t) => ({
        id: t.id,
        name: t.name,
        years: t.years,
        subjects: t.subjects.map((s) => ({ id: s, name: SUBJECTS[s].name })),
      })),
    })),
    documentTypes: DOCUMENT_TYPES.map((id) => ({ id, name: DOCUMENT_TYPE_NAMES[id] })),
  };
}

module.exports = { SUBJECTS, EXAMS, DOCUMENT_TYPES, findExam, findTrack, checkDocumentCategory, publicCatalog };
