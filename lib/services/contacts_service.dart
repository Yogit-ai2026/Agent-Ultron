import 'package:flutter_contacts/flutter_contacts.dart';

class ContactPhoneLookup {
  final String? number;
  final String? displayName;
  final String? error;

  const ContactPhoneLookup({this.number, this.displayName, this.error});

  bool get found => number != null && number!.isNotEmpty;
}

class ContactsService {
  static const Map<String, List<String>> _relationshipAliases = {
    'mom': ['mom', 'mum', 'mummy', 'mother', 'maa', 'ma', 'amma', 'ammi'],
    'dad': ['dad', 'daddy', 'father', 'papa', 'pa', 'abba', 'baba'],
    'brother': ['brother', 'bro', 'bhai'],
    'sister': ['sister', 'sis', 'didi', 'behen'],
  };

  /// Search contacts by name. Returns formatted results.
  Future<List<Contact>> searchContacts(String query) async {
    if (!await FlutterContacts.requestPermission()) {
      return [];
    }

    final contacts = await FlutterContacts.getContacts(
      withProperties: true,
      withPhoto: false,
    );

    return _rankedMatches(contacts, query);
  }

  /// Get phone number for a contact name. Returns the first match.
  Future<String?> getPhoneNumber(String contactName) async {
    final result = await lookupPhoneNumber(contactName);
    return result.number;
  }

  /// Get phone number with a clear reason when lookup fails.
  Future<ContactPhoneLookup> lookupPhoneNumber(String contactName) async {
    if (!await FlutterContacts.requestPermission()) {
      return const ContactPhoneLookup(
        error: 'Contacts permission is not granted.',
      );
    }

    final contacts = await FlutterContacts.getContacts(
      withProperties: true,
      withPhoto: false,
    );

    final matches = _rankedMatches(contacts, contactName)
        .where((contact) => contact.phones.isNotEmpty)
        .toList(growable: false);

    if (matches.isEmpty) {
      return ContactPhoneLookup(
        error: 'No contact with a phone number matched "$contactName".',
      );
    }

    final contact = matches.first;
    return ContactPhoneLookup(
      number: _cleanPhoneNumber(contact.phones.first.number),
      displayName: contact.displayName,
    );
  }

  /// Format contact search results as readable text
  Future<String> searchAndFormat(String query) async {
    if (!await FlutterContacts.requestPermission()) {
      return 'Contacts permission is not granted.';
    }

    final contacts = await searchContacts(query);

    if (contacts.isEmpty) {
      return 'No contacts found matching "$query".';
    }

    final buffer = StringBuffer('Found ${contacts.length} contact(s):\n');
    for (final contact in contacts.take(5)) {
      buffer.write('• ${contact.displayName}');
      if (contact.phones.isNotEmpty) {
        buffer.write(' - ${contact.phones.first.number}');
      }
      if (contact.emails.isNotEmpty) {
        buffer.write(' - ${contact.emails.first.address}');
      }
      buffer.writeln();
    }
    if (contacts.length > 5) {
      buffer.writeln('...and ${contacts.length - 5} more');
    }

    return buffer.toString();
  }

  List<Contact> _rankedMatches(List<Contact> contacts, String query) {
    final normalizedQuery = _normalize(query);
    final queryTerms = _expandedTerms(query);

    final scored = <({Contact contact, int score})>[];
    for (final contact in contacts) {
      final normalizedName = _normalize(contact.displayName);
      final score = _scoreContact(normalizedName, queryTerms, normalizedQuery);
      if (score > 0) {
        scored.add((contact: contact, score: score));
      }
    }

    scored.sort((a, b) {
      final phoneCompare = _phoneRank(b.contact).compareTo(
        _phoneRank(a.contact),
      );
      if (phoneCompare != 0) return phoneCompare;
      final scoreCompare = b.score.compareTo(a.score);
      if (scoreCompare != 0) return scoreCompare;
      return a.contact.displayName.compareTo(b.contact.displayName);
    });

    return scored.map((item) => item.contact).toList(growable: false);
  }

  Set<String> _expandedTerms(String query) {
    final normalizedQuery = _normalize(query);
    final terms = <String>{normalizedQuery};
    for (final word in normalizedQuery.split(' ')) {
      if (word.isNotEmpty) terms.add(word);
    }

    final words = normalizedQuery.split(' ').where((word) => word.isNotEmpty);
    for (final entry in _relationshipAliases.entries) {
      final matchesAlias =
          entry.key == normalizedQuery ||
          entry.value.contains(normalizedQuery) ||
          words.any((word) => entry.key == word || entry.value.contains(word));
      if (matchesAlias) {
        terms.addAll(entry.value);
      }
    }
    return terms.where((term) => term.isNotEmpty).toSet();
  }

  int _scoreContact(
    String normalizedName,
    Set<String> queryTerms,
    String normalizedQuery,
  ) {
    if (normalizedName.isEmpty || queryTerms.isEmpty) return 0;
    if (normalizedName == normalizedQuery) return 100;

    int best = 0;
    final nameWords = normalizedName.split(' ').where((w) => w.isNotEmpty);
    for (final term in queryTerms) {
      if (normalizedName == term) {
        best = best < 95 ? 95 : best;
      } else if (nameWords.contains(term)) {
        best = best < 85 ? 85 : best;
      } else if (normalizedName.contains(term)) {
        best = best < 60 ? 60 : best;
      }
    }
    return best;
  }

  int _phoneRank(Contact contact) => contact.phones.isNotEmpty ? 1 : 0;

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  String _cleanPhoneNumber(String number) {
    return number.replaceAll(RegExp(r'[^\d+]'), '');
  }
}
