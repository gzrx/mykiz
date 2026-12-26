import '../domain/emergency_contact.dart';

/// Static, offline-safe directory of UKM / Kolej Ibu Zain (KIZ) emergency,
/// health, safety, and college contacts.
///
/// Sourced from official ukm.my pages (verified 2026-07-04):
/// - Pusat Kesihatan Universiti — ukm.my/pusatkesihatan/hubungi-kami
/// - Bahagian Keselamatan       — ukm.my/keselamatan/hubungi-kami
/// - Kolej Ibu Zain             — ukm.my/kiz/contact-us
///
/// Malaysian numbers convert to WhatsApp's international [dialValue] by dropping
/// the leading 0 and prefixing 60 (03-8921 4444 → 60389214444). `999` is a short
/// code with no international form and is phone-only.
const List<EmergencyContact> kEmergencyContacts = [
  // ── Emergency ──────────────────────────────────────────────────────────
  EmergencyContact(
    name: 'National Emergency — Polis · Ambulans · Bomba',
    whenToContact:
        'Any life-threatening situation — fire, crime, or a medical crisis. '
        'Works anywhere in Malaysia.',
    displayValue: '999',
    dialValue: '999',
    action: ContactAction.phone,
    category: EmergencyCategory.emergency,
  ),
  EmergencyContact(
    name: 'UKM Security — 24h Emergency Line',
    whenToContact:
        'On-campus emergency needing an immediate response, at any hour.',
    displayValue: '03-8921 4444',
    dialValue: '60389214444',
    action: ContactAction.phone,
    category: EmergencyCategory.emergency,
  ),
  EmergencyContact(
    name: 'UKM Security — Hotline (WhatsApp)',
    whenToContact:
        "Send an urgent report when you can't make a voice call.",
    displayValue: '013-819 0272',
    dialValue: '60138190272',
    action: ContactAction.whatsapp,
    category: EmergencyCategory.emergency,
  ),

  // ── Health · PKU ───────────────────────────────────────────────────────
  EmergencyContact(
    name: 'Pusat Kesihatan Universiti (PKU)',
    whenToContact:
        'Illness, injury, or medical advice during clinic hours.',
    displayValue: '03-8921 4510',
    dialValue: '60389214510',
    action: ContactAction.phone,
    category: EmergencyCategory.health,
  ),
  EmergencyContact(
    name: 'PKU — Email',
    whenToContact: 'Non-urgent health enquiries and appointments.',
    displayValue: 'pghpku@ukm.edu.my',
    dialValue: 'pghpku@ukm.edu.my',
    action: ContactAction.email,
    category: EmergencyCategory.health,
  ),

  // ── Safety · Security ──────────────────────────────────────────────────
  EmergencyContact(
    name: 'Bahagian Keselamatan — Control Center (24h)',
    whenToContact:
        'Wisma Aman control room — report a security incident on campus.',
    displayValue: '03-8921 5096',
    dialValue: '60389215096',
    action: ContactAction.phone,
    category: EmergencyCategory.safety,
  ),
  EmergencyContact(
    name: 'Bahagian Keselamatan — Email',
    whenToContact: 'Report a non-urgent safety concern.',
    displayValue: 'keselamatan@ukm.edu.my',
    dialValue: 'keselamatan@ukm.edu.my',
    action: ContactAction.email,
    category: EmergencyCategory.safety,
  ),

  // ── College Office (KIZ) ───────────────────────────────────────────────
  EmergencyContact(
    name: 'KIZ College Office',
    whenToContact:
        'Room, residency, and college admin matters (Mon–Fri, 8am–5pm).',
    displayValue: '03-8921 5602',
    dialValue: '60389215602',
    action: ContactAction.phone,
    category: EmergencyCategory.college,
  ),
  EmergencyContact(
    name: 'KIZ College Office — Email',
    whenToContact: 'Non-urgent college matters.',
    displayValue: 'pgtkiz@ukm.edu.my',
    dialValue: 'pgtkiz@ukm.edu.my',
    action: ContactAction.email,
    category: EmergencyCategory.college,
  ),
];
