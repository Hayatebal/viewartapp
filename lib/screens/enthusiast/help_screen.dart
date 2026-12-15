import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _msgCtrl = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  static const _faqs = [
    (
      'How do I purchase an artwork?',
      'Browse artworks in the Marketplace or Browse Artworks section. Tap on an artwork, then tap "Add to Cart" and proceed to checkout. Fill in your delivery details and confirm your order.',
    ),
    (
      'How do I track my order?',
      'Go to My Orders in the drawer. You can see the status of all your orders there. When your order is shipped, a tracking number will be provided.',
    ),
    (
      'Can I cancel my order?',
      'Orders can only be cancelled while they are in "Pending" status. Contact support immediately if you need to cancel. Once an order is processing or shipped, cancellation is not possible.',
    ),
    (
      'How do auctions work?',
      'Artworks listed for auction have a countdown timer. Place your bid before the auction ends. The highest bidder wins and will be notified. You can view your bids in the My Bids section.',
    ),
    (
      'How do I save artworks to favorites?',
      'Tap the heart icon on any artwork to add it to your Favorites. Access all saved artworks in the Favorites section of the drawer.',
    ),
    (
      'What payment methods are accepted?',
      'We accept Cash on Delivery (COD), GCash, and Bank Transfer. Select your preferred method at checkout.',
    ),
    (
      'How do I upload a profile picture?',
      'Go to Profile from the drawer, then tap the camera icon on your avatar. You can take a photo or choose from your gallery.',
    ),
    (
      'Is my personal information safe?',
      'Yes. We use Firebase Authentication and industry-standard encryption. Your data is never shared with third parties. See our Privacy Policy in Settings for details.',
    ),
    (
      'How do I contact an artist?',
      'Tap on any artwork to view its details and artist information. Artist profiles will show their contact details if they have chosen to share them.',
    ),
    (
      'What if I receive a damaged artwork?',
      'Contact our support team within 48 hours of delivery with photos of the damage. We will work with the artist and carrier to resolve the issue.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: const Text('Help & Support'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero banner ──────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.drawerBg, AppColors.purple],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.support_agent_outlined,
                    color: AppColors.khakiLight,
                    size: 36,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "We're here to help",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Check our FAQs or send us a message',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ── Quick contact actions ────────────────────────────────
            Row(
              children: [
                _ContactButton(
                  Icons.email_outlined,
                  'Email Us',
                  'customer-relations@viewart.ph',
                  AppColors.purple,
                  () {},
                ),
                const SizedBox(width: 10),
                _ContactButton(
                  Icons.chat_outlined,
                  'Live Chat',
                  'Mon–Fri 9am–6pm',
                  AppColors.info,
                  () {},
                ),
                const SizedBox(width: 10),
                _ContactButton(
                  Icons.phone_outlined,
                  'Call Us',
                  '+63 946 131 4475',
                  AppColors.success,
                  () {},
                ),
              ],
            ),
            const SizedBox(height: 28),

            // ── FAQs ────────────────────────────────────────────────
            Text(
              'Frequently Asked Questions',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...(_faqs.map((faq) => _FAQTile(question: faq.$1, answer: faq.$2))),
            const SizedBox(height: 28),

            // ── Contact form ─────────────────────────────────────────
            Text(
              'Send Us a Message',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (_sent)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_outline, color: AppColors.success),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "Message sent! We'll get back to you within 24 hours.",
                        style: TextStyle(color: AppColors.success),
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    maxLines: 5,
                    controller: _msgCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Describe your issue or question...',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        if (_msgCtrl.text.trim().isNotEmpty) {
                          setState(() => _sent = true);
                        }
                      },
                      icon: const Icon(Icons.send_outlined),
                      label: const Text('Send Message'),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _ContactButton extends StatelessWidget {
  final IconData icon;
  final String label, sub;
  final Color color;
  final VoidCallback onTap;
  const _ContactButton(this.icon, this.label, this.sub, this.color, this.onTap);
  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              sub,
              style: const TextStyle(fontSize: 9, color: AppColors.textHint),
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
          ],
        ),
      ),
    ),
  );
}

class _FAQTile extends StatefulWidget {
  final String question, answer;
  const _FAQTile({required this.question, required this.answer});
  @override
  State<_FAQTile> createState() => _FAQTileState();
}

class _FAQTileState extends State<_FAQTile> {
  bool _open = false;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: AppColors.border),
    ),
    child: Column(
      children: [
        ListTile(
          title: Text(
            widget.question,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          ),
          trailing: Icon(
            _open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
            color: AppColors.purple,
          ),
          onTap: () => setState(() => _open = !_open),
          dense: true,
        ),
        if (_open)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Text(
              widget.answer,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
      ],
    ),
  );
}
