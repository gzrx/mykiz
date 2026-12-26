import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/features/emergency/data/emergency_contacts.dart';
import 'package:student_app/features/emergency/domain/emergency_contact.dart';

void main() {
  group('EmergencyContact.launchUri', () {
    test('phone builds a tel: URI with spaces stripped', () {
      const c = EmergencyContact(
        name: 'x',
        whenToContact: 'x',
        displayValue: '03-8921 4444',
        dialValue: '60389214444',
        action: ContactAction.phone,
        category: EmergencyCategory.emergency,
      );
      expect(c.launchUri.toString(), 'tel:03-89214444');
    });

    test('short code 999 stays intact', () {
      const c = EmergencyContact(
        name: 'x',
        whenToContact: 'x',
        displayValue: '999',
        dialValue: '999',
        action: ContactAction.phone,
        category: EmergencyCategory.emergency,
      );
      expect(c.launchUri.toString(), 'tel:999');
    });

    test('whatsapp uses the international dialValue', () {
      const c = EmergencyContact(
        name: 'x',
        whenToContact: 'x',
        displayValue: '013-819 0272',
        dialValue: '60138190272',
        action: ContactAction.whatsapp,
        category: EmergencyCategory.emergency,
      );
      expect(c.launchUri.toString(), 'https://wa.me/60138190272');
    });

    test('email builds a mailto: URI', () {
      const c = EmergencyContact(
        name: 'x',
        whenToContact: 'x',
        displayValue: 'pgtkiz@ukm.edu.my',
        dialValue: 'pgtkiz@ukm.edu.my',
        action: ContactAction.email,
        category: EmergencyCategory.college,
      );
      expect(c.launchUri.toString(), 'mailto:pgtkiz@ukm.edu.my');
    });
  });

  group('kEmergencyContacts data integrity', () {
    test('is non-empty and every category is represented', () {
      expect(kEmergencyContacts, isNotEmpty);
      for (final cat in EmergencyCategory.values) {
        expect(
          kEmergencyContacts.any((c) => c.category == cat),
          isTrue,
          reason: 'missing contacts for $cat',
        );
      }
    });

    test('every contact has guidance and a value', () {
      for (final c in kEmergencyContacts) {
        expect(c.name.trim(), isNotEmpty);
        expect(c.whenToContact.trim(), isNotEmpty);
        expect(c.displayValue.trim(), isNotEmpty);
        expect(c.dialValue.trim(), isNotEmpty);
      }
    });

    test('phone/whatsapp dialValues are digits only', () {
      final digits = RegExp(r'^\d+$');
      for (final c in kEmergencyContacts) {
        if (c.action == ContactAction.email) continue;
        expect(digits.hasMatch(c.dialValue), isTrue,
            reason: '${c.name} dialValue not digits: ${c.dialValue}');
      }
    });
  });
}
