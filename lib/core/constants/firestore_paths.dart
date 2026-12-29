class FirestorePaths {
  FirestorePaths._();

  static const String admins = 'admins';
  static const String elections = 'elections';
  static const String candidates = 'candidates';
  static const String tokens = 'tokens';
  static const String ballots = 'ballots';

  static String electionDoc(String electionId) => '$elections/$electionId';
  static String candidatesCol(String electionId) =>
      '$elections/$electionId/$candidates';
  static String tokensCol(String electionId) => '$elections/$electionId/$tokens';
  static String ballotsCol(String electionId) =>
      '$elections/$electionId/$ballots';
}
