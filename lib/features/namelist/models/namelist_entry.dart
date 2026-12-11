// examNamelist/{sessionId}_{matricNo}: one student registered for one exam.
class NamelistEntry {
  final String sessionId;
  final String matricNo;
  final String studentName;
  final String section;
  final String seatNumber; // e.g. "A12"

  const NamelistEntry({
    required this.sessionId,
    required this.matricNo,
    required this.studentName,
    required this.section,
    required this.seatNumber,
  });

  factory NamelistEntry.fromMap(Map<String, dynamic> m) {
    String s(String k) => (m[k] ?? '').toString().trim();
    return NamelistEntry(
      sessionId: s('sessionId'),
      matricNo: s('matricNo').toUpperCase(),
      studentName: s('studentName'),
      section: s('section'),
      seatNumber: s('seatNumber').toUpperCase(),
    );
  }

  // Leading letters of the seat: "A12" -> "A".
  String get seatRow => RegExp(r'^[A-Z]+').firstMatch(seatNumber)?.group(0) ?? '';

  String get sectionLabel => section.isEmpty ? 'No section' : section;

  // Sort by row, then seat number.
  static int compareSeat(NamelistEntry a, NamelistEntry b) {
    final r = a.seatRow.compareTo(b.seatRow);
    if (r != 0) return r;
    final an = int.tryParse(a.seatNumber.substring(a.seatRow.length)) ?? 0;
    final bn = int.tryParse(b.seatNumber.substring(b.seatRow.length)) ?? 0;
    final n = an.compareTo(bn);
    return n != 0 ? n : a.studentName.compareTo(b.studentName);
  }
}
