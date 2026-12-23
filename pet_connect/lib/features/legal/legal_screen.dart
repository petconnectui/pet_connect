import 'package:flutter/material.dart';

import '../../app/colors.dart';

const supportEmail = 'petconnect82@gmail.com';
const _updated = 'Last updated: 23 December 2026';

/// Privacy policy and terms. The same privacy text is published in web/privacy.html for Google Play.
class LegalScreen extends StatelessWidget {
  const LegalScreen.privacy({super.key})
      : title = 'Privacy policy',
        sections = _privacy;
  const LegalScreen.terms({super.key})
      : title = 'Terms of use',
        sections = _terms;

  final String title;
  final List<(String, String)> sections;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(Space.screen, Space.sm, Space.screen, Space.xxl),
          children: [
            const Text(_updated, style: TextStyle(color: AppColors.textMuted)),
            for (final (heading, body) in sections) ...[
              const SizedBox(height: Space.xl),
              Text(heading, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: Space.xs),
              Text(body, style: const TextStyle(height: 1.5)),
            ],
          ],
        ),
      );
}

const _privacy = [
  (
    'What we collect',
    'Your name, email, phone number and photo. The pets you add. Your bookings, messages, reviews and visit record. '
        'Businesses also give their address, map location, prices, photos, identity and licence documents, and the '
        'expenses they enter.'
  ),
  (
    'Your location',
    'If you allow it, your phone\'s location is used in the app to show how far each business is. It is not saved '
        'on our servers. You can turn it off in your phone settings.'
  ),
  (
    'How we use it',
    'To run your account, show businesses, make bookings, send reminders and notifications, and check that a '
        'business is real. We do not sell your data and we show no advertising.'
  ),
  (
    'Who can see it',
    'A business you book sees your name, your pet\'s name, your booking and your messages. Pet owners see a business\'s '
        'public page. Identity documents are seen only by that business and PetConnect admins. Expenses are seen only '
        'by the business.'
  ),
  (
    'Where it is kept',
    'Data is stored with Supabase, our hosting provider, and sent over encrypted connections. Maps are loaded from '
        'OpenStreetMap. Directions open in Google Maps.'
  ),
  (
    'Deleting your data',
    'Open your profile and choose Delete my account. Your account, pets, bookings, messages, reviews, files and '
        'business are deleted straight away. You can also email us from the address you signed up with.'
  ),
  ('Contact', 'Questions about privacy: $supportEmail'),
];

const _terms = [
  (
    'What PetConnect does',
    'PetConnect helps pet owners find and book pet care businesses. The service itself is given by the business, '
        'not by PetConnect.'
  ),
  (
    'Your account',
    'Give correct details, keep your password private and use your own account. You must be 18 or older, or have a '
        'parent\'s permission.'
  ),
  (
    'Bookings and payment',
    'A booking is confirmed when the business accepts it. You pay the business directly at the visit.'
  ),
  (
    'Being on time',
    'You may arrive up to 15 minutes late. After that the business can mark the visit as missed. After 2 missed '
        'visits in 90 days you are asked to confirm new bookings. After 3, new bookings are paused for 7 days.'
  ),
  (
    'Businesses',
    'Businesses must give true information, prices and documents, treat animals with care and follow the law. '
        'Admins can refuse or suspend a business.'
  ),
  (
    'Fair use',
    'Do not post false reviews, abuse other people or try to break the service. Accounts that do can be blocked.'
  ),
  ('Contact', 'Questions about these terms: $supportEmail'),
];
